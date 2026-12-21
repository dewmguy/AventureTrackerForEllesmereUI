-------------------------------------------------------------------------------
-- Adventure Tracker: local fishing and skinning observations.
-------------------------------------------------------------------------------
local _, ns = ...

local SKINNING_SPELLS = { [8613] = true, [8617] = true, [8618] = true, [10768] = true }
local pendingSkinning
local pendingCatch
local recordedCast
local nonContainers = {}
local MAX_PENDING_CONTAINERS = 128

local function IsSecret(value)
    return issecretvalue and issecretvalue(value)
end

local function Now()
    return GetTime and GetTime() or 0
end

local function SpellName(spellID)
    if C_Spell and C_Spell.GetSpellName then
        local ok, value = pcall(C_Spell.GetSpellName, spellID)
        if ok and type(value) == "string" then return value end
    end
    if GetSpellInfo then
        local ok, value = pcall(GetSpellInfo, spellID)
        if ok and type(value) == "table" then value = value.name end
        if ok and type(value) == "string" then return value end
    end
end

local function CastSent(unit, arg2, arg3, arg4)
    if unit ~= "player" then return end
    local spellID = type(arg4) == "number" and arg4 or nil
    local spell = spellID and SpellName(spellID) or (type(arg2) == "string" and arg2 or nil)
    pendingSkinning = nil
    if (spellID and SKINNING_SPELLS[spellID]) or spell == "Skinning" then
        pendingSkinning = {
            at = Now(),
            castGUID = spellID and type(arg3) == "string" and arg3 or nil,
        }
    end
end

local function PendingMatches(castGUID)
    if not pendingSkinning then return false end
    if pendingSkinning.castGUID and type(castGUID) == "string" and castGUID:find("^Cast%-") then
        return pendingSkinning.castGUID == castGUID
    end
    return true
end

local function FishingWindow()
    if type(IsFishingLoot) ~= "function" then return false end
    local ok, value = pcall(IsFishingLoot)
    return ok and not IsSecret(value) and value == true
end

