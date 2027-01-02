-------------------------------------------------------------------------------
-- Adventure Tracker: expandable quest progress for zones the player visited.
-------------------------------------------------------------------------------
local _, ns = ...

local QUEST_ICON = "Interface\\Icons\\INV_Misc_Note_01"
-- Capital cloth turn-ins, one row per quartermaster in QuestieDB Forever.
-- Columns: Wool, Silk, Mageweave, Runecloth, Additional Runecloth.
-- The IDs are interleaved with unrelated quests. Filter before computing
-- zone totals or warning about sold materials, regardless of client locale.
local CLOTH_DONATIONS = {
    [7791] = true, [7793] = true, [7794] = true, [7795] = true, [7796] = true,
    [7792] = true, [7798] = true, [7799] = true, [7800] = true, [7801] = true,
    [7802] = true, [7803] = true, [7804] = true, [7805] = true, [7806] = true,
    [7807] = true, [7808] = true, [7809] = true, [7811] = true, [7812] = true,
    [7813] = true, [7814] = true, [7817] = true, [7818] = true, [7819] = true,
    [7820] = true, [7821] = true, [7822] = true, [7823] = true, [7825] = true,
    [7826] = true, [7827] = true, [7831] = true, [7824] = true, [7832] = true,
    [7833] = true, [7834] = true, [7835] = true, [7836] = true, [7837] = true,
    [99191] = true, [99192] = true, [99193] = true, [99194] = true, [99195] = true,
    [99196] = true, [99197] = true, [99198] = true, [99199] = true, [99200] = true,
}

local PVP_GROUP_KEY = "pvp"
local DUNGEONS = { key = "dungeons", kind = "dungeon", title = "Dungeon quests", icon = "Interface\\Icons\\INV_Misc_Key_03" }
local RAIDS = { key = "raids", kind = "raid", title = "Raid quests", icon = "Interface\\Icons\\INV_Misc_Head_Dragon_01" }
-- QuestieDB's dungeon list includes raids but has no instance-type field.
-- Match area IDs so aliases, translated names and unflagged chains stay together.
-- https://worldofwarcraft.blizzard.com/en-us/news/24303009
local RAID_AREA_IDS = {
    [1977] = true,  -- Zul'Gurub
    [2159] = true,  -- Onyxia's Lair
    [2677] = true,  -- Blackwing Lair
    [2717] = true,  -- Molten Core
    [3428] = true,  -- Temple of Ahn'Qiraj
    [3429] = true,  -- Ruins of Ahn'Qiraj
    [3456] = true,  -- Naxxramas
    [3606] = true, [16597] = true, -- Hyjal Summit (shared catalogue name)
    [16871] = true, -- The Barrow Deeps
}
local PVP_SORT_FALLBACK = -25
-- QuestieDB files these battleground mark turn-ins under their capitals.
-- Include both steps here. QuestCandidate still filters repeatable turn-ins.
local PVP_CAPITAL_TURN_INS = {
    [8371] = true, [8385] = true, -- Concerted Efforts (Ironforge)
    [8367] = true, [8388] = true, -- For Great Honor (Orgrimmar)
}
local PVP_AREA_IDS = {
    2597, -- Alterac Valley
    3277, -- Warsong Gulch
    3358, -- Arathi Basin
    3820, -- Eye of the Storm
    4384, -- Strand of the Ancients
    4710, -- Isle of Conquest
    16606, -- Darkspear Islands
}
-- QuestieDB's historical dungeon catalogue also carries a few portal areas,
-- faction halls and PvP spaces. They are useful map records, but they are not
-- dungeon quest groups for Adventure Tracker.
local NON_DUNGEON_AREA_IDS = {
    [2257] = true, -- Deeprun Tram
    [2597] = true, -- Alterac Valley
    [2917] = true, -- Hall of Legends
    [2918] = true, -- Champions' Hall
    [3277] = true, -- Warsong Gulch
    [3358] = true, -- Arathi Basin
    [5733] = true, -- Molten Front
    [5861] = true, -- Darkmoon Faire Island
    [6298] = true, -- Brawl'gar Arena
    [6618] = true, -- Bizmo's Brawlpub
}
local candidateCache = {}
local candidateIndexOwner
local starterCandidateCache = {}
local starterIndexOwner
local pvpCandidateCache = {}
local specialCandidateCache = { ids = {}, profession = {} }
local zoneResultCache = {}
local questStateRevision = 0
local reverseMap, reverseOverride, areaMap, questXP, dungeonCatalog, dungeonDefinitions
local dungeonAreaNames, dungeonAreaEntrances, dungeonLevelRanges
local questStarterLocationCache = {}
local lastRecordedAreaID
local merchantOpen, merchantInitialized = false, false
local buybackSnapshot = {}
local buybackScanQueued = false
local nearbyQuestWatch = { quests = {} }
local nearbyLowLevelQuests = {}
local nearbyLowLevelQuestCount = 0
local nearbyProfessionQuestCount = 0

local function IsSecret(value)
    return _G.issecretvalue and _G.issecretvalue(value)
end

local function ExcludedFromQuestProgress(questID)
    questID = tonumber(questID)
    if CLOTH_DONATIONS[questID] then return true end
    -- Legacy reward pickups belong to Legacy Progress even if QuestieDB
    -- records a class mask or a minimum character level of 1.
    if ns.IsLegacyRewardQuest and ns.IsLegacyRewardQuest(questID) then return true end
    local library = ns.LibraryBookData
    local questIDs = type(library) == "table" and library.questIDs or nil
    return type(questIDs) == "table" and questIDs[questID] == true
end

local function Materialize(value)
    if type(value) == "table" then return value end
    if type(value) ~= "string" or type(loadstring) ~= "function" then return nil end
    local chunk = loadstring(value)
    if type(chunk) ~= "function" then return nil end
    local ok, result = pcall(chunk)
    if ok and type(result) == "table" then return result end
    return nil
end

local function QuestieSupport(name)
    local library = _G.LibQuestieDB
    if not (library and library.Support and type(library.Support.Get) == "function") then return nil end
    local ok, support = pcall(library.Support.Get, name)
    return ok and type(support) == "table" and support or nil
end

local function ResolveZoneTables()
    if reverseMap or reverseOverride then return reverseMap, reverseOverride end
    local zones = QuestieSupport("ZoneDB")
    if not zones then return nil end
    local private = type(zones.private) == "table" and zones.private or {}
    reverseMap = Materialize(zones.uiMapIdToAreaId or private.uiMapIdToAreaId) or {}
    reverseOverride = Materialize(zones.uiMapIdToAreaIdOverride or private.uiMapIdToAreaIdOverride) or {}
    return reverseMap, reverseOverride
end

local function ResolveDungeonCatalog()
    if dungeonCatalog ~= nil then return dungeonCatalog or nil end
    local zones = QuestieSupport("ZoneDB")
    local private = zones and type(zones.private) == "table" and zones.private or {}
    dungeonCatalog = Materialize(private.dungeons or (zones and zones.dungeons)) or false
    return dungeonCatalog or nil
end

local parentZones, parentOverrides
function ns.DungeonLocationTables()
    if not parentZones then
        local zones = QuestieSupport("ZoneDB") or {}
        local private = zones.private or {}
        parentZones = Materialize(zones.subZoneToParentZone or private.subZoneToParentZone) or {}
        parentOverrides = Materialize(zones.subZoneToParentZoneOverride or private.subZoneToParentZoneOverride) or {}
    end
    return parentZones, parentOverrides, ResolveDungeonCatalog()
end

local function ResolveDungeonAreaNames()
    if dungeonAreaNames ~= nil then return dungeonAreaNames or nil end
    local parents, overrides, catalog = ns.DungeonLocationTables()
    if type(catalog) ~= "table" then
        dungeonAreaNames = false
        dungeonAreaEntrances = false
        return nil
    end
    local names, entrances = {}, {}
    for rawAreaID, entry in pairs(catalog) do
        local areaID = tonumber(rawAreaID)
        local name = type(entry) == "table" and entry[1]
        if areaID and not NON_DUNGEON_AREA_IDS[areaID]
            and type(name) == "string" and name ~= "" then
            local entrance
            if type(entry[4]) == "table" then
                for index = 1, #entry[4] do
                    local point = entry[4][index]
                    local entranceAreaID = type(point) == "table" and tonumber(point[1]) or nil
                    local x = type(point) == "table" and tonumber(point[2]) or nil
                    local y = type(point) == "table" and tonumber(point[3]) or nil
                    if entranceAreaID and x and y
                        and x >= 0 and x <= 100 and y >= 0 and y <= 100 then
                        entrance = { areaID = entranceAreaID, x = x, y = y }
                        break
                    end
                end
            end
            local function AddArea(value)
                value = tonumber(value)
                if value and value > 0 and not NON_DUNGEON_AREA_IDS[value] then
                    -- A quest-sort alias can be an exterior dig site.
                    local parent = tonumber(overrides[value] or parents[value])
                    if value ~= areaID and parent and parent == entry[3] then return end
                    names[value] = name
                    if entrance then entrances[value] = entrance end
                end
            end
            AddArea(areaID)
            if type(entry[2]) == "table" then
                for index = 1, #entry[2] do
                    AddArea(entry[2][index])
                end
            end
        end
    end
    dungeonAreaNames = names
    dungeonAreaEntrances = entrances
    return dungeonAreaNames
end

local function DungeonNameForArea(areaID)
    local names = ResolveDungeonAreaNames()
    return names and names[tonumber(areaID)] or nil
end

local function ResolveQuestXP()
    if questXP ~= nil then return questXP or nil end
    local support = QuestieSupport("QuestXP")
    questXP = support and type(support.db) == "table" and support.db or false
    return questXP or nil
end

local function CurrentAreaID(mapID)
    mapID = tonumber(mapID)
    if not mapID then return nil end
    local regular, override = ResolveZoneTables()
    if not regular then return nil end
    local visited = {}
    for _ = 1, 8 do
        if visited[mapID] then return nil end
        visited[mapID] = true
        local areaID = tonumber(override[mapID]) or tonumber(regular[mapID])
        if areaID then return areaID end
        local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
        local parent = info and tonumber(info.parentMapID)
        if not parent or parent <= 0 then return nil end
        mapID = parent
    end
end
ns.ResolveQuestieAreaID = CurrentAreaID

local function ResolveAreaMap()
    if areaMap ~= nil then return areaMap or nil end
    local zones = QuestieSupport("ZoneDB")
    if not zones then
        areaMap = false
        return nil
    end
    local private = type(zones.private) == "table" and zones.private or {}
    areaMap = Materialize(zones.areaIdToUiMapId or private.areaIdToUiMapId) or false
    return areaMap or nil
end

local function AreaMapID(areaID)
    local lookup = ResolveAreaMap()
    return lookup and tonumber(lookup[tonumber(areaID)]) or nil
end

local function DungeonEntranceForArea(areaID)
    ResolveDungeonAreaNames()
    local entrance = dungeonAreaEntrances and dungeonAreaEntrances[tonumber(areaID)]
    local mapID = entrance and AreaMapID(entrance.areaID)
    if not mapID then return nil end
    return {
        areaID = entrance.areaID,
        mapID = mapID,
        x = entrance.x,
        y = entrance.y,
    }
end
ns.GetDungeonEntranceForArea = DungeonEntranceForArea

local function PinZoneName(areaID, mapID)
    local info = mapID and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
    if info and type(info.name) == "string" and info.name ~= "" then return info.name end
    if C_Map and C_Map.GetAreaInfo then
        local ok, name = pcall(C_Map.GetAreaInfo, tonumber(areaID))
        if ok and type(name) == "string" and name ~= "" then return name end
    end
    return "Unknown zone"
end

local function BetterStarterLocation(candidate, current)
    if not current then return true end
    if candidate.preferred ~= current.preferred then return candidate.preferred end
    if candidate.hasPin ~= current.hasPin then return candidate.hasPin end
    if candidate.zoneName ~= current.zoneName then return candidate.zoneName < current.zoneName end
    if candidate.hasPin and current.hasPin then
        if candidate.x ~= current.x then return candidate.x < current.x end
        return candidate.y < current.y
    end
    return candidate.areaID < current.areaID
end

local function EntitySpawnLocation(entityDB, entityID, preferredAreaID)
    if not entityDB or not entityID then return nil end
    local spawns = ns.QuestData.Value(entityDB, "spawns", entityID)
    if type(spawns) ~= "table" then return nil end
    local best
    local preferredDungeon = DungeonNameForArea(preferredAreaID)
    for rawAreaID, coordinates in pairs(spawns) do
        local spawnAreaID = tonumber(rawAreaID)
        local mapID = spawnAreaID and AreaMapID(spawnAreaID)
        local dungeonName = spawnAreaID and DungeonNameForArea(spawnAreaID)
        if spawnAreaID and type(coordinates) == "table" then
            local zoneName = dungeonName or PinZoneName(spawnAreaID, mapID)
            local preferred = spawnAreaID == preferredAreaID
                or (preferredDungeon and preferredDungeon == dungeonName)
            for _, coordinate in pairs(coordinates) do
                local x = type(coordinate) == "table" and tonumber(coordinate[1]) or nil
                local y = type(coordinate) == "table" and tonumber(coordinate[2]) or nil
                local candidate
                if dungeonName and x == -1 and y == -1 then
                    local entrance = DungeonEntranceForArea(spawnAreaID)
                    candidate = {
                        areaID = spawnAreaID,
                        mapID = entrance and entrance.mapID,
                        zoneName = dungeonName,
                        x = entrance and entrance.x,
                        y = entrance and entrance.y,
                        insideDungeon = true,
                        entrancePin = entrance ~= nil,
                        hasPin = entrance ~= nil,
                        preferred = preferred == true,
                    }
                elseif mapID and x and y and x >= 0 and x <= 100 and y >= 0 and y <= 100 then
                    candidate = {
                        areaID = spawnAreaID,
                        mapID = mapID,
                        zoneName = zoneName,
                        x = x,
                        y = y,
                        hasPin = true,
                        preferred = preferred == true,
                    }
                end
                if candidate and BetterStarterLocation(candidate, best) then
                    best = candidate
                end
            end
        end
    end
    return best
