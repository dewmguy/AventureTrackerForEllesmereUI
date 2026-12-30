-------------------------------------------------------------------------------
-- Physical quest locations, distinct from QuestieDB's quest-log categories.
-------------------------------------------------------------------------------
local _, ns = ...

local parents, overrides, dungeons
local source, cache = nil, {}

function ns.ResetDungeonEvidence()
    source, cache = nil, {}
    parents, overrides, dungeons = nil, nil, nil
end

-- Dungeon aliases include outdoor areas. For example, Uldaman quest sort
-- 1517 is physically in the Badlands (3), but subzone 10033 is in 1337.
local function Inside(area, dungeon)
    area = tonumber(area)
    local entry = dungeons and dungeons[dungeon]
    for _ = 1, 8 do
        if not area or area <= 0 then return nil end
        if area == dungeon then return true end
        if not parents then return nil end
        if entry and dungeons[area] and dungeons[area][1] == entry[1] then return true end
        local parent = tonumber(overrides[area] or parents[area])
        if not parent then
            if entry and area == entry[3] then return false end
            if next(parents) then return false end
            return nil
        end
        area = parent
    end
end

-- A group represents alternatives for ONE required step. A source with
-- missing locations cannot prove that the step requires an instance.
local function AddSpawns(group, spawns, dungeon)
    if type(spawns) ~= "table" or not next(spawns) then
        group.unknown = true
        return
    end
    for area, points in pairs(spawns) do
        local inside = Inside(area, dungeon)
        if inside == nil or type(points) ~= "table" or not next(points) then
            group.unknown = true
        elseif inside then
            group.inside = true
        else
            group.outside = true
        end
    end
end

local function AddEntities(group, db, ids, dungeon)
    for _, id in pairs(type(ids) == "table" and ids or {}) do
        AddSpawns(group, db and ns.QuestData.Value(db, "spawns", tonumber(id)), dungeon)
        if group.inside and group.outside then break end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
end

local function AddItem(group, itemDB, npcDB, objectDB, item, dungeon, starter)
    local value = ns.QuestData.Value
    item = tonumber(item)
    -- Common goods can also drop from instance trash and chests. Their
    -- presence there doesn't turn crafting or cloth turn-ins into dungeon quests.
    if not item or not itemDB or (not starter and tonumber(value(itemDB, "class", item)) ~= 12) then
        group.unknown = true
        return
    end
    local npcs = value(itemDB, "npcDrops", item)
    local objects = value(itemDB, "objectDrops", item)
    if not (type(npcs) == "table" and next(npcs) or type(objects) == "table" and next(objects)) then
        group.unknown = true
        return
    end
    for _, field in ipairs({ "vendors", "questRewards", "itemDrops" }) do
        local other = value(itemDB, field, item)
        if type(other) == "table" and next(other) then group.unknown = true end
    end
    AddEntities(group, npcDB, npcs, dungeon)
    AddEntities(group, objectDB, objects, dungeon)
end

-- Only inspect entities referenced by the requested quest. The calling
-- provider already caches its candidates and handles character eligibility.
function ns.DungeonQuestEvidence(questDB, npcDB, itemDB, objectDB, questID, canonicalDungeonID)
    local dungeon = tonumber(canonicalDungeonID)
    if not dungeon or not questDB or not ns.QuestData then return {} end
    if source ~= questDB then
        ns.ResetDungeonEvidence()
        parents, overrides, dungeons = ns.DungeonLocationTables()
        source = questDB
    end
    local byQuest = cache[dungeon]
    if not byQuest then byQuest = {} cache[dungeon] = byQuest end
    if byQuest[questID] then return byQuest[questID] end
    local result = {
        startsInside = false, endsInside = false, insideObjective = false,
        mixed = false, outsideOnly = false,
    }
    local function Read(field)
        return ns.QuestData.Value(questDB, field, questID)
    end
    local allOutside = true
    local function Record(group, key)
        if group.inside and group.outside then result.mixed = true end
        if group.inside and not group.outside and not group.unknown then result[key] = true end
        if group.unknown or group.inside or not group.outside then allOutside = false end
    end
    local function Endpoint(field, key)
        local record = Read(field) or {}
        local group = {}
        AddEntities(group, npcDB, record[1], dungeon)
        AddEntities(group, objectDB, record[2], dungeon)
        for _, id in pairs(record[3] or {}) do
            AddItem(group, itemDB, npcDB, objectDB, id, dungeon, true)
        end
        Record(group, key)
    end
    Endpoint("startedBy", "startsInside")
    Endpoint("finishedBy", "endsInside")

    -- A single mandatory objective inside is enough, even if other tasks
    -- take place outdoors or in a different dungeon.
    local objectives = Read("objectives") or {}
    for index = 1, 3 do
        for _, target in pairs(objectives[index] or {}) do
            local group = {}
            if index == 3 then
                AddItem(group, itemDB, npcDB, objectDB, target[1], dungeon)
            else
                local db = index == 1 and npcDB or objectDB
                AddSpawns(group, db and ns.QuestData.Value(db, "spawns", target[1]), dungeon)
            end
            Record(group, "insideObjective")
        end
    end
    for _, credit in pairs(objectives[5] or {}) do
        local group = {}
        AddEntities(group, npcDB, credit[1], dungeon)
        Record(group, "insideObjective")
    end
    local trigger = Read("triggerEnd")
    if trigger then
        local group = {}
        AddSpawns(group, trigger[2], dungeon)
        Record(group, "insideObjective")
    end
    -- Reputation, spell and auxiliary objectives may have requirements
    -- beyond the locations we can verify.
    local extras = Read("extraObjectives")
    if objectives[4] or objectives[6] or (extras and next(extras)) then allOutside = false end
    result.outsideOnly = allOutside
    byQuest[questID] = result
    return result
end