local function LootItems()
    if type(GetNumLootItems) ~= "function" or type(GetLootSlotLink) ~= "function" then return nil end
    local result = {}
    local count = GetNumLootItems() or 0
    for index = 1, math.min(50, count) do
        local okLink, link = pcall(GetLootSlotLink, index)
        local itemID = okLink and not IsSecret(link) and type(link) == "string" and tonumber(link:match("item:(%d+)"))
        if itemID then
            local quantity, name = 1, nil
            if GetLootSlotInfo then
                local okInfo, _, itemName, itemCount = pcall(GetLootSlotInfo, index)
                if okInfo and not IsSecret(itemName) and not IsSecret(itemCount) then
                    name = type(itemName) == "string" and itemName or nil
                    quantity = math.max(1, tonumber(itemCount) or 1)
                end
            end
            result[#result + 1] = { itemID = itemID, name = name, count = quantity, slot = index }
        end
    end
    return #result > 0 and result or nil
end

local function AddObservation(bucket, items)
    if type(bucket.items) ~= "table" then bucket.items = {} end
    bucket.windows = (tonumber(bucket.windows) or 0) + 1
    bucket.lastSeen = time and time() or 0
    local seen = {}
    for _, item in ipairs(items) do
        local key = tostring(item.itemID)
        local row = bucket.items[key]
        if type(row) ~= "table" then
            row = { itemID = item.itemID, name = item.name, count = 0, windows = 0 }
            bucket.items[key] = row
        end
        row.name = item.name or row.name
        row.count = (tonumber(row.count) or 0) + (tonumber(item.count) or 1)
        if not seen[key] then row.windows = (tonumber(row.windows) or 0) + 1; seen[key] = true end
    end
end

local function CanIdentifyContainers()
    return C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemID
        and C_Container.GetContainerItemInfo and ItemLocation and ItemLocation.CreateFromBagAndSlot
        and C_Item and C_Item.GetItemGUID
end

local function BagItemGUID(bag, slot)
    local location = ItemLocation:CreateFromBagAndSlot(bag, slot)
    local ok, guid = pcall(C_Item.GetItemGUID, location)
    if ok and not IsSecret(guid) then return guid end
end

-- Match newly looted containers by their individual item GUIDs, skipping
-- ordinary fish after the first catch.
local function FindContainers(wanted)
    local found = {}
    for bag = 0, NUM_BAG_SLOTS or 4 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local id = C_Container.GetContainerItemID(bag, slot)
            if not IsSecret(id) and id and wanted[id] then
                local info = C_Container.GetContainerItemInfo(bag, slot)
                if not info or IsSecret(info.hasLoot) then
                    wanted[id] = nil
                elseif info.hasLoot then
                    local guid = BagItemGUID(bag, slot)
                    if guid then found[guid] = id else wanted[id] = nil end
                elseif info.hasLoot == false then
                    nonContainers[id] = true
                    wanted[id] = nil
                end
            end
        end
    end
    return found
end

local function WatchCatch(mapID, items, castID)
    if not CanIdentifyContainers() then return end
    local wanted = {}
    for _, item in ipairs(items) do
        if not nonContainers[item.itemID] then wanted[item.itemID] = true end
    end
    if not next(wanted) then return end
    local before = FindContainers(wanted)
    if next(wanted) then
        pendingCatch = { mapID = mapID, castID = castID, wanted = wanted, before = before }
    end
end

local function MatchCatch(catch)
    local found = FindContainers(catch.wanted)
    for guid, id in pairs(found) do
        if not catch.before[guid] then
            local db = ns.DB()
            db.fishedContainers = db.fishedContainers or {}
            local sources = db.fishedContainers
            -- Bound the history of unopened, traded or discarded containers.
            local oldest, count = nil, 0
            for key, source in pairs(sources) do
                count = count + 1
                if not oldest or source.at < sources[oldest].at then oldest = key end
            end
            if count >= MAX_PENDING_CONTAINERS then sources[oldest] = nil end
            sources[guid] = { itemID = id, mapID = catch.mapID, castID = catch.castID, at = time() }
            catch.wanted[id] = nil
        end
    end
end

local function FinishCatch()
    local catch = pendingCatch
    if not catch then return end
    pendingCatch = nil
    MatchCatch(catch)
    -- Auto-loot can close the window before the new bag slot is populated.
    if catch.cleared and next(catch.wanted) and C_Timer and C_Timer.After then
        pendingCatch = catch
        C_Timer.After(0.5, function()
            if pendingCatch ~= catch then return end
            pendingCatch = nil
            MatchCatch(catch)
        end)
    end
end

local function ContainerSource(items, sources)
    local guid
    if GetLootSourceInfo then
        for _, item in ipairs(items) do
            local ok, source, _, another = pcall(GetLootSourceInfo, item.slot)
            if IsSecret(source) or IsSecret(another) or another then return end
            if ok and source then
                if not sources[source] or (guid and guid ~= source) then return end
                guid = source
            end
        end
    end
    if guid then return guid end
    -- If the client omits the source, only accept a single locked container
    -- across all bags, including any containers acquired outside fishing.
    if not CanIdentifyContainers() then return end
    for bag = 0, NUM_BAG_SLOTS or 4 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and not IsSecret(info.isLocked) and info.isLocked
                and not IsSecret(info.hasLoot) and info.hasLoot then
                if guid then return end
                guid = BagItemGUID(bag, slot)
                if not guid or not sources[guid] then return end
            end
        end
    end
    return guid
end

-- A single item ID is enough for the common case. Preserve stacks and
-- multi-item catches together so later corrections can distinguish them.
local function CastItems(items)
    if #items == 1 and items[1].count == 1 then return items[1].itemID end
    local result = {}
    for _, item in ipairs(items) do
        result[item.itemID] = (result[item.itemID] or 0) + item.count
    end
    return result
end

local function RecordContents(items)
    local sources = ns.DB().fishedContainers
    if not sources or not next(sources) then return end
    items = items or LootItems()
    if not items then return end
    local guid = ContainerSource(items, sources)
    local source = sources[guid]
    if not source then return end
    sources[guid] = nil -- reopening a partially looted container must not count twice
    local bucket = ns.GetObservedGathering(source.mapID, "fishing")
    local parent = bucket and bucket.items[tostring(source.itemID)]
    if not parent then return end
    parent.contents = parent.contents or {}
    AddObservation(parent.contents, items)
    if source.castID then
        parent.contents.byCast = parent.contents.byCast or {}
        parent.contents.byCast[source.castID] = CastItems(items)
    end
    if ns.RequestRefresh then ns.RequestRefresh("professions", "fished container opened") end
end

local function Record(kind, items)
    local zoneName, mapID = ns.GetZoneName()
    if not mapID then return end
    local db = ns.DB()
    if type(db.observedGatheringByZone) ~= "table" then db.observedGatheringByZone = {} end
    local zoneKey = tostring(mapID)
    local zone = db.observedGatheringByZone[zoneKey]
    if type(zone) ~= "table" then
        zone = {}
        db.observedGatheringByZone[zoneKey] = zone
    end
    zone.name = zoneName
    if type(zone[kind]) ~= "table" then zone[kind] = {} end
    local bucket = zone[kind]
    AddObservation(bucket, items)
    if kind == "fishing" then
        recordedCast = true
        bucket.casts = bucket.casts or {}
        bucket.lastCastID = (bucket.lastCastID or 0) + 1
        bucket.casts[bucket.lastCastID] = CastItems(items)
        WatchCatch(mapID, items, bucket.lastCastID)
    end
    if ns.RequestRefresh then ns.RequestRefresh("professions", "gathering observation") end
end

local function LootOpened(isFromItem)
    -- A bottle can be a catch. Opening it creates a separate loot window,
    -- even if a fishing cast is still in progress.
    local skinning = pendingSkinning
    pendingSkinning = nil
    if IsSecret(isFromItem) or (recordedCast and not isFromItem) then return end
    if pendingCatch then
        MatchCatch(pendingCatch)
        pendingCatch = nil
    end
    if isFromItem then return RecordContents() end
    local kind
    if FishingWindow() then
        kind = "fishing"
    elseif skinning and skinning.succeeded and Now() - skinning.at <= 8 then
        kind = "skinning"
    end
    if not kind then return end
    local items = LootItems()
    if not items then return end
    -- A source GUID can identify item loot even when the opening event
    -- lacks its container flag. Never count these slots as a second cast.
    if GetLootSourceInfo and kind == "fishing" then
        local nested
        for index = #items, 1, -1 do
            local item = items[index]
            local ok, guid = pcall(GetLootSourceInfo, item.slot)
            if ok and not IsSecret(guid) and type(guid) == "string" and guid:match("^Item%-") then
                nested = nested or {}
                nested[#nested + 1] = table.remove(items, index)
            end
        end
        if nested then RecordContents(nested) end
        if #items == 0 then return end
    end
    Record(kind, items)
end

function ns.GetObservedGathering(mapID, kind)
    local root = ns.DB().observedGatheringByZone
    local zone = type(root) == "table" and root[tostring(mapID or "")]
    local bucket = type(zone) == "table" and zone[kind]
    return type(bucket) == "table" and bucket or nil
end

-- Each loot window is one successful cast. A stack, or multiple slots for
-- the same item, contributes just once. Keep the raw quantity for skinning.
function ns.ObservedCatchCount(item, windows)
    local catches = tonumber(item.windows)
    if not catches or catches <= 0 then catches = tonumber(item.count) or 0 end
    return math.min(windows, math.max(0, catches))
end

-- Old saves have aggregate totals only. A single stray Scroll of Agility
-- alongside a bottle is the reported pre-0.9.119 case. Only isolate it when
-- the totals prove that every loot window contained exactly one item type.
-- Don't guess which container it came from, or filter later direct catches.
local function SeparateLegacyLoot()
    for _, zone in pairs(ns.DB().observedGatheringByZone or {}) do
        local bucket = zone.fishing
        if bucket and bucket.items and not bucket.casts and not bucket.legacyChecked then
            bucket.legacyChecked = true
            local scroll = bucket.items["3012"]
            if scroll and scroll.count == 1 and scroll.windows == 1 and bucket.items["6307"]
                and not scroll.contents then
                local total = 0
                for _, item in pairs(bucket.items) do total = total + (item.windows or 0) end
                if total == bucket.windows then
                    bucket.unassignedLoot = scroll
                    bucket.items["3012"] = nil
                    bucket.windows = bucket.windows - 1
                end
            end
        end
    end
end

local containers = {
    [6307] = true, -- Message in a Bottle
    [6351] = true, [6352] = true, [6353] = true, [6354] = true, -- crates and chests
    [6355] = true, [6356] = true, [6357] = true,
    [13874] = true, [13875] = true, [13881] = true,
}

function ns.AssignFishingLoot(owner, mapID, item)
    local bucket = ns.GetObservedGathering(mapID, "fishing")
    if not bucket or bucket.unassignedLoot ~= item then return end
    local entries = {}
    local function Assign(parent)
        if ns.GetObservedGathering(mapID, "fishing") ~= bucket or bucket.unassignedLoot ~= item then return end
        if parent then
            if bucket.items[tostring(parent.itemID)] ~= parent then return end
            parent.contents = parent.contents or {}
            AddObservation(parent.contents, { item })
        else
            AddObservation(bucket, { item })
        end
        bucket.unassignedLoot = nil
        if ns.RequestRefresh then ns.RequestRefresh("professions", "fishing loot assigned") end
    end
    for _, parent in pairs(bucket.items) do
        if (containers[parent.itemID] or parent.contents) and parent.name
            and (not parent.contents or parent.contents.windows < parent.count) then
            entries[#entries + 1] = { text = parent.name, action = function() Assign(parent) end }
        end
    end
    table.sort(entries, function(a, b) return a.text < b.text end)
    entries[#entries + 1] = { text = "Caught directly", action = function() Assign(nil) end }
    ns.ShowContextMenu(owner, item.name or "Choose a source", entries)
end

-- Forget a single cast only when its last direct result is removed.
local function RemoveRecordedItem(bucket, itemID)
    for id = bucket.lastCastID or 0, 1, -1 do
        local catch = bucket.casts[id]
        if catch == itemID then
            bucket.casts[id] = nil
            return 1, 1, id
        elseif type(catch) == "table" and catch[itemID] then
            local quantity = catch[itemID]
            catch[itemID] = nil
            if next(catch) then return quantity, 0, id end
            bucket.casts[id] = nil
            return quantity, 1, id
        end
    end
    return 1, 1
end

function ns.ConfirmRemoveObservedCatch(mapID, item, name, zoneName)
    local bucket = ns.GetObservedGathering(mapID, "fishing")
    local key = tostring(item.itemID)
    if item.contents or not bucket or not bucket.items or bucket.items[key] ~= item then return end
    local message = string.format("Remove one catch of %s from your account's fishing history in %s?", name, zoneName)
    ns.ConfirmTrackerAction(message, function()
        -- The player may have changed zones or reset history while the prompt was open.
        if item.contents or ns.GetObservedGathering(mapID, "fishing") ~= bucket or bucket.items[key] ~= item then return end
        local windows = tonumber(bucket.windows) or 0
        local catches = ns.ObservedCatchCount(item, windows)
        local quantity, removed, castID = RemoveRecordedItem(bucket, item.itemID)
        local sources = ns.DB().fishedContainers
        for guid, source in pairs(sources or {}) do
            if source.mapID == mapID and source.itemID == item.itemID
                and (catches <= 1 or (castID and source.castID == castID)) then
                sources[guid] = nil
            end
        end
        if catches <= 1 then
            bucket.items[key] = nil
        else
            item.windows = catches - 1
            item.count = math.max(item.windows, (tonumber(item.count) or 0) - quantity)
        end
        -- Correct one separate loot window. Older saves do not record which
        -- items shared a window, so preserve the largest remaining sample.
        local remaining = math.max(0, windows - removed)
        for _, other in pairs(bucket.items) do
            remaining = math.max(remaining, ns.ObservedCatchCount(other, windows))
        end
        bucket.windows = next(bucket.items) and remaining or 0
        if ns.RequestRefresh then ns.RequestRefresh("professions", "gathering observation corrected") end
    end)
end

function ns.ResetObservedGathering()
    pendingCatch = nil
    recordedCast = nil
    ns.DB().fishedContainers = nil
    ns.DB().observedGatheringByZone = nil
    if ns.RequestRefresh then ns.RequestRefresh("professions", "gathering observations reset") end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("LOOT_OPENED")
events:RegisterEvent("LOOT_CLOSED")
events:RegisterEvent("LOOT_SLOT_CLEARED")
events:SetScript("OnEvent", function(_, event, arg1, isFromItem)
    if event == "PLAYER_LOGIN" then SeparateLegacyLoot()
    elseif event == "LOOT_OPENED" then LootOpened(isFromItem)
    elseif event == "LOOT_SLOT_CLEARED" and pendingCatch then pendingCatch.cleared = true
    elseif event == "LOOT_CLOSED" then
        recordedCast = nil
        pendingSkinning = nil
        FinishCatch()
    end
end)

local spells = CreateFrame("Frame")
for _, event in ipairs({
    "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_FAILED",
    "UNIT_SPELLCAST_FAILED_QUIET", "UNIT_SPELLCAST_INTERRUPTED",
}) do
    if spells.RegisterUnitEvent then pcall(spells.RegisterUnitEvent, spells, event, "player")
    else pcall(spells.RegisterEvent, spells, event) end
end
spells:SetScript("OnEvent", function(_, event, arg1, arg2, arg3, arg4)
    if event == "UNIT_SPELLCAST_SENT" then
        CastSent(arg1, arg2, arg3, arg4)
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" and arg1 == "player" then
        if PendingMatches(arg2) then pendingSkinning.succeeded = true end
    elseif arg1 == "player" and PendingMatches(arg2) then
        pendingSkinning = nil
    end
end)