end

local function StarterKind(startedBy)
    if type(startedBy) ~= "table" then return nil end
    if type(startedBy[1]) == "table" and next(startedBy[1]) then return "npc" end
    if type(startedBy[2]) == "table" and next(startedBy[2]) then return "object" end
    if type(startedBy[3]) == "table" and next(startedBy[3]) then return "item" end
end

local function QuestGiverAllowed(npcDB, npcID)
    local friendly = ns.QuestData and ns.QuestData.Value(npcDB, "friendlyToFaction", npcID)
    if friendly == nil or friendly == "AH" then return true end
    local faction = type(UnitFactionGroup) == "function" and UnitFactionGroup("player")
    return (faction == "Alliance" and friendly == "A")
        or (faction == "Horde" and friendly == "H")
end

local function AddNpcLocation(locations, seen, npcDB, npcID, preferredAreaID, kind, itemName)
    npcID = tonumber(npcID)
    if not npcID or seen[npcID] then return end
    if kind == "npc" and not QuestGiverAllowed(npcDB, npcID) then return end
    local location = EntitySpawnLocation(npcDB, npcID, preferredAreaID)
    if not location then return end
    local npcName = ns.QuestData.Value(npcDB, "name", npcID) or ("NPC " .. tostring(npcID))
    location.npcID = npcID
    location.npcName = npcName
    location.kind = kind
    location.itemName = itemName
    locations[#locations + 1] = location
    seen[npcID] = true
end

local function LocationCacheKey(context, questID)
    local preferredAreaID = tonumber(context.areaID)
    if context.plan and context.plan.id ~= context.plan.targetID and context.plan.evidence.mixed then
        -- Prefer a drop outside the portal if it unlocks a later run.
        local catalog = ResolveDungeonCatalog()
        local entry = catalog and catalog[preferredAreaID]
        if entry and entry[3] then preferredAreaID = entry[3] end
    end
    if not preferredAreaID then
        local _, mapID = ns.GetZoneName()
        preferredAreaID = CurrentAreaID(mapID)
    end
    return table.concat({ tostring(questID), tostring(preferredAreaID or 0),
        tostring(context.starterKind or ""), tostring(UnitFactionGroup and UnitFactionGroup("player") or "") }, ":"),
        preferredAreaID
end

function ns.GetQuestStarterLocations(context, limit, budgeted)
    local questID = tonumber(context and context.id)
    if not questID or not (ns.QuestData and ns.QuestData.GetEntities) then return {} end
    local cacheKey, preferredAreaID = LocationCacheKey(context, questID)
    local requestedKind = context.starterKind
    local cached = questStarterLocationCache[cacheKey]
    if not cached then
        cached = {}
        local questDB, npcDB, itemDB = ns.QuestData.GetEntities()
        local startedBy = questDB and ns.QuestData.Value(questDB, "startedBy", questID)
        local kind = requestedKind or StarterKind(startedBy)
        local seen = {}
        if type(startedBy) == "table" and kind == "npc" then
            for _, npcID in pairs(type(startedBy[1]) == "table" and startedBy[1] or {}) do
                AddNpcLocation(cached, seen, npcDB, npcID, preferredAreaID, "npc")
            end
        elseif type(startedBy) == "table" and kind == "item" then
            for _, rawItemID in pairs(type(startedBy[3]) == "table" and startedBy[3] or {}) do
                local itemID = tonumber(rawItemID)
                local itemName = itemID and ns.QuestData.Value(itemDB, "name", itemID)
                    or (itemID and GetItemInfo and GetItemInfo(itemID))
                    or (itemID and ("Item " .. tostring(itemID)))
                local drops = itemID and ns.QuestData.Value(itemDB, "npcDrops", itemID)
                for _, npcID in pairs(type(drops) == "table" and drops or {}) do
                    AddNpcLocation(cached, seen, npcDB, npcID, preferredAreaID, "item", itemName)
                    if budgeted and ns.YieldForBudget then ns.YieldForBudget() end
                end
            end
        end
        table.sort(cached, function(a, b)
            if a.preferred ~= b.preferred then return a.preferred end
            if a.hasPin ~= b.hasPin then return a.hasPin end
            if a.zoneName ~= b.zoneName then return a.zoneName < b.zoneName end
            if a.npcName ~= b.npcName then return a.npcName < b.npcName end
            return a.npcID < b.npcID
        end)
        questStarterLocationCache[cacheKey] = cached
    end
    local result = {}
    for index = 1, math.min(#cached, math.max(1, tonumber(limit) or 3)) do
        result[index] = cached[index]
    end
    return result
end

function ns.GetQuestStarterMapPins(context, limit)
    local locations = ns.GetQuestStarterLocations(context, math.huge)
    local pins = {}
    local maximum = math.max(1, tonumber(limit) or 3)
    for index = 1, #locations do
        if locations[index].hasPin then
            pins[#pins + 1] = locations[index]
            if #pins >= maximum then break end
        end
    end
    return pins
end

-- Object starters and turn-ins share the spawn format used by the pin resolver.
-- A name without a spawn is useful, but does not prove a dungeon location.
local function TooltipEndpoint(record, npcDB, objectDB, preferredAreaID, starter)
    if type(record) ~= "table" then return nil end
    local best, fallback
    for index = 1, 2 do
        local db = index == 1 and npcDB or objectDB
        local kind = index == 1 and "npc" or "object"
        for _, value in pairs(type(record[index]) == "table" and record[index] or {}) do
            local id = tonumber(value)
            if id and starter and kind == "npc" and starter.kind == kind and starter.npcID == id then
                return starter
            end
            if db and id and (index == 2 or QuestGiverAllowed(db, id)) then
                local name = ns.QuestData.Value(db, "name", id)
                if name then
                    local location = EntitySpawnLocation(db, id, preferredAreaID)
                    if location and BetterStarterLocation(location, best) then
                        location.name, location.kind = name, kind
                        best = location
                    elseif not location and not fallback then
                        fallback = { name = name, kind = kind }
                        local zone = tonumber(ns.QuestData.Value(db, "zoneID", id))
                        if zone and zone > 0 and not DungeonNameForArea(zone) then
                            fallback.zoneName = PinZoneName(zone, AreaMapID(zone))
                        end
                    end
                end
            end
        end
    end
    return best or fallback
end

local function TooltipDistance(location)
    local mapID = location.mapID
    if not mapID or not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition
        and C_Map.GetMapWorldSize) then return nil end
    local map = C_Map.GetBestMapForUnit("player")
    if IsSecret(map) or map ~= mapID then return nil end
    local pos = C_Map.GetPlayerMapPosition(mapID, "player")
    if IsSecret(pos) or not pos then return nil end
    local x, y = pos.x, pos.y
    if pos.GetXY then x, y = pos:GetXY() end
    if IsSecret(x) or IsSecret(y) or not x or not y or (x == 0 and y == 0)
        or x < 0 or y < 0 or x > 1 or y > 1 then return nil end
    local w, h = C_Map.GetMapWorldSize(mapID)
    if IsSecret(w) or IsSecret(h) or not w or not h or w <= 0 or h <= 0 then return nil end
    local dx, dy = (x - location.x / 100) * w, (y - location.y / 100) * h
    return math.floor(math.sqrt(dx * dx + dy * dy) + 0.5)
end

local function TooltipLocation(location, starter)
    if not location then return nil end
    local result = {
        name = location.name or location.npcName,
        kind = location.kind,
        itemName = location.itemName,
        minLevel = location.minLevel,
        maxLevel = location.maxLevel,
        zoneName = location.zoneName ~= "Unknown zone" and location.zoneName or nil,
        inside = location.insideDungeon or (location.areaID and DungeonNameForArea(location.areaID) ~= nil) or false,
        entrancePin = starter and location.kind ~= "object" and location.entrancePin == true,
        hasPin = starter and location.kind ~= "object" and location.hasPin == true,
    }
    if location.x and location.y and not location.entrancePin then
        result.coords = string.format("%.1f, %.1f", location.x, location.y)
        if not result.inside then
            local ok, yards = pcall(TooltipDistance, location)
            if ok then result.distance = yards end
        end
    end
    return result
end

-- A few quest starters drop from hundreds of creatures. Warm their usual
-- pin cache in slices while the tooltip displays the row's source text.
local function QueueBroadItemLocation(key, questID, preferred, questDB, itemDB)
    if not ns.QueueBudgetedWork or not itemDB then return false end
    local starts = ns.QuestData.Value(questDB, "startedBy", questID)
    local items = starts and starts[3]
    if type(items) ~= "table" then return false end
    for _, id in pairs(items) do
        local drops = ns.QuestData.Value(itemDB, "npcDrops", tonumber(id))
        if type(drops) == "table" and #drops > 16 then
            local context = { id = questID, areaID = preferred, starterKind = "item" }
            local cache = questStarterLocationCache
            cache[key] = {}
            local queued = ns.QueueBudgetedWork(key, function()
                ns.GetQuestStarterLocations(context, 1, true)
            end, function()
                cache[key] = nil
                if cache == questStarterLocationCache and ns.RefreshQuestTooltip then
                    ns.RefreshQuestTooltip(questID)
                end
            end, nil, function() cache[key] = nil end)
            if not queued then cache[key] = nil end
            return queued
        end
    end
    return false
end

-- Reuse the exact NPC or drop source selected by left-click. Only distance
-- changes between hovers. The cache resets with QuestieDB's other pin data.
function ns.QuestTooltipLocations(context)
    local questID = tonumber(context and context.id)
    if not questID or not (ns.QuestData and ns.QuestData.GetEntities) then return nil end
    local pinKey, preferred = LocationCacheKey(context, questID)
    local key = "tooltip:" .. pinKey
    local cached = questStarterLocationCache[key]
    if not cached then
        local questDB, npcDB, itemDB, objectDB = ns.QuestData.GetEntities()
        if not questDB then return nil end
        if context.starterKind == "item" and not questStarterLocationCache[pinKey]
            and QueueBroadItemLocation(key, questID, preferred, questDB, itemDB) then return nil end
        local starter = ns.GetQuestStarterLocations(context, 1)[1]
        if not starter then
            local starts = ns.QuestData.Value(questDB, "startedBy", questID)
            starter = TooltipEndpoint(starts, npcDB, objectDB, preferred)
        elseif starter.kind == "item" then
            local low = tonumber(ns.QuestData.Value(npcDB, "minLevel", starter.npcID))
            local high = tonumber(ns.QuestData.Value(npcDB, "maxLevel", starter.npcID))
            starter.minLevel = low and low > 0 and low or nil
            starter.maxLevel = high and high > 0 and high or nil
        end
        local ends = ns.QuestData.Value(questDB, "finishedBy", questID)
        cached = { starter = starter, finisher = TooltipEndpoint(ends, npcDB, objectDB, preferred, starter) }
        questStarterLocationCache[key] = cached
    end
    return TooltipLocation(cached.starter, true), TooltipLocation(cached.finisher, false)
end

local function StarterLocationSource(location)
    if location.kind == "item" then
        return string.format("%s — drops %s", location.npcName,
            location.itemName or "the quest starter")
    end
    return "Quest giver: " .. tostring(location.npcName or "Unknown NPC")
end

function ns.ShowQuestStarterLocation(context)
    local locations = ns.GetQuestStarterLocations(context, 1)
    local location = locations[1]
    if not location then
        print(string.format("|cff0cd29fAdventure Tracker:|r No NPC location is recorded for %s.",
            tostring(context and context.name or "this quest")))
        return false
    end
    local source = StarterLocationSource(location)
    if location.hasPin then
        local label = location.entrancePin
            and string.format("%s entrance — %s is inside", location.zoneName, source)
            or string.format("%s — %s", source, location.zoneName)
        return ns.ActivateMapPin(location.mapID, location.x, location.y,
            label, ns.Get("questPlaceMapPinsDirectly"))
    end
    if location.insideDungeon then
        print(string.format("|cff0cd29fAdventure Tracker:|r %s — inside %s. Exact interior coordinates are not recorded.",
            source, location.zoneName))
        return true
    end
    print(string.format("|cff0cd29fAdventure Tracker:|r %s — %s. A map pin is not available.",
        source, tostring(location.zoneName or "location not recorded")))
    return false
end

local function CharacterZoneKey(areaID)
    return tostring(ns.CharacterKey()) .. ":" .. tostring(areaID)
end

local function IsExpanded(areaID)
    local source = ns.Get("zoneQuestExpandedByCharacter")
    return type(source) == "table" and source[CharacterZoneKey(areaID)] == true
end

local function ToggleExpanded(areaID)
    local source = ns.Get("zoneQuestExpandedByCharacter")
    local copy = {}
    if type(source) == "table" then
        for key, value in pairs(source) do copy[key] = value end
    end
    local key = CharacterZoneKey(areaID)
    copy[key] = not (copy[key] == true)
    ns.Set("zoneQuestExpandedByCharacter", copy, true)
    if ns.RequestPresentationRefresh then
        ns.RequestPresentationRefresh("zone quest expansion")
    elseif ns.RequestRefresh then
        ns.RequestRefresh(false, "zone quest expansion")
    end
end

local function CharacterContinentKey(continentID)
    return tostring(ns.CharacterKey()) .. ":" .. tostring(continentID)
end

local function IsContinentExpanded(continentID)
    local source = ns.Get("zoneQuestContinentExpandedByCharacter")
    return type(source) == "table" and source[CharacterContinentKey(continentID)] == true
end

local function ToggleContinentExpanded(continentID)
    local source = ns.Get("zoneQuestContinentExpandedByCharacter")
    local copy = {}
    if type(source) == "table" then
        for key, value in pairs(source) do copy[key] = value end
    end
    local key = CharacterContinentKey(continentID)
    copy[key] = not (copy[key] == true)
    ns.Set("zoneQuestContinentExpandedByCharacter", copy, true)
    if ns.RequestPresentationRefresh then
        ns.RequestPresentationRefresh("quest continent expansion")
    elseif ns.RequestRefresh then
        ns.RequestRefresh(false, "quest continent expansion")
    end
end

local function PlayerIsOnTaxi()
    if type(UnitOnTaxi) ~= "function" then return false end
    local ok, value = pcall(UnitOnTaxi, "player")
    return ok and not IsSecret(value) and value == true
end

local function RecordCurrentZone()
    if PlayerIsOnTaxi() then return false end
    if type(IsInInstance) == "function" then
        local ok, inside = pcall(IsInInstance)
        if ok and not IsSecret(inside) and inside then return false end
    end

    local zoneName, mapID = ns.GetZoneName()
    local areaID = CurrentAreaID(mapID)
    if not areaID then return false end
    local key = CharacterZoneKey(areaID)
    local source = ns.Get("zoneQuestVisitedByCharacter")
    if lastRecordedAreaID == areaID and type(source) == "table" and source[key] then return false end

    local copy = {}
    if type(source) == "table" then
        for savedKey, value in pairs(source) do copy[savedKey] = value end
    end
    copy[key] = {
        areaID = areaID,
        mapID = mapID,
        name = type(zoneName) == "string" and zoneName ~= "" and zoneName or ("Zone " .. areaID),
        lastVisited = type(time) == "function" and time() or 0,
    }
    lastRecordedAreaID = areaID
    ns.Set("zoneQuestVisitedByCharacter", copy, true)
    return true
end

local function VisitedZones()
    local result = {}
    local source = ns.Get("zoneQuestVisitedByCharacter")
    if type(source) ~= "table" then return result end
    local prefix = tostring(ns.CharacterKey()) .. ":"
    for key, value in pairs(source) do
        if type(key) == "string" and key:sub(1, #prefix) == prefix and type(value) == "table" then
            local areaID = tonumber(value.areaID) or tonumber(key:sub(#prefix + 1))
            if areaID then
                result[#result + 1] = {
                    areaID = areaID,
                    mapID = tonumber(value.mapID),
                    name = type(value.name) == "string" and value.name or ("Zone " .. areaID),
                    lastVisited = tonumber(value.lastVisited) or 0,
                }
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return result
end

local function RecommendedZoneLevels(zone)
    -- A visit can be saved from a submap. Prefer the zone's canonical map.
    local mapID = AreaMapID(zone.areaID) or zone.mapID
    local range = ns.ZoneLevelRanges and (ns.ZoneLevelRanges[mapID] or ns.ZoneLevelRanges[zone.mapID])
    if range then return range[1], range[2] end
    if mapID and C_Map and C_Map.GetMapLevels then
        local ok, low, high = pcall(C_Map.GetMapLevels, mapID)
        if ok and not IsSecret(low) and not IsSecret(high) and type(low) == "number"
            and type(high) == "number" and low > 0 and high >= low then
            return low, high
        end
    end
end

local function SetSummaryLevels(zone, showLevels)
    local low, high
    if zone.expansionID then
        if not dungeonLevelRanges then
            local zones = QuestieSupport("ZoneDB")
            dungeonLevelRanges = ns.GetDungeonLevelRanges(zones and zones.instanceIdToAreaId)
        end
        local range = dungeonLevelRanges[zone.areaID]
        if range then low, high = range[1], range[2] end
    else
        low, high = RecommendedZoneLevels(zone)
    end
    zone.hasRecommendedLevels = low ~= nil
    if not low and not zone.expansionID then
        -- Cities have no leveling range. Use only quests surviving the
        -- player's filters and zone limit, never a quest's minimum level.
        for _, candidate in ipairs(zone.candidates) do
            local level = candidate.questLevel
            if level and level > 0 then
                low = math.min(low or level, level)
                high = math.max(high or level, level)
            end
        end
    end
    zone.minLevel, zone.maxLevel = low or 0, high or 0
    if not showLevels or not low then return end
    local range = low == high and tostring(low) or (low .. "–" .. high)
    zone.levelText = (zone.hasRecommendedLevels and "lvl " or "Quest lvl ") .. range
    zone.levelHint = (zone.hasRecommendedLevels and "Recommended " or "Quest ")
        .. (low == high and "level " or "levels ") .. range
end

local function SortSummaries(groups, highFirst, zoneSortMode)
    ns.BudgetedSort(groups, function(a, b)
        if highFirst then
            if a.hasRecommendedLevels ~= b.hasRecommendedLevels then return a.hasRecommendedLevels end
            if a.maxLevel ~= b.maxLevel then return a.maxLevel > b.maxLevel end
            if a.minLevel ~= b.minLevel then return a.minLevel > b.minLevel end
        end
        if zoneSortMode == "quests" and #a.candidates ~= #b.candidates then
            return #a.candidates > #b.candidates
        elseif zoneSortMode == "recent" and a.lastVisited ~= b.lastVisited then
            return a.lastVisited > b.lastVisited
        end
        return a.name < b.name
    end)
end

local function ContinentForMap(mapID)
    mapID = tonumber(mapID)
    local continentType = Enum and Enum.UIMapType and Enum.UIMapType.Continent or 2
    local visited = {}
    for _ = 1, 12 do
        if not mapID or mapID <= 0 or visited[mapID] then break end
        visited[mapID] = true
        local ok, info
        if C_Map and C_Map.GetMapInfo then ok, info = pcall(C_Map.GetMapInfo, mapID) end
        if not ok or type(info) ~= "table" then break end
        if tonumber(info.mapType) == tonumber(continentType) then
            return mapID, type(info.name) == "string" and info.name or ("Continent " .. mapID)
        end
        mapID = tonumber(info.parentMapID)
    end
    return "other", "Quests in other zones"
end

local function BitSet(mask, flag)
    mask, flag = tonumber(mask) or 0, tonumber(flag) or 0
    return flag > 0 and mask % (flag * 2) >= flag
end

local function PvPSortID()
    local enums = _G.LibQuestieDB and _G.LibQuestieDB.Enum or {}
    return tonumber(enums.sortKeys and enums.sortKeys.BATTLEGROUNDS) or PVP_SORT_FALLBACK
end

local function PvPIcon()
    local faction = type(UnitFactionGroup) == "function" and UnitFactionGroup("player")
    if faction == "Horde" then return "Interface\\Icons\\PVPCurrency-Honor-Horde" end
    return "Interface\\Icons\\PVPCurrency-Honor-Alliance"
end

local function IsPvPQuest(questDB, questID)
    if PVP_CAPITAL_TURN_INS[tonumber(questID)] then return true end
    local areaOrSort = tonumber(ns.QuestData.Value(questDB, "zoneOrSort", questID))
    if not areaOrSort then return false end
    if areaOrSort == PvPSortID() then return true end
    for index = 1, #PVP_AREA_IDS do
        if areaOrSort == PVP_AREA_IDS[index] then return true end
    end
    return false
end

local CLASS_SORT_NAMES = {
    "DEATHKNIGHT", "DRUID", "HUNTER", "MAGE", "MONK", "PALADIN",
    "PRIEST", "ROGUE", "SHAMAN", "WARLOCK", "WARRIOR",
}
local PROFESSION_SORT_NAMES = {
    "ALCHEMY", "BLACKSMITHING", "COOKING", "ENCHANTING", "ENGINEERING",
    "FIRST_AID", "FISHING", "HERBALISM", "INSCRIPTION", "JEWELCRAFTING",
    "LEATHERWORKING", "MINING", "SKINNING", "TAILORING",
}
local classSortSet, professionSortSet

local function BuildSortSet(names)
    local set = {}
    local enums = _G.LibQuestieDB and _G.LibQuestieDB.Enum or {}
    local sorts = enums.sortKeys or {}
    for index = 1, #names do
        local value = tonumber(sorts[names[index]])
        if value then set[value] = names[index] end
    end
    return set
end

local function ClassSortSet()
    if not classSortSet then classSortSet = BuildSortSet(CLASS_SORT_NAMES) end
    return classSortSet
end

local function ProfessionSortSet()
    if not professionSortSet then professionSortSet = BuildSortSet(PROFESSION_SORT_NAMES) end
    return professionSortSet
end

local function HasRequirement(value)
    return type(value) == "table" and next(value) ~= nil
        or type(value) ~= "table" and value ~= nil and tonumber(value) ~= 0
end

local function QuestRecordCategories(questDB, questID)
    local areaOrSort = tonumber(ns.QuestData.Value(questDB, "zoneOrSort", questID))
    local profession = ProfessionSortSet()[areaOrSort]
        or HasRequirement(ns.QuestData.Value(questDB, "requiredSkill", questID))
        or HasRequirement(ns.QuestData.Value(questDB, "requiredSpecialization", questID))
    if not profession then
        -- A negative rank excludes characters with a training tier. It
        -- doesn't make the quest specific to members of that profession.
        local ranks = ns.QuestData.Value(questDB, "requiredRanks", questID)
        if type(ranks) == "table" then
            for _, pair in pairs(ranks) do
                if type(pair) == "table" and (tonumber(pair[2]) or 0) > 0 then
                    profession = true
                    break
                end
            end
        end
    end
    local class = ClassSortSet()[areaOrSort] ~= nil
        or (tonumber(ns.QuestData.Value(questDB, "requiredClasses", questID)) or 0) > 0
    local event = ns.GetQuestEventCategory and select(1, ns.GetQuestEventCategory(questDB, questID)) ~= nil
    return profession, class, event, areaOrSort
end

local function CopyTable(source)
    local copy = {}
    if type(source) == "table" then
        for key, value in pairs(source) do copy[key] = value end
    end
    return copy
end

local function CharacterItemKey(itemID)
    return tostring(ns.CharacterKey()) .. ":" .. tostring(itemID)
end

local function GetItemCount(itemID)
    local api = C_Item and C_Item.GetItemCount or _G.GetItemCount
    if type(api) ~= "function" then return 0 end
    local ok, count = pcall(api, itemID)
    if not ok or IsSecret(count) then return 0 end
    return math.max(0, tonumber(count) or 0)
end

local function ItemIdentity(itemDB, itemID)
    local name = ns.QuestData.Value(itemDB, "name", itemID)
    local icon
    if GetItemInfo then
        local ok, liveName, _, _, _, _, _, _, _, _, liveIcon = pcall(GetItemInfo, itemID)
        if ok then
            if not name and not IsSecret(liveName) then name = liveName end
            if not IsSecret(liveIcon) then icon = liveIcon end
        end
    end
    if not icon and C_Item and C_Item.GetItemInfoInstant then
        local ok, _, _, _, _, instantIcon = pcall(C_Item.GetItemInfoInstant, itemID)
        if ok and not IsSecret(instantIcon) then icon = instantIcon end
    end
    return name or ("Item " .. tostring(itemID)), icon or QUEST_ICON
end

local function VisitedAreaSet()
    local result = {}
    local source = ns.Get("zoneQuestVisitedByCharacter")
    local prefix = tostring(ns.CharacterKey()) .. ":"
    if type(source) == "table" then
        for key, value in pairs(source) do
            if type(key) == "string" and key:sub(1, #prefix) == prefix then
                local areaID = type(value) == "table" and tonumber(value.areaID)
                    or tonumber(key:sub(#prefix + 1))
                if areaID then result[areaID] = true end
            end
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
    end
    return result
end

local function MaskAllows(mask, flag)
    mask, flag = tonumber(mask) or 0, tonumber(flag)
    if mask == 0 then return true end
    return flag and flag > 0 and BitSet(mask, flag) or false
end

local function TrivialQuestRange()
    local trivialRange = 5
    if C_QuestLog and type(C_QuestLog.GetTrivialRange) == "function" then
        local ok, value = pcall(C_QuestLog.GetTrivialRange)
        if ok and not IsSecret(value) then trivialRange = tonumber(value) or trivialRange end
    end
    return trivialRange
end

local function AddEntityProximityPoints(points, entityDB, entityID, preferredAreaID, preferredMapID)
    entityID = tonumber(entityID)
    if not entityID then return end
    local spawns = ns.QuestData and ns.QuestData.Value(entityDB, "spawns", entityID)
    if type(spawns) ~= "table" then return end
    for rawAreaID, coordinates in pairs(spawns) do
        local areaID = tonumber(rawAreaID)
        local mapID = areaID and AreaMapID(areaID)
        if type(coordinates) == "table"
            and (areaID == preferredAreaID or mapID == preferredMapID) then
            for _, coordinate in pairs(coordinates) do
                local x = type(coordinate) == "table" and tonumber(coordinate[1]) or nil
                local y = type(coordinate) == "table" and tonumber(coordinate[2]) or nil
                if x and y and x >= 0 and x <= 100 and y >= 0 and y <= 100 then
                    points[#points + 1] = { x = x / 100, y = y / 100 }
                end
                if ns.YieldForBudget then ns.YieldForBudget() end
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
end

local function QuestProximityPoints(questDB, npcDB, itemDB, objectDB, questID, areaID, mapID)
    local points = {}
    local startedBy = ns.QuestData and ns.QuestData.Value(questDB, "startedBy", questID)
    if type(startedBy) ~= "table" then return points end

    for _, npcID in pairs(type(startedBy[1]) == "table" and startedBy[1] or {}) do
        if QuestGiverAllowed(npcDB, npcID) then
            AddEntityProximityPoints(points, npcDB, npcID, areaID, mapID)
        end
    end
    for _, objectID in pairs(type(startedBy[2]) == "table" and startedBy[2] or {}) do
        AddEntityProximityPoints(points, objectDB, objectID, areaID, mapID)
    end
    for _, rawItemID in pairs(type(startedBy[3]) == "table" and startedBy[3] or {}) do
        local itemID = tonumber(rawItemID)
        local npcDrops = itemID and ns.QuestData.Value(itemDB, "npcDrops", itemID)
        for _, npcID in pairs(type(npcDrops) == "table" and npcDrops or {}) do
            AddEntityProximityPoints(points, npcDB, npcID, areaID, mapID)
        end
        local objectDrops = itemID and ns.QuestData.Value(itemDB, "objectDrops", itemID)
        for _, objectID in pairs(type(objectDrops) == "table" and objectDrops or {}) do
            AddEntityProximityPoints(points, objectDB, objectID, areaID, mapID)
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return points
end

local function NearbyQuestStateChanged(nextState, nextCount)
    if nextCount ~= nearbyLowLevelQuestCount then return true end
    for questID in pairs(nextState) do
        if not nearbyLowLevelQuests[questID] then return true end
    end
    for questID in pairs(nearbyLowLevelQuests) do
        if not nextState[questID] then return true end
    end
    return false
end

local function RefreshNearbyLowLevelQuests()
    local nextState, nextCount, professionCount = {}, 0, 0
    local watch = nearbyQuestWatch
    if ns.Get("questNearbyLowLevelAlerts") and watch and watch.mapID and next(watch.quests or {})
        and C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition then
        local currentMapID = C_Map.GetBestMapForUnit("player")
        local currentAreaID = CurrentAreaID(currentMapID)
        local position = currentAreaID == watch.areaID
            and C_Map.GetPlayerMapPosition(watch.mapID, "player") or nil
        local x, y
        if position and type(position.GetXY) == "function" then
            local ok, px, py = pcall(position.GetXY, position)
            if ok and not IsSecret(px) and not IsSecret(py) then x, y = tonumber(px), tonumber(py) end
        elseif position then
            x, y = tonumber(position.x), tonumber(position.y)
        end
        if x and y then
            local radius = math.max(1, math.min(15,
                tonumber(ns.Get("questNearbyRadiusPercent")) or 5)) / 100
            local radiusSquared = radius * radius
            for questID, entry in pairs(watch.quests) do
                for index = 1, #entry.points do
                    local point = entry.points[index]
                    local dx, dy = x - point.x, y - point.y
                    if dx * dx + dy * dy <= radiusSquared then
                        nextState[questID] = true
                        nextCount = nextCount + 1
                        if specialCandidateCache.profession[questID] then professionCount = professionCount + 1 end
                        break
                    end
                end
            end
        end
    end

    local changed = NearbyQuestStateChanged(nextState, nextCount)
    nearbyLowLevelQuests = nextState
    nearbyLowLevelQuestCount = nextCount
    nearbyProfessionQuestCount = professionCount
    if changed and ns.RefreshVisibleTrackerAttention then
        ns.RefreshVisibleTrackerAttention()
    end
end

local function PrepareNearbyQuestWatch(candidates, professions, questDB, npcDB, itemDB, objectDB, areaID, mapID)
    local watch = { areaID = tonumber(areaID), mapID = tonumber(mapID), quests = {} }
    if ns.Get("questNearbyLowLevelAlerts") and watch.areaID and watch.mapID then
        local playerLevel = UnitLevel and UnitLevel("player") or 0
        local trivialRange = TrivialQuestRange()
        for _, group in ipairs({ candidates or {}, professions }) do
            for _, candidate in ipairs(group) do
                local questLevel = tonumber(candidate.questLevel) or 0
                if questLevel > 0 and questLevel - playerLevel < -trivialRange then
                    local points = QuestProximityPoints(questDB, npcDB, itemDB, objectDB,
                        candidate.id, watch.areaID, watch.mapID)
                    if #points > 0 then watch.quests[candidate.id] = { points = points } end
                end
                if ns.YieldForBudget then ns.YieldForBudget() end
            end
        end
    end
    nearbyQuestWatch = watch
    RefreshNearbyLowLevelQuests()
end

local function NearbyQuestAttention(questID)
    return nearbyLowLevelQuests[tonumber(questID)] and "warning" or nil
end

local function QuestIsNonTrivial(questDB, questID, playerLevel)
    local questLevel = tonumber(ns.QuestData.Value(questDB, "questLevel", questID)) or 0
    if questLevel <= 0 then return false end
    return questLevel - playerLevel >= -TrivialQuestRange()
end

local function QuestMatchesCharacter(data, questDB, questID, visited, playerLevel)
    if ExcludedFromQuestProgress(questID) then return false end
    if data.IsComplete(questID) or data.IsInLog(questID) then return false end
    if data.IsKnownUnavailable and data.IsKnownUnavailable(questID) then return false end
    if ns.IsQuestEventAvailable and not ns.IsQuestEventAvailable(questDB, questID) then return false end
    if data.ChainRequirementsMet and not data.ChainRequirementsMet(questDB, questID) then
        return false
    end

    local requiredLevel = tonumber(data.Value(questDB, "requiredLevel", questID)) or 0
    local requiredMaxLevel = tonumber(data.Value(questDB, "requiredMaxLevel", questID)) or 0
    if requiredLevel > playerLevel then return false end
    if requiredMaxLevel > 0 and playerLevel > requiredMaxLevel then return false end
    if not QuestIsNonTrivial(questDB, questID, playerLevel) then return false end

    local areaID = tonumber(data.Value(questDB, "zoneOrSort", questID))
    if not areaID or not visited[areaID] then return false end

    local _, classToken
    if UnitClass then _, classToken = UnitClass("player") end
    local _, _, raceID
    if UnitRace then _, _, raceID = UnitRace("player") end
    local enums = _G.LibQuestieDB and _G.LibQuestieDB.Enum or {}
    local classMask = enums.classKeys and enums.classKeys[classToken]
    local raceMask = enums.raceMaskById and enums.raceMaskById[raceID]
    if not MaskAllows(data.Value(questDB, "requiredClasses", questID), classMask) then return false end
    if not MaskAllows(data.Value(questDB, "requiredRaces", questID), raceMask) then return false end

    local specialRequirement
    for _, field in ipairs({
        "requiredSkill", "requiredRanks", "requiredMinRep", "requiredMaxRep",
        "requiredSpell", "requiredSpecialization",
    }) do
        local value = data.Value(questDB, field, questID)
        if (type(value) == "table" and next(value) ~= nil)
            or (type(value) ~= "table" and value ~= nil and tonumber(value) ~= 0) then
            specialRequirement = true
            break
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    if specialRequirement and not data.RequirementsMet(questDB, questID) then return false end

    local specialFlags = tonumber(data.Value(questDB, "specialFlags", questID)) or 0
    local questFlags = tonumber(data.Value(questDB, "questFlags", questID)) or 0
    if BitSet(specialFlags, 1) or BitSet(questFlags, 4096) or BitSet(questFlags, 32768) then return false end

    local untilCompleted = tonumber(data.Value(questDB, "availableUntilCompleted", questID)) or 0
    if untilCompleted > 0 and data.IsComplete(untilCompleted) then return false end
    local disabledBy = tonumber(data.Value(questDB, "disabledByQuest", questID)) or 0
    if disabledBy > 0 and (data.IsComplete(disabledBy) or data.IsInLog(disabledBy)) then return false end
    return true
end

local function ObjectiveItemCount(data, questDB, questID, itemID)
    local objectives = data.Value(questDB, "objectives", questID)
    local itemObjectives = type(objectives) == "table" and objectives[3]
    if type(itemObjectives) ~= "table" then return nil end
    local required
    for _, objective in pairs(itemObjectives) do
        if type(objective) == "table" and tonumber(objective[1]) == itemID then
            required = math.max(required or 0, tonumber(objective[3]) or 1)
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return required
end

local function FutureItemCandidate(itemID, questDB, itemDB)
    if not ns.Get("warnFutureQuestItems") then return nil end
    local data = ns.QuestData
    local related = data.Value(itemDB, "relatedQuests", itemID)
    if type(related) ~= "table" then return nil end
    local playerLevel = tonumber(UnitLevel and UnitLevel("player")) or 0
    local visited = VisitedAreaSet()
    local owned = GetItemCount(itemID)
    local quests, required = {}, 0
    for _, rawQuestID in pairs(related) do
        local questID = tonumber(rawQuestID)
        if questID and QuestMatchesCharacter(data, questDB, questID, visited, playerLevel) then
            local count = ObjectiveItemCount(data, questDB, questID, itemID)
            if count and owned < count then
                local name = data.Value(questDB, "name", questID) or ("Quest " .. tostring(questID))
                local questLevel = tonumber(data.Value(questDB, "questLevel", questID)) or 0
                quests[#quests + 1] = {
                    id = questID,
                    name = name,
                    level = questLevel,
                    required = count,
                }
                required = math.max(required, count)
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    if #quests == 0 then return nil end
    ns.BudgetedSort(quests, function(a, b)
        if a.level ~= b.level then return a.level < b.level end
        return a.name < b.name
    end)
    local name, icon = ItemIdentity(itemDB, itemID)
    return {
        itemID = itemID,
        name = name,
        icon = icon,
        owned = owned,
        required = required,
        needed = math.max(1, required - owned),
        quests = quests,
    }
end

local function ItemIDFromLink(link)
    if type(link) ~= "string" or IsSecret(link) then return nil end
    if C_Item and C_Item.GetItemInfoInstant then
        local ok, itemID = pcall(C_Item.GetItemInfoInstant, link)
        if ok and not IsSecret(itemID) and tonumber(itemID) then return tonumber(itemID) end
    end
    return tonumber(link:match("item:(%d+)"))
end

local function ReadBuybackSnapshot()
    local result = {}
    if not merchantOpen or type(GetNumBuybackItems) ~= "function"
        or type(GetBuybackItemLink) ~= "function" then return result end
    local ok, total = pcall(GetNumBuybackItems)
    total = ok and not IsSecret(total) and tonumber(total) or 0
    for index = 1, total do
        local linkOK, link = pcall(GetBuybackItemLink, index)
        local itemID = linkOK and ItemIDFromLink(link)
        if itemID then
            local price, quantity = 0, 1
            if type(GetBuybackItemInfo) == "function" then
                local infoOK, _, _, livePrice, liveQuantity = pcall(GetBuybackItemInfo, index)
                if infoOK then
                    if not IsSecret(livePrice) then price = tonumber(livePrice) or 0 end
                    if not IsSecret(liveQuantity) then quantity = tonumber(liveQuantity) or 1 end
                end
            end
            result[#result + 1] = {
                itemID = itemID,
                quantity = math.max(1, quantity),
                price = math.max(0, price),
                signature = string.format("%d:%d:%d", itemID, quantity, price),
            }
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return result
end

local function InsertedBuybackCount(previous, current)
    if #current == 0 then return 0 end
    if #previous == 0 then return #current end
    for shift = 1, #current do
        local overlap = math.min(#previous, #current - shift)
        if overlap > 0 then
            local matches = true
            for index = 1, overlap do
                if current[shift + index].signature ~= previous[index].signature then
                    matches = false
                    break
                end
            end
            if matches then return shift end
        end
    end
    return 0
end

local function SetFutureItemActive(itemID, quantity)
    local source = ns.Get("futureQuestItemsByCharacter")
    local copy = CopyTable(source)
    copy[CharacterItemKey(itemID)] = {
        itemID = itemID,
        soldQuantity = math.max(1, tonumber(quantity) or 1),
        soldAt = type(time) == "function" and time() or 0,
    }
    ns.Set("futureQuestItemsByCharacter", copy, true)
end

local function ProcessBuybackUpdate()
    buybackScanQueued = false
    if not merchantOpen then return end
    local current = ReadBuybackSnapshot()
    if not merchantInitialized then
        buybackSnapshot = current
        merchantInitialized = true
        return
    end
    local inserted = InsertedBuybackCount(buybackSnapshot, current)
    buybackSnapshot = current
    if inserted <= 0 or not ns.Get("warnFutureQuestItems") then
        if ns.RequestRefresh then ns.RequestRefresh("zone-quests", "merchant buyback update") end
        return
    end
    local questDB, _, itemDB = ns.QuestData.GetEntities()
    if questDB and itemDB then
        for index = 1, inserted do
            local sold = current[index]
            if sold and FutureItemCandidate(sold.itemID, questDB, itemDB) then
                SetFutureItemActive(sold.itemID, sold.quantity)
            end
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
    end
    if ns.RequestRefresh then ns.RequestRefresh("zone-quests", "future quest item sold") end
end

local function QueueBuybackUpdate()
    if buybackScanQueued then return end
    buybackScanQueued = true
    C_Timer.After(0.05, function()
        if ns.QueueBudgetedWork then
            ns.QueueBudgetedWork("merchant-buyback-scan", ProcessBuybackUpdate)
        else
            ProcessBuybackUpdate()
        end
    end)
end

local function FindBuybackIndex(itemID)
    if not merchantOpen then return nil end
    local current = ReadBuybackSnapshot()
    for index = 1, #current do
        if current[index].itemID == itemID then return index end
    end
end

local function BuyBackFutureItem(itemID)
    local index = FindBuybackIndex(itemID)
    if not index or type(BuybackItem) ~= "function" then return end
    BuybackItem(index)
    C_Timer.After(0.15, function()
        QueueBuybackUpdate()
        if ns.RequestRefresh then ns.RequestRefresh("zone-quests", "future quest item bought back") end
    end)
end

local function DismissFutureItem(candidate)
    local active = CopyTable(ns.Get("futureQuestItemsByCharacter"))
    active[CharacterItemKey(candidate.itemID)] = nil
    ns.Set("futureQuestItemsByCharacter", active, true)
    if ns.RequestRefresh then ns.RequestRefresh("zone-quests", "future quest item dismissed") end
end

local function FutureItemTooltip(owner, candidate, buybackAvailable)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    local handled = false
    if GameTooltip.SetItemByID then handled = pcall(GameTooltip.SetItemByID, GameTooltip, candidate.itemID) end
    if not handled and GameTooltip.SetHyperlink then
        handled = pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. tostring(candidate.itemID))
    end
    if not handled then GameTooltip:SetText(candidate.name) end
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine("Future quest material", 1, 0.30, 0.25)
    for index = 1, #candidate.quests do
        local quest = candidate.quests[index]
        GameTooltip:AddLine(string.format("%s (level %d): %d needed", quest.name, quest.level, quest.required),
            1, 1, 1, true)
    end
    GameTooltip:AddLine(string.format("In bags: %d • keep: %d", candidate.owned, candidate.required),
        0.72, 0.78, 0.82)
    if buybackAvailable then
        GameTooltip:AddLine("Click to buy this stack back before leaving the merchant.", 0.55, 0.82, 1, true)
    else
        GameTooltip:AddLine("Buyback is no longer available; keep the next stack you find.", 1, 0.72, 0.28, true)
    end
    GameTooltip:Show()
    return true
end

local function FutureItemRow(candidate, buybackAvailable)
    local quest = candidate.quests[1]
    local otherCount = #candidate.quests - 1
    local questText = quest.name .. (otherCount > 0 and string.format(" +%d more", otherCount) or "")
    return {
        key = "future-quest-item-" .. tostring(candidate.itemID),
        label = string.format("Keep %d %s for a future quest", candidate.needed, candidate.name),
        detail = buybackAvailable
            and string.format("Needed for %s • click to buy back", questText)
            or string.format("Needed for %s • buyback unavailable", questText),
        state = "missing",
        attention = "critical",
        icon = candidate.icon,
        tooltipFunc = function(owner) return FutureItemTooltip(owner, candidate, buybackAvailable) end,
        onClick = buybackAvailable and function() BuyBackFutureItem(candidate.itemID) end or nil,
        clickHint = buybackAvailable and "Click to buy this stack back." or nil,
        onDismiss = function() DismissFutureItem(candidate) end,
        dismissHint = "Dismiss this warning. Selling another stack can warn you again.",
    }
end

local function FutureItemRows(questDB, itemDB)
    if not ns.Get("warnFutureQuestItems") then return {} end
    local source = ns.Get("futureQuestItemsByCharacter")
    if type(source) ~= "table" then return {} end
    local prefix = tostring(ns.CharacterKey()) .. ":"
    local active = CopyTable(source)
    local changed, candidates = false, {}
    for key, record in pairs(source) do
        if type(key) == "string" and key:sub(1, #prefix) == prefix and type(record) == "table" then
            local itemID = tonumber(record.itemID) or tonumber(key:sub(#prefix + 1))
            local candidate = itemID and FutureItemCandidate(itemID, questDB, itemDB)
            if candidate then
                candidates[#candidates + 1] = candidate
            else
                active[key] = nil
                changed = true
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    if changed then ns.Set("futureQuestItemsByCharacter", active, true) end
    ns.BudgetedSort(candidates, function(a, b) return a.name < b.name end)

    local rows = {}
    for index = 1, #candidates do
        local candidate = candidates[index]
        local buybackAvailable = FindBuybackIndex(candidate.itemID) ~= nil
        rows[#rows + 1] = FutureItemRow(candidate, buybackAvailable)
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return rows
end

local function AddAreaCandidate(cache, areaID, questID)
    if not cache then return end
    areaID = tonumber(areaID)
    if not areaID then return end
    local key = tostring(areaID)
    local bucket = cache[key]
    if not bucket then bucket = {}; cache[key] = bucket end
    bucket[#bucket + 1] = questID
end

local function CandidateIDs(questDB, areaID)
    local key = tostring(areaID)
    if candidateCache.__complete then return candidateCache[key] or {} end
    while candidateIndexOwner and not candidateCache.__complete do
        if coroutine.status(candidateIndexOwner) == "dead" then
            -- A provider error cannot strand every future caller behind a stale
            -- lock. The next live coroutine takes ownership and rebuilds.
            candidateIndexOwner = nil
            break
        end
        ns.YieldForBudget(true)
    end
    if candidateCache.__complete then return candidateCache[key] or {} end
    candidateIndexOwner = coroutine.running()
    -- Build into a private table and publish it atomically, so waiting providers
    -- never observe a partially populated area index.
    local buildingCache = {}
    local ids = type(questDB.GetAllIds) == "function" and questDB.GetAllIds() or {}
    for index = 1, #ids do
        local questID = ids[index]
        AddAreaCandidate(buildingCache,
            ns.QuestData.Value(questDB, "zoneOrSort", questID), questID)
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    buildingCache.__complete = true
    candidateCache = buildingCache
    candidateIndexOwner = nil
    return candidateCache[key] or {}
end
ns.GetQuestCandidateIDs = CandidateIDs

local function AddStarterCandidate(buildingCache, seenAreas, areaID, questID)
    areaID = tonumber(areaID)
    if not areaID or areaID <= 0 or seenAreas[areaID] then return end
    seenAreas[areaID] = true
    local key = tostring(areaID)
    local bucket = buildingCache[key]
    if not bucket then
        bucket = {}
        buildingCache[key] = bucket
    end
    bucket[#bucket + 1] = questID
end

local function EntityStarterAreas(entityDB, entityID, cache)
    entityID = tonumber(entityID)
    if not entityID then return {} end
    local cached = cache[entityID]
    if cached then return cached end

    local areas, seen = {}, {}
    local spawns = ns.QuestData.Value(entityDB, "spawns", entityID)
    if type(spawns) == "table" then
        for areaID in pairs(spawns) do
            areaID = tonumber(areaID)
            if areaID and areaID > 0 and not seen[areaID] then
                seen[areaID] = true
                areas[#areas + 1] = areaID
            end
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
    end
    if #areas == 0 then
        local areaID = tonumber(ns.QuestData.Value(entityDB, "zoneID", entityID))
        if areaID and areaID > 0 then areas[1] = areaID end
    end
    cache[entityID] = areas
    return areas
end

local function AddEntityStarterCandidates(buildingCache, seenAreas, entityDB, entityID, areaCache, questID)
    local areas = EntityStarterAreas(entityDB, entityID, areaCache)
    for index = 1, #areas do
        AddStarterCandidate(buildingCache, seenAreas, areas[index], questID)
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
end

-- QuestieDB's quest zone describes where the quest is categorized or completed,
-- which can differ from where the player actually picks it up. Build a separate
-- starter-location index for Quest Progress while retaining CandidateIDs above
-- for instance activity-zone lookups.
local function StarterCandidateIDs(questDB, npcDB, itemDB, objectDB, areaID)
    local key = tostring(areaID)
    if starterCandidateCache.__complete then return starterCandidateCache[key] or {} end
    while starterIndexOwner and not starterCandidateCache.__complete do
        if coroutine.status(starterIndexOwner) == "dead" then
            starterIndexOwner = nil
            break
        end
        ns.YieldForBudget(true)
    end
    if starterCandidateCache.__complete then return starterCandidateCache[key] or {} end

    starterIndexOwner = coroutine.running()
    local buildingCache = {}
    local buildingPvPCache = {}
    local buildingSpecialCache = { ids = {}, profession = {} }
    local buildingAreaCache = not candidateCache.__complete and not candidateIndexOwner and {} or nil
    local npcAreaCache, objectAreaCache = {}, {}
    local ids = type(questDB.GetAllIds) == "function" and questDB.GetAllIds() or {}
    for index = 1, #ids do
        local questID = ids[index]
        local professionQuest, classQuest, eventQuest, areaOrSort = QuestRecordCategories(questDB, questID)
        AddAreaCandidate(buildingAreaCache, areaOrSort, questID)
        if professionQuest or classQuest or eventQuest then
            buildingSpecialCache.ids[#buildingSpecialCache.ids + 1] = questID
        end
        if professionQuest then
            buildingSpecialCache.profession[questID] = professionQuest
        elseif IsPvPQuest(questDB, questID) then
            buildingPvPCache[#buildingPvPCache + 1] = questID
        end
        -- Keep these quests out of every zone before applying display limits
        -- or totals, including when the player stands beside the quest giver.
        local zoneQuest = not eventQuest and not professionQuest
        local seenAreas = {}
        local startedBy = zoneQuest and ns.QuestData.Value(questDB, "startedBy", questID)
        if type(startedBy) == "table" then
            if type(startedBy[1]) == "table" then
                for _, npcID in pairs(startedBy[1]) do
                    AddEntityStarterCandidates(buildingCache, seenAreas, npcDB, npcID,
                        npcAreaCache, questID)
                end
            end
            if type(startedBy[2]) == "table" then
                for _, objectID in pairs(startedBy[2]) do
                    AddEntityStarterCandidates(buildingCache, seenAreas, objectDB, objectID,
                        objectAreaCache, questID)
                end
            end
            if type(startedBy[3]) == "table" then
                for _, itemID in pairs(startedBy[3]) do
                    local npcDrops = ns.QuestData.Value(itemDB, "npcDrops", tonumber(itemID))
                    if type(npcDrops) == "table" then
                        for _, npcID in pairs(npcDrops) do
                            AddEntityStarterCandidates(buildingCache, seenAreas, npcDB, npcID,
                                npcAreaCache, questID)
                        end
                    end
                    local objectDrops = ns.QuestData.Value(itemDB, "objectDrops", tonumber(itemID))
                    if type(objectDrops) == "table" then
                        for _, objectID in pairs(objectDrops) do
                            AddEntityStarterCandidates(buildingCache, seenAreas, objectDB, objectID,
                                objectAreaCache, questID)
                        end
                    end
                    if ns.YieldForBudget then ns.YieldForBudget() end
                end
            end
        end
        if zoneQuest and not next(seenAreas) then
            AddStarterCandidate(buildingCache, seenAreas,
                areaOrSort, questID)
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    buildingCache.__complete = true
    starterCandidateCache = buildingCache
    pvpCandidateCache = buildingPvPCache
    specialCandidateCache = buildingSpecialCache
    if buildingAreaCache then
        buildingAreaCache.__complete = true
        candidateCache = buildingAreaCache
        candidateIndexOwner = nil
    end
    starterIndexOwner = nil
    return starterCandidateCache[key] or {}
end

local function AuraApplications(spellID)
    if ns.IsCombatRestricted and ns.IsCombatRestricted() then return nil end
    if not (C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID) then return nil end
    local ok, aura = pcall(C_UnitAuras.GetPlayerAuraBySpellID, spellID)
    if not ok or IsSecret(aura) or type(aura) ~= "table" then return nil end
    local applications = aura.applications
    if IsSecret(applications) then return 0 end
    return math.max(0, tonumber(applications) or 0)
end

local function QuestXPMultiplier()
    local multiplier = 1
    if AuraApplications(377749) ~= nil then multiplier = multiplier + 0.5 end -- Joyous Journeys
    if AuraApplications(46668) ~= nil then multiplier = multiplier + 0.1 end -- Darkmoon Faire
    if AuraApplications(95987) ~= nil or AuraApplications(24705) ~= nil then
        multiplier = multiplier + 0.1 -- Hallow's End faction buffs
    end
    local wellRested = AuraApplications(429959)
    if wellRested then multiplier = multiplier + wellRested * 0.01 end
    return multiplier
end

local function AdjustedQuestXP(questID, xpMultiplier)
    local database = ResolveQuestXP()
    local row = database and database[questID]
    local questLevel = row and tonumber(row[1])
    local amount = row and tonumber(row[2])
    if not questLevel or questLevel <= 0 or not amount or amount <= 0 then return 0 end

    local playerLevel = tonumber(UnitLevel and UnitLevel("player")) or 0
    if type(GetMaxPlayerLevel) == "function" then
        local ok, maximum = pcall(GetMaxPlayerLevel)
        if ok and not IsSecret(maximum) and playerLevel >= (tonumber(maximum) or math.huge) then return 0 end
    end
    local multiplier = 2 * (questLevel - playerLevel) + 20
    multiplier = math.max(5, math.min(10, multiplier))
    amount = amount * multiplier / 10
    if amount <= 100 then
        amount = 5 * math.floor((amount + 2) / 5)
    elseif amount <= 500 then
        amount = 10 * math.floor((amount + 5) / 10)
    elseif amount <= 1000 then
        amount = 25 * math.floor((amount + 12) / 25)
    else
        amount = 50 * math.floor((amount + 25) / 50)
    end
    return math.floor(amount * (tonumber(xpMultiplier) or 1))
end

local function QuestMoney(questID)
    if type(GetQuestLogRewardMoney) ~= "function" then return nil end
    local ok, value = pcall(GetQuestLogRewardMoney, questID)
    if not ok or IsSecret(value) then return nil end
    value = tonumber(value)
    return value and math.max(0, math.floor(value)) or nil
end

local function FormatNumber(value)
    local text = tostring(math.max(0, math.floor(tonumber(value) or 0)))
    while true do
        local updated, count = text:gsub("^(%-?%d+)(%d%d%d)", "%1,%2")
        text = updated
        if count == 0 then return text end
    end
end

local function FormatMoney(amount)
    amount = math.max(0, math.floor(tonumber(amount) or 0))
    local gold = math.floor(amount / 10000)
    local silver = math.floor((amount % 10000) / 100)
    local copper = amount % 100
    local parts = {}
    if gold > 0 then parts[#parts + 1] = string.format("%dg", gold) end
    if silver > 0 or gold > 0 then parts[#parts + 1] = string.format("%ds", silver) end
    if copper > 0 or #parts == 0 then parts[#parts + 1] = string.format("%dc", copper) end
    return table.concat(parts, " ")
end

-- Instance rows share Quest Progress's reward math without a second zone build.
function ns.QuestTooltipRewards(questID)
    return AdjustedQuestXP(questID, QuestXPMultiplier()), QuestMoney(questID)
end
ns.QuestTooltipNumber = FormatNumber
ns.QuestTooltipMoney = FormatMoney
ns.QuestTrivialRange = TrivialQuestRange

local function QuestScore(questDB, questID, source)
    local playerLevel = UnitLevel and UnitLevel("player") or 0
    local recordedLevel = tonumber(ns.QuestData.Value(questDB, "questLevel", questID))
    local questLevel = recordedLevel or playerLevel
    local requiredLevel = tonumber(ns.QuestData.Value(questDB, "requiredLevel", questID)) or 0
    local score = 1000 - math.abs(questLevel - playerLevel) * 20
    if questLevel >= playerLevel - 3 and questLevel <= playerLevel + 3 then score = score + 120 end
    if requiredLevel > 0 and requiredLevel >= playerLevel - 2 then score = score + 40 end
    if (tonumber(ns.QuestData.Value(questDB, "requiredClasses", questID)) or 0) > 0 then score = score + 80 end
    if ns.QuestData.Value(questDB, "requiredSkill", questID) then score = score + 70 end
    if source and source:find("^Quest giver:", 1, false) then score = score + 35 end
    -- The player's level is only a scoring fallback. Keep unrated quests
    -- out of displayed ranges and avoid inventing a level for the row.
    return score, recordedLevel or 0
end

local function ExcludedQuest(data, questDB, questID, allowInLog)
    if ExcludedFromQuestProgress(questID) then return true end
    local specialFlags = tonumber(data.Value(questDB, "specialFlags", questID)) or 0
    local questFlags = tonumber(data.Value(questDB, "questFlags", questID)) or 0
    return BitSet(specialFlags, 1) or BitSet(questFlags, 4096) or BitSet(questFlags, 32768)
        or data.IsComplete(questID) or (not allowInLog and data.IsInLog(questID))
        or (ns.IsQuestHidden and ns.IsQuestHidden(questID))
end
ns.ExcludedQuest = ExcludedQuest

local function QuestCandidate(data, questDB, npcDB, itemDB, objectDB, questID, xpMultiplier, skills, plan)
    local available, requirement
    if plan then
        requirement = plan.requirement
    else
        if ExcludedQuest(data, questDB, questID) then return nil end
        available, requirement = data.RequirementsMet(questDB, questID, skills)
        if not available then return nil end
    end

    local source, icon, starterKind = data.Starter(questDB, npcDB, itemDB, questID, objectDB)
    if not source and plan then
        local starts = data.Value(questDB, "startedBy", questID)
        local itemID = starts and starts[3] and starts[3][1]
        if itemID then
            source, starterKind = data.Value(itemDB, "name", itemID), "item"
        end
        if not source and plan.inLog then source = "In your log" end
    end
    if not source then return nil end
    local score, questLevel = QuestScore(questDB, questID, source)
    return {
        plan = plan,
        id = questID,
        name = data.Value(questDB, "name", questID) or ("Quest " .. tostring(questID)),
        source = source,
        professionRequirement = requirement,
        starterKind = starterKind,
        icon = icon,
        questLevel = questLevel,
        requiredLevel = tonumber(data.Value(questDB, "requiredLevel", questID)) or 0,
        score = score,
        xp = AdjustedQuestXP(questID, xpMultiplier),
        money = QuestMoney(questID),
    }
end

-- Some entries have only a profession category (for example Cooking).
-- Match the current character without inventing a numeric threshold.
local function SortedProfessionName(sortName, skills)
    local enums = _G.LibQuestieDB and _G.LibQuestieDB.Enum or {}
    local id = enums.professionKeys and tonumber(enums.professionKeys[sortName])
    return skills[id] and skills[id].name
end

local function ClassQuestApplies(questDB, questID)
    if (tonumber(ns.QuestData.Value(questDB, "requiredClasses", questID)) or 0) > 0 then
        return true -- QuestCandidate already checked that the character's class is allowed.
    end
    local classToken
    if UnitClass then _, classToken = UnitClass("player") end
    local enums = _G.LibQuestieDB and _G.LibQuestieDB.Enum or {}
    local classSort = classToken and tonumber((enums.sortKeys or {})[classToken])
    return classSort ~= nil
        and classSort == tonumber(ns.QuestData.Value(questDB, "zoneOrSort", questID))
end

local function SortRawCandidates(candidates)
    ns.BudgetedSort(candidates, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        if a.questLevel ~= b.questLevel then return a.questLevel < b.questLevel end
        return a.name < b.name
    end)
end

local function DungeonDefinitions()
    if dungeonDefinitions then return dungeonDefinitions end
    local catalog = ResolveDungeonCatalog()
    if type(catalog) ~= "table" then return {} end
    local byName, definitions = {}, {}
    for rawAreaID, entry in pairs(catalog) do
        local areaID = tonumber(rawAreaID)
        local name = type(entry) == "table" and entry[1]
        if areaID and not NON_DUNGEON_AREA_IDS[areaID]
            and type(name) == "string" and name ~= "" then
            local definition = byName[name]
            if not definition then
                definition = { id = areaID, areaID = areaID, name = name, areas = {}, areaSet = {} }
                byName[name] = definition
                definitions[#definitions + 1] = definition
            elseif areaID < definition.areaID then
                definition.id, definition.areaID = areaID, areaID
            end
            local function AddArea(value)
                value = tonumber(value)
                if value and value > 0 and not NON_DUNGEON_AREA_IDS[value]
                    and not definition.areaSet[value] then
                    definition.areaSet[value] = true
                    if RAID_AREA_IDS[value] then definition.isRaid = true end
                    definition.areas[#definition.areas + 1] = value
                end
            end
            AddArea(areaID)
            if type(entry[2]) == "table" then
                for index = 1, #entry[2] do AddArea(entry[2][index]) end
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    ns.BudgetedSort(definitions, function(a, b) return a.name < b.name end)
    dungeonDefinitions = definitions
    return dungeonDefinitions
end

-- Include the dungeon's alternate quest sorts (e.g. Uldaman uses 1517)
-- without treating those area IDs as proof of an interior location.
local function DungeonTargetIDs(questDB, definition)
    if definition.targets then return definition.targets end
    local ids, seen = {}, {}
    local function Add(list)
        for _, id in ipairs(list or {}) do
            if not seen[id] then ids[#ids+1], seen[id] = id, true end
        end
    end
    for _, areaID in ipairs(definition.areas) do Add(CandidateIDs(questDB, areaID)) end
    Add(ns.ExtraDungeonTargets(definition.id))
    definition.targets = ids
    return ids
end

local function CandidatesForInstances(data, questDB, npcDB, itemDB, objectDB, xpMultiplier)
    local groups, definitions = {}, DungeonDefinitions()
    if #definitions == 0 then return groups end
    local enums = _G.LibQuestieDB and _G.LibQuestieDB.Enum
    local raidFlag = enums and enums.questFlags and enums.questFlags.RAID or 64
    local function AddGroup(definition, category, candidates)
        if #candidates == 0 then return end
        groups[#groups + 1] = {
            id = definition.id,
            areaID = definition.areaID,
            expansionID = category.kind .. ":" .. tostring(definition.id),
            isRaid = category == RAIDS,
            name = definition.name,
            candidates = candidates,
            summaryIcon = category.icon,
            lastVisited = 0,
        }
    end
    local resolve = ns.CreateDungeonPlanner(data, questDB, npcDB, itemDB, objectDB, function(id)
        return not specialCandidateCache.profession[id] and not IsPvPQuest(questDB, id)
    end)
    for _, definition in ipairs(definitions) do
        local dungeonSteps, raidSteps = {}, {}
        local plans = resolve(definition.id, DungeonTargetIDs(questDB, definition))
        for _, plan in ipairs(plans) do
            local candidate = QuestCandidate(data, questDB, npcDB, itemDB, objectDB,
                plan.id, xpMultiplier, nil, plan)
            if candidate then
                -- Keep a normal zone or class pickup available in its own
                -- list too when it's only here because of a later step.
                local area = tonumber(data.Value(questDB, "zoneOrSort", candidate.id))
                candidate.instanceSort = definition.areaSet[area]
                -- Mixed areas such as Blackrock Spire can contain both kinds.
                -- Use the run's target, even while the player is on a prerequisite.
                local isRaid = definition.isRaid or BitSet(data.Value(questDB, "questFlags", plan.targetID), raidFlag)
                local candidates = isRaid and raidSteps or dungeonSteps
                candidates[#candidates+1] = candidate
            end
        end
        AddGroup(definition, DUNGEONS, dungeonSteps)
        AddGroup(definition, RAIDS, raidSteps)
    end
    return groups
end

local function CandidatesForSpecialCategories(data, questDB, npcDB, itemDB, objectDB, xpMultiplier)
    local result = { profession = {}, class = {}, events = {} }
    StarterCandidateIDs(questDB, npcDB, itemDB, objectDB, nil)
    local skills = data.ProfessionSkills()
    local ids = specialCandidateCache.ids
    for index = 1, #ids do
        local questID = ids[index]
        local profession = specialCandidateCache.profession[questID]
        if profession or not IsPvPQuest(questDB, questID) then
            local candidate = QuestCandidate(data, questDB, npcDB, itemDB, objectDB, questID, xpMultiplier, skills)
            if candidate then
                local eventKey, eventName
                if ns.GetActiveQuestEventCategory then
                    eventKey, eventName = ns.GetActiveQuestEventCategory(questDB, questID)
                end
                if eventKey then
                    local event = result.events[eventKey]
                    if not event then
                        event = { id = eventKey, name = eventName or "Current event", candidates = {} }
                        result.events[eventKey] = event
                    end
                    event.candidates[#event.candidates + 1] = candidate
                elseif profession then
                    if not candidate.professionRequirement and type(profession) == "string" then
                        candidate.professionRequirement = SortedProfessionName(profession, skills)
                    end
                    if profession == true or candidate.professionRequirement then
                        result.profession[#result.profession + 1] = candidate
                    end
                elseif ClassQuestApplies(questDB, questID) then
                    result.class[#result.class + 1] = candidate
                end
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    SortRawCandidates(result.profession)
    SortRawCandidates(result.class)
    for _, event in pairs(result.events) do SortRawCandidates(event.candidates) end
    return result
end

local function QuestRow(candidate, zone, category)
    local label = candidate.questLevel > 0
        and string.format("%s (Level %d)", candidate.name, candidate.questLevel)
        or candidate.name
    local requirement = candidate.professionRequirement
    local context = {
        id = candidate.id,
        name = candidate.name,
        source = candidate.source,
        questLevel = candidate.questLevel,
        requiredLevel = candidate.requiredLevel,
        zoneName = zone and zone.name,
        areaID = zone and zone.areaID,
        starterKind = candidate.starterKind,
        dungeon = zone and zone.expansionID and zone.name,
        isRaid = zone and zone.isRaid,
        raidEntry = zone and zone.raidEntry,
        plan = candidate.plan,
        category = category and category.name,
        professionRequirement = requirement,
        xp = candidate.xp,
        money = candidate.money,
    }
    local row = {
        key = "zone-quest-" .. tostring(candidate.id),
        label = label,
        detail = requirement and (requirement .. " • " .. candidate.source) or candidate.source,
        questContext = context,
        tooltipFunc = ns.ShowQuestTooltip,
        state = "info",
        icon = candidate.icon or QUEST_ICON,
        indentLevel = 1,
        attention = function() return NearbyQuestAttention(candidate.id) end,
        onRightClick = function(owner)
            if ns.ShowQuestContextMenu then ns.ShowQuestContextMenu(owner, context) end
        end,
        rightClickHint = "Right-click for reports, hiding or the Wowhead link.",
    }
    if candidate.plan then
        row.key = zone.expansionID .. "-" .. row.key
        row.rightText, row.detail = ns.DungeonStepText(candidate.plan, candidate.source)
        row.attention = nil
        if candidate.plan.inLog then return row end
    end
    if context.starterKind == "npc" or context.starterKind == "item" then
        row.onClick = function() ns.ShowQuestStarterLocation(context) end
        row.clickHint = function()
            return ns.Get("questPlaceMapPinsDirectly")
                and "Click to pin and open the best recorded quest location, and print its chat link."
                or "Click to send the best recorded quest location to chat."
        end
    end
    return row
end

local function CandidatesForZone(data, questDB, npcDB, itemDB, objectDB, zone, xpMultiplier)
    local candidates = {}
    local ids = StarterCandidateIDs(questDB, npcDB, itemDB, objectDB, zone.areaID)
    for index = 1, #ids do
        local questID = ids[index]
        if not IsPvPQuest(questDB, questID) then
            local candidate = QuestCandidate(data, questDB, npcDB, itemDB, objectDB, questID, xpMultiplier)
            if candidate then candidates[#candidates + 1] = candidate end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    ns.BudgetedSort(candidates, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        if a.questLevel ~= b.questLevel then return a.questLevel < b.questLevel end
        return a.name < b.name
    end)
    return candidates
end

local function PvPCandidateIDs(questDB, npcDB, itemDB, objectDB)
    -- The starter index already walks every quest exactly once. Let that same
    -- pass publish the PvP IDs instead of adding a second catalogue scan.
    StarterCandidateIDs(questDB, npcDB, itemDB, objectDB, nil)
    return pvpCandidateCache
end

local function CandidatesForPvP(data, questDB, npcDB, itemDB, objectDB, xpMultiplier)
    local candidates = {}
    local ids = PvPCandidateIDs(questDB, npcDB, itemDB, objectDB)
    for index = 1, #ids do
        local candidate = QuestCandidate(data, questDB, npcDB, itemDB, objectDB, ids[index], xpMultiplier)
        if candidate then candidates[#candidates + 1] = candidate end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    ns.BudgetedSort(candidates, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        if a.questLevel ~= b.questLevel then return a.questLevel < b.questLevel end
        return a.name < b.name
    end)
    return candidates
end

local function CachedCandidatesForZone(data, questDB, npcDB, itemDB, objectDB, zone, xpMultiplier)
    local level = UnitLevel and UnitLevel("player") or 0
    local cacheKey = table.concat({ ns.CharacterKey(), zone.areaID or 0, level,
        questStateRevision, ns.GetHiddenQuestRevision and ns.GetHiddenQuestRevision() or 0,
        ns.GetQuestEventRevision and ns.GetQuestEventRevision() or 0,
        tostring(xpMultiplier or 1) }, ":")
    local cached = zoneResultCache[cacheKey]
    if cached then
        return cached.candidates
    end
    local candidates = CandidatesForZone(data, questDB, npcDB, itemDB, objectDB, zone, xpMultiplier)
    zoneResultCache[cacheKey] = { candidates = candidates }
    return candidates
end

local function CachedCandidatesForPvP(data, questDB, npcDB, itemDB, objectDB, xpMultiplier)
    local level = UnitLevel and UnitLevel("player") or 0
    local cacheKey = table.concat({ PVP_GROUP_KEY, ns.CharacterKey(), level,
        questStateRevision, ns.GetHiddenQuestRevision and ns.GetHiddenQuestRevision() or 0,
        ns.GetQuestEventRevision and ns.GetQuestEventRevision() or 0,
        tostring(xpMultiplier or 1) }, ":")
    local cached = zoneResultCache[cacheKey]
    if cached then return cached.candidates end
    local candidates = CandidatesForPvP(data, questDB, npcDB, itemDB, objectDB, xpMultiplier)
    zoneResultCache[cacheKey] = { candidates = candidates }
    return candidates
end

local function CachedCandidatesForSpecialCategories(data, questDB, npcDB, itemDB, objectDB, xpMultiplier)
    local level = UnitLevel and UnitLevel("player") or 0
    local cacheKey = table.concat({ "special", ns.CharacterKey(), level,
        questStateRevision, ns.GetHiddenQuestRevision and ns.GetHiddenQuestRevision() or 0,
        ns.GetQuestEventRevision and ns.GetQuestEventRevision() or 0,
        tostring(xpMultiplier or 1) }, ":")
    local cached = zoneResultCache[cacheKey]
    if cached then return cached.categories end
    local categories = CandidatesForSpecialCategories(
        data, questDB, npcDB, itemDB, objectDB, xpMultiplier)
    zoneResultCache[cacheKey] = { categories = categories }
    return categories
end

local function CachedInstanceGroups(data, questDB, npcDB, itemDB, objectDB, xpMultiplier)
    local level = UnitLevel and UnitLevel("player") or 0
    local cacheKey = table.concat({ "instances", ns.CharacterKey(), level,
        questStateRevision, ns.GetHiddenQuestRevision and ns.GetHiddenQuestRevision() or 0,
        ns.GetQuestEventRevision and ns.GetQuestEventRevision() or 0,
        tostring(xpMultiplier or 1) }, ":")
    local cached = zoneResultCache[cacheKey]
    if cached then return cached.groups end
    local groups = CandidatesForInstances(
        data, questDB, npcDB, itemDB, objectDB, xpMultiplier)
    zoneResultCache[cacheKey] = { groups = groups }
    return groups
end

local function QuestPassesPresentationFilters(candidate)
    if candidate.plan and candidate.plan.inLog then return true end
    local starterKind = candidate.starterKind
    if starterKind == "npc" and not ns.Get("questShowNPCStarters") then return false end
    if starterKind == "object" and not ns.Get("questShowObjectStarters") then return false end
    if starterKind == "item" and not ns.Get("questShowItemStarters") then return false end
    if candidate.plan then return true end

    local mode = ns.Get("questDifficultyFilter")
    local questLevel = tonumber(candidate.questLevel) or 0
    local playerLevel = UnitLevel and UnitLevel("player") or 0
    if mode == "nontrivial" and questLevel > 0
        and questLevel - playerLevel < -TrivialQuestRange() then
        return false
    elseif mode == "atlevel" and (questLevel <= 0 or questLevel < playerLevel) then
        return false
    end
    return true
end

local function SortPresentedQuests(candidates)
    local mode = ns.Get("questSortMode")
    ns.BudgetedSort(candidates, function(a, b)
        if a.plan and b.plan and a.plan.attunement ~= b.plan.attunement then
            return a.plan.attunement == true
        end
        if mode == "name" then
            if a.name ~= b.name then return a.name < b.name end
        elseif mode == "level_desc" then
            if a.questLevel ~= b.questLevel then return a.questLevel > b.questLevel end
        elseif mode == "level_asc" then
            if a.questLevel ~= b.questLevel then return a.questLevel < b.questLevel end
        elseif mode == "xp" then
            if (a.xp or 0) ~= (b.xp or 0) then return (a.xp or 0) > (b.xp or 0) end
        elseif mode == "money" then
            if (a.money or 0) ~= (b.money or 0) then return (a.money or 0) > (b.money or 0) end
        else
            if a.score ~= b.score then return a.score > b.score end
        end
        if a.questLevel ~= b.questLevel then return a.questLevel < b.questLevel end
        return a.name < b.name
    end)
end

local function ApplyQuestPresentation(candidates, applyZoneLimit, raidEntry)
    local displayed = {}
    for index = 1, #candidates do
        local candidate = candidates[index]
        local alreadyEarned = raidEntry and raidEntry.hasAmulet and candidate.plan.attunement
        if not alreadyEarned and QuestPassesPresentationFilters(candidate) then
            displayed[#displayed + 1] = candidate
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    SortPresentedQuests(displayed)
    local limit = applyZoneLimit == false and 0
        or math.max(0, math.floor(tonumber(ns.Get("questMaxPerZone")) or 0))
    while limit > 0 and #displayed > limit do
        displayed[#displayed] = nil
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    local totalXP, totalMoney, moneyKnown = 0, 0, false
    for index = 1, #displayed do
        local candidate = displayed[index]
        totalXP = totalXP + (tonumber(candidate.xp) or 0)
        if candidate.money ~= nil then
            moneyKnown = true
            totalMoney = totalMoney + (tonumber(candidate.money) or 0)
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return displayed, totalXP, totalMoney, moneyKnown
end

local function RewardSummary(totalXP, totalMoney, moneyKnown)
    local parts = {}
    if totalXP > 0 then parts[#parts + 1] = FormatNumber(totalXP) .. " XP" end
    if moneyKnown and totalMoney > 0 then parts[#parts + 1] = FormatMoney(totalMoney) end
    if #parts == 0 then return "Expand to review the available quests." end
    return "Total rewards: " .. table.concat(parts, ", ") .. "."
end

local function QuestTotals(candidates)
    local totalXP, totalMoney, moneyKnown = 0, 0, false
    for index = 1, #candidates do
        local candidate = candidates[index]
        totalXP = totalXP + (tonumber(candidate.xp) or 0)
        if candidate.money ~= nil then
            moneyKnown = true
            totalMoney = totalMoney + (tonumber(candidate.money) or 0)
        end
    end
    return totalXP, totalMoney, moneyKnown
end

local function WithoutQuestIDs(candidates, excluded)
    local filtered = {}
    for index = 1, #candidates do
        local candidate = candidates[index]
        if not excluded[candidate.id] then filtered[#filtered + 1] = candidate end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return filtered
end

local function AppendQuestCategoryRows(rows, category)
    local categoryKey = "category:" .. tostring(category.id)
    local function CategoryExpanded() return IsExpanded(categoryKey) end
    local totalXP, totalMoney, moneyKnown = QuestTotals(category.candidates)
    local rewards = RewardSummary(totalXP, totalMoney, moneyKnown)
    local detail = string.format("%d quest%s available", #category.candidates,
        #category.candidates == 1 and "" or "s")
    if rewards ~= "Expand to review the available quests." then
        detail = detail .. " • " .. rewards
    else
        detail = detail .. "."
    end
    rows[#rows + 1] = {
        key = "zone-quests-category-" .. tostring(category.id),
        questSummary = category,
        tooltipFunc = ns.ShowQuestSummaryTooltip,
        label = function()
            return string.format("%s %s", CategoryExpanded() and "−" or "+", category.name)
        end,
        detail = detail,
        tooltip = function()
            return CategoryExpanded()
                and string.format("Collapse %s.", category.name:lower())
                or string.format("Expand %s.", category.name:lower())
        end,
        state = "info",
        icon = category.icon or category.candidates[1].icon or QUEST_ICON,
        attention = category.id == "profession" and function()
            return nearbyProfessionQuestCount > 0 and "warning" or nil
        end or nil,
        onClick = function() ToggleExpanded(categoryKey) end,
        clickHint = function()
            return CategoryExpanded() and "Click to collapse this quest category."
                or "Click to expand this quest category."
        end,
        disclosure = true,
        expanded = CategoryExpanded,
    }
    for index = 1, #category.candidates do
        local row = QuestRow(category.candidates[index], nil, category)
        row.indentLevel = 1
        row.visible = CategoryExpanded
        rows[#rows + 1] = row
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
end

local function AppendZoneRows(rows, zone, options)
    options = options or {}
    local zoneAreaID = zone.expansionID or zone.areaID
    local parentVisible = options.parentVisible or function() return true end
    local indentLevel = tonumber(options.indentLevel) or 0
    local function ZoneExpanded()
        return IsExpanded(zoneAreaID)
    end
    local summary = {
        key = "zone-quests-summary-" .. tostring(zoneAreaID),
        questSummary = zone,
        rightText = zone.raidEntry and zone.raidEntry.label or zone.levelText,
        fitRightText = zone.raidEntry ~= nil or zone.levelText ~= nil,
        tooltipFunc = ns.ShowQuestSummaryTooltip,
        label = function()
            if zone.expansionID then return (ZoneExpanded() and "− " or "+ ") .. zone.name end
            return string.format("%s %d %s quest%s available", ZoneExpanded() and "−" or "+",
                #zone.candidates, zone.name, #zone.candidates == 1 and "" or "s")
        end,
        detail = zone.expansionID and ns.DungeonStepCounts(zone.candidates)
            or RewardSummary(zone.totalXP, zone.totalMoney, zone.moneyKnown),
        tooltip = function()
            if zone.expansionID then return ns.DungeonStepCounts(zone.candidates) end
            return ZoneExpanded()
                and string.format("Collapse the available quests in %s.", zone.name)
                or string.format("Expand the available quests in %s.", zone.name)
        end,
        state = zone.raidEntry and zone.raidEntry.state or "info",
        icon = zone.summaryIcon or zone.candidates[1].icon or QUEST_ICON,
        indentLevel = indentLevel,
        visible = parentVisible,
        clickHint = function()
            return ZoneExpanded() and "Click to collapse this zone." or "Click to expand this zone."
        end,
        onClick = function() ToggleExpanded(zoneAreaID) end,
        disclosure = true,
        expanded = ZoneExpanded,
        attention = function()
            return options.nearbyCurrent and nearbyLowLevelQuestCount > nearbyProfessionQuestCount
                and "warning" or nil
        end,
    }
    rows[#rows + 1] = summary
    for candidateIndex = 1, #zone.candidates do
        local row = QuestRow(zone.candidates[candidateIndex], zone)
        row.indentLevel = indentLevel + 1
        row.visible = function() return parentVisible() and ZoneExpanded() end
        rows[#rows + 1] = row
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
end

local function AppendInstanceGroupRows(rows, category, groups, raidEntries)
    if #groups == 0 then return end
    local questCount = 0
    for index = 1, #groups do questCount = questCount + #groups[index].candidates end
    local function Expanded() return IsContinentExpanded(category.key) end
    rows[#rows + 1] = {
        key = "zone-quests-" .. category.key,
        questSummary = { name = category.title, groups = groups, instancePlans = true,
            raidEntries = raidEntries and raidEntries.overview },
        tooltipFunc = ns.ShowQuestSummaryTooltip,
        label = function()
            return (Expanded() and "− " or "+ ") .. category.title
        end,
        detail = string.format("%d %s • %d quest step%s", #groups,
            #groups == 1 and category.kind or category.key, questCount, questCount == 1 and "" or "s"),
        tooltip = function()
            return (Expanded() and "Collapse " or "Expand ") .. category.title:lower() .. "."
        end,
        clickHint = function()
            return (Expanded() and "Click to collapse " or "Click to expand ") .. category.title:lower() .. "."
        end,
        state = "info",
        icon = category.icon,
        onClick = function() ToggleContinentExpanded(category.key) end,
        disclosure = true,
        expanded = Expanded,
    }
    for index = 1, #groups do
        AppendZoneRows(rows, groups[index], {
            parentVisible = Expanded,
            indentLevel = 1,
        })
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
end

local function Build()
    if not ns.Get("showZoneQuests") then return {} end
    local data = ns.QuestData
    if type(data) ~= "table" then return {} end
    local questDB, npcDB, itemDB, objectDB = data.GetEntities()
    if not questDB then
        return {
            id = "zone-quests-provider",
            title = "Quest Progress",
            rows = {{
                key = "zone-quests-provider",
                label = "Quest records unavailable",
                detail = "Enable QuestieDB and restart WoW to restore quest progress.",
                state = "unavailable",
                icon = QUEST_ICON,
            }},
        }
    end

    RecordCurrentZone()
    local rows = FutureItemRows(questDB, itemDB)
    local _, currentMapID = ns.GetZoneName()
    local currentAreaID = CurrentAreaID(currentMapID)
    local zones = VisitedZones()
    local xpMultiplier = QuestXPMultiplier()

    -- One catalogue pass publishes starter locations, quest areas and every
    -- special-category index before the individual groups are evaluated.
    StarterCandidateIDs(questDB, npcDB, itemDB, objectDB, nil)

    local dungeonGroups, raidGroups, instanceQuestIDs = {}, {}, {}
    local raidEntries
    local cachedGroups = CachedInstanceGroups(
        data, questDB, npcDB, itemDB, objectDB, xpMultiplier)
    for index = 1, #cachedGroups do
        local cachedGroup = cachedGroups[index]
        if cachedGroup.isRaid and not raidEntries then raidEntries = ns.RaidEntries() end
        local raidEntry = cachedGroup.isRaid and raidEntries[cachedGroup.areaID] or nil
        local candidates, totalXP, totalMoney, moneyKnown =
            ApplyQuestPresentation(cachedGroup.candidates, false, raidEntry)
        if #candidates > 0 then
            local group = CopyTable(cachedGroup)
            group.raidEntry = raidEntry
            group.candidates = candidates
            group.totalXP, group.totalMoney, group.moneyKnown = totalXP, totalMoney, moneyKnown
            local groups = group.isRaid and raidGroups or dungeonGroups
            groups[#groups + 1] = group
            for candidateIndex = 1, #candidates do
                local candidate = candidates[candidateIndex]
                if candidate.instanceSort then instanceQuestIDs[candidate.id] = true end
            end
        end
    end

    -- The starter index already separates profession and event quests.
    -- The current zone retains priority over the class category.
    local currentZone, currentQuestIDs = nil, {}
    for index = 1, #zones do
        local zone = zones[index]
        if zone.areaID == currentAreaID then
            local cached = CachedCandidatesForZone(
                data, questDB, npcDB, itemDB, objectDB, zone, xpMultiplier)
            local candidates, totalXP, totalMoney, moneyKnown = ApplyQuestPresentation(
                WithoutQuestIDs(cached, instanceQuestIDs))
            if #candidates > 0 then
                zone.candidates = candidates
                zone.totalXP, zone.totalMoney, zone.moneyKnown = totalXP, totalMoney, moneyKnown
                currentZone = zone
                for candidateIndex = 1, #candidates do
                    currentQuestIDs[candidates[candidateIndex].id] = true
                end
            end
            break
        end
    end

    local specialCached = CachedCandidatesForSpecialCategories(
        data, questDB, npcDB, itemDB, objectDB, xpMultiplier)
    local specialExcluded = CopyTable(instanceQuestIDs)
    for questID in pairs(currentQuestIDs) do specialExcluded[questID] = true end
    local professionCandidates = ApplyQuestPresentation(
        WithoutQuestIDs(specialCached.profession, specialExcluded), false)
    PrepareNearbyQuestWatch(currentZone and currentZone.candidates, professionCandidates,
        questDB, npcDB, itemDB, objectDB, currentAreaID, currentMapID)
    local classCandidates = ApplyQuestPresentation(
        WithoutQuestIDs(specialCached.class, specialExcluded), false)
    local eventCategories = {}
    for eventKey, event in pairs(specialCached.events) do
        local candidates = ApplyQuestPresentation(
            WithoutQuestIDs(event.candidates, specialExcluded), false)
        if #candidates > 0 then
            eventCategories[#eventCategories + 1] = {
                id = "event:" .. tostring(eventKey),
                name = (event.name or "Current event") .. " quests",
                candidates = candidates,
                icon = "Interface\\Icons\\INV_Misc_Ticket_Tarot_01",
            }
        end
    end
    ns.BudgetedSort(eventCategories, function(a, b) return a.name < b.name end)

    local pvpCached = CachedCandidatesForPvP(data, questDB, npcDB, itemDB, objectDB, xpMultiplier)
    local pvpCandidates = ApplyQuestPresentation(pvpCached, false)
    local categorizedQuestIDs = CopyTable(instanceQuestIDs)
    local function ClaimCandidates(candidates)
        for index = 1, #candidates do categorizedQuestIDs[candidates[index].id] = true end
    end
    ClaimCandidates(professionCandidates)
    ClaimCandidates(classCandidates)
    ClaimCandidates(pvpCandidates)
    for index = 1, #eventCategories do ClaimCandidates(eventCategories[index].candidates) end
    if currentZone then ClaimCandidates(currentZone.candidates) end

    local populated = {}
    for index = 1, #zones do
        local zone = zones[index]
        if zone.areaID == currentAreaID then
            if currentZone then populated[#populated + 1] = currentZone end
        else
            local cached = CachedCandidatesForZone(
                data, questDB, npcDB, itemDB, objectDB, zone, xpMultiplier)
            local candidates, totalXP, totalMoney, moneyKnown = ApplyQuestPresentation(
                WithoutQuestIDs(cached, categorizedQuestIDs))
            if #candidates > 0 then
                zone.candidates = candidates
                zone.totalXP, zone.totalMoney, zone.moneyKnown = totalXP, totalMoney, moneyKnown
                populated[#populated + 1] = zone
                ClaimCandidates(candidates)
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    if #populated == 0 and #dungeonGroups == 0 and #raidGroups == 0
        and #professionCandidates == 0 and #classCandidates == 0
        and #pvpCandidates == 0 and #eventCategories == 0 and #rows == 0 then
        return {}
    end

    local continentsByID, continents = {}, {}
    local currentContinentID = select(1, ContinentForMap(currentMapID))
    local historyScope = ns.Get("questHistoryScope")
    local showLevels = ns.Get("questShowZoneLevels")
    local highFirst = ns.Get("questHighLevelZonesFirst")
    if currentZone and showLevels then SetSummaryLevels(currentZone, true) end
    if showLevels or highFirst then
        for _, dungeon in ipairs(dungeonGroups) do SetSummaryLevels(dungeon, showLevels) end
        if highFirst then SortSummaries(dungeonGroups, true) end
    end
    for zoneIndex = 1, #populated do
        local zone = populated[zoneIndex]
        if zone.areaID ~= currentAreaID and historyScope ~= "current" then
            local continentID, continentName = ContinentForMap(zone.mapID)
            if historyScope ~= "continent" or tostring(continentID) == tostring(currentContinentID) then
                if highFirst or showLevels then SetSummaryLevels(zone, showLevels) end
                local key = tostring(continentID)
                local continent = continentsByID[key]
                if not continent then
                    continent = { id = continentID, name = continentName, zones = {}, questCount = 0 }
                    continentsByID[key] = continent
                    continents[#continents + 1] = continent
                end
                continent.zones[#continent.zones + 1] = zone
                continent.questCount = continent.questCount + #zone.candidates
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end

    if currentZone then AppendZoneRows(rows, currentZone, { nearbyCurrent = true }) end

    local continentSortMode = ns.Get("questContinentSortMode")
    ns.BudgetedSort(continents, function(a, b)
        if continentSortMode == "quests" and a.questCount ~= b.questCount then
            return a.questCount > b.questCount
        elseif continentSortMode == "current" then
            local aCurrent = tostring(a.id) == tostring(currentContinentID)
            local bCurrent = tostring(b.id) == tostring(currentContinentID)
            if aCurrent ~= bCurrent then return aCurrent end
        end
        return a.name < b.name
    end)
    local zoneSortMode = ns.Get("questZoneSortMode")
    for continentIndex = 1, #continents do
        local continent = continents[continentIndex]
        SortSummaries(continent.zones, highFirst, zoneSortMode)
        local continentID, continentName = continent.id, continent.name
        local continentZones, continentQuestCount = continent.zones, continent.questCount
        local groupName = tostring(continentID) == "other"
            and "Quests in other zones" or ("Quests in " .. continentName)
        local function ContinentExpanded() return IsContinentExpanded(continentID) end
        rows[#rows + 1] = {
            key = "zone-quests-continent-" .. tostring(continentID),
            questSummary = { name = groupName, groups = continentZones },
            tooltipFunc = ns.ShowQuestSummaryTooltip,
            label = function()
                return string.format("%s %s", ContinentExpanded() and "−" or "+", groupName)
            end,
            detail = string.format("%d visited zone%s • %d quest%s available.", #continentZones,
                #continentZones == 1 and "" or "s", continentQuestCount,
                continentQuestCount == 1 and "" or "s"),
            tooltip = function()
                return ContinentExpanded()
                    and string.format("Collapse visited zones in %s.", continentName)
                    or string.format("Expand visited zones in %s.", continentName)
            end,
            clickHint = function()
                return ContinentExpanded() and "Click to collapse this continent."
                    or "Click to expand this continent."
            end,
            state = "info",
            icon = "Interface\\Icons\\INV_Misc_Map_01",
            onClick = function() ToggleContinentExpanded(continentID) end,
            disclosure = true,
            expanded = ContinentExpanded,
        }
        for zoneIndex = 1, #continentZones do
            AppendZoneRows(rows, continentZones[zoneIndex], {
                parentVisible = ContinentExpanded,
                indentLevel = 1,
            })
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
    end

    AppendInstanceGroupRows(rows, DUNGEONS, dungeonGroups)
    AppendInstanceGroupRows(rows, RAIDS, raidGroups, raidEntries)

    if #professionCandidates > 0 then
        AppendQuestCategoryRows(rows, {
            id = "profession", name = "Profession quests", candidates = professionCandidates,
            icon = "Interface\\Icons\\INV_Scroll_03",
        })
    end
    if #classCandidates > 0 then
        local className = UnitClass and UnitClass("player") or "Class"
        AppendQuestCategoryRows(rows, {
            id = "class", name = tostring(className) .. " quests", candidates = classCandidates,
            icon = "Interface\\Icons\\INV_Misc_Book_09",
        })
    end
    if #pvpCandidates > 0 then
        AppendQuestCategoryRows(rows, {
            id = PVP_GROUP_KEY, name = "PvP quests", candidates = pvpCandidates,
            icon = PvPIcon(),
        })
    end
    for index = 1, #eventCategories do
        AppendQuestCategoryRows(rows, eventCategories[index])
    end
    return {
        id = "zone-quests",
        title = "Quest Progress",
        rows = rows,
    }
end

ns.RegisterProvider("zone-quests", 22, Build)

local events = CreateFrame("Frame")
for _, event in ipairs({
    "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_CONTROL_GAINED",
    "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN", "QUEST_LOG_UPDATE",
    "PLAYER_LEVEL_UP", "PLAYER_LEVEL_CHANGED", "PLAYER_SPECIALIZATION_CHANGED",
    "ACTIVE_COMBAT_CONFIG_CHANGED", "SPELLS_CHANGED", "SKILL_LINES_CHANGED",
    "UPDATE_FACTION", "CHAT_MSG_COMBAT_FACTION_CHANGE", "ADDON_LOADED",
    "MERCHANT_SHOW", "MERCHANT_UPDATE", "MERCHANT_CLOSED",
    "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "BANKFRAME_OPENED", "BANKFRAME_CLOSED",
}) do
    pcall(events.RegisterEvent, events, event)
end
events:SetScript("OnEvent", function(_, event, ...)
    if event == "BAG_UPDATE_DELAYED" or event == "PLAYER_EQUIPMENT_CHANGED"
        or event == "BANKFRAME_OPENED" or event == "BANKFRAME_CLOSED" then
        if not ns.Get("showZoneQuests") or not ns.RaidEntryChanged() then return end
    elseif event == "MERCHANT_SHOW" then
        merchantOpen, merchantInitialized = true, false
        buybackSnapshot = {}
        C_Timer.After(0, function()
            if not merchantOpen then return end
            if ns.QueueBudgetedWork then
                ns.QueueBudgetedWork("merchant-initial-scan", function()
                    return ReadBuybackSnapshot()
                end, function(snapshot)
                    if not merchantOpen then return end
                    buybackSnapshot = snapshot
                    merchantInitialized = true
                    if ns.RequestRefresh then ns.RequestRefresh("zone-quests", "merchant opened") end
                end)
            end
        end)
    elseif event == "MERCHANT_UPDATE" then
        QueueBuybackUpdate()
    elseif event == "MERCHANT_CLOSED" then
        merchantOpen, merchantInitialized = false, false
        buybackSnapshot = {}
    elseif event == "ADDON_LOADED" and (...) == "QuestieDB" then
        candidateCache, starterCandidateCache, pvpCandidateCache = {}, {}, {}
        specialCandidateCache = { ids = {}, profession = {} }
        classSortSet, professionSortSet = nil, nil
        reverseMap, reverseOverride, areaMap, questXP, dungeonCatalog, dungeonDefinitions,
            dungeonAreaNames, dungeonAreaEntrances = nil, nil, nil, nil, nil, nil, nil, nil
        questStarterLocationCache = {}
        parentZones, parentOverrides = nil, nil
        ns.ResetDungeonEvidence()
        dungeonLevelRanges = nil
        candidateIndexOwner, starterIndexOwner = nil, nil
        zoneResultCache = {}
        questStateRevision = questStateRevision + 1
    elseif event == "ZONE_CHANGED_NEW_AREA" or event == "PLAYER_ENTERING_WORLD"
        or event == "PLAYER_CONTROL_GAINED" or event == "PLAYER_LOGIN" then
        reverseMap, reverseOverride = nil, nil
        RecordCurrentZone()
    end
    if event == "QUEST_ACCEPTED" or event == "QUEST_REMOVED" or event == "QUEST_TURNED_IN"
        or event == "QUEST_LOG_UPDATE" or event == "PLAYER_LEVEL_UP"
        or event == "PLAYER_LEVEL_CHANGED" or event == "PLAYER_SPECIALIZATION_CHANGED"
        or event == "ACTIVE_COMBAT_CONFIG_CHANGED" or event == "SPELLS_CHANGED"
        or event == "SKILL_LINES_CHANGED"
        or event == "UPDATE_FACTION" or event == "CHAT_MSG_COMBAT_FACTION_CHANGE" then
        questStateRevision = questStateRevision + 1
        zoneResultCache = {}
    end
    if ns.RequestRefresh then
        local questID
        if event == "QUEST_ACCEPTED" then questID = select(2, ...) or (...)
        elseif event == "QUEST_TURNED_IN" or event == "QUEST_REMOVED" then questID = (...) end
        if (questID and ns.IsLegacyRewardQuest and ns.IsLegacyRewardQuest(questID))
            or (event == "ADDON_LOADED" and (...) == "QuestieDB") then
            ns.RequestRefresh({ "zone-quests", "legacy" }, event)
        else
            ns.RequestRefresh("zone-quests", event)
        end
    end
end)

if C_Timer and C_Timer.NewTicker then
    C_Timer.NewTicker(5, RefreshNearbyLowLevelQuests)
end
