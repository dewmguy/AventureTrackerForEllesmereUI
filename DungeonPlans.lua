-- Dungeon preparation follows required edges backwards. A quest's zone tag
-- identifies a candidate, not whether its objectives require an instance.
local _, ns = ...

-- Some class and zone quests have a required objective in another category.
-- Only add the link. Prerequisites, eligibility and names stay in QuestieDB.
local extraTargets = {
    [1581] = { 373, 1654, 95036 }, -- Deadmines
    [209] = { 1654, 95036, 1740 }, -- Shadowfang Keep
    [719] = { 1740 }, -- Blackfathom Deeps
    [491] = { 1701, 1838, 79360, 96264 }, -- Razorfen Kraul
    [796] = { 1951 }, -- Scarlet Monastery
    [1337] = { 1956 }, -- Power in Uldaman (Mage)
    [1477] = { 4143, 4146, 8232, 8236, 8253, 8257, 8413, 8418, 8422, 8425, 9053 }, -- Sunken Temple
    [2557] = { 7463, 7581, 7631, 7643, 97182 }, -- Dire Maul
    [2057] = { 7629, 7647, 97185 }, -- Scholomance
}

function ns.ExtraDungeonTargets(areaID)
    return extraTargets[areaID]
end

-- Forever entry rules are independent of quest levels and the RAID flag.
-- https://news.blizzard.com/en-us/article/24303009/world-of-warcraft-forever-raid-overviewlocations-raid-sizes-and-attunement
-- https://www.wowhead.com/forever/guide/raids/onyxias-lair-attunement-guide
local ONYXIA, DRAKEFIRE = 2159, 16309
local amuletQuests = { Alliance = 6502, Horde = 6602 }
local function EntryQuest(areaID)
    if areaID == ONYXIA and UnitFactionGroup then
        return amuletQuests[UnitFactionGroup("player")]
    end
end

local function Read(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, value = pcall(fn, ...)
    if ok and not (issecretvalue and issecretvalue(value)) then return value end
    return nil
end

-- Recommended levels by dungeon area, never the level of an outdoor
-- prerequisite or of the zone containing the entrance. Sources in
-- docs/DATA_SOURCES_AND_LICENSES.md. Used if Group Finder omits an activity.
local dungeonLevels = {
    [209]   = {22, 30}, -- Shadowfang Keep
    [491]   = {30, 40}, -- Razorfen Kraul
    [717]   = {22, 30}, -- The Stockade
    [718]   = {15, 25}, -- Wailing Caverns
    [719]   = {24, 32}, -- Blackfathom Deeps
    [721]   = {29, 38}, -- Gnomeregan
    [722]   = {37, 46}, -- Razorfen Downs
    [796]   = {28, 45}, -- Scarlet Monastery
    [1176]  = {44, 54}, -- Zul'Farrak
    [1337]  = {42, 52}, -- Uldaman
    [1477]  = {50, 60}, -- Temple of Atal'Hakkar
    [1581]  = {18, 23}, -- The Deadmines
    [1583]  = {55, 60}, -- Blackrock Spire
    [1584]  = {52, 60}, -- Blackrock Depths
    [2017]  = {58, 60}, -- Stratholme
    [2057]  = {58, 60}, -- Scholomance
    [2100]  = {45, 57}, -- Maraudon
    [2437]  = {13, 18}, -- Ragefire Chasm
    [2557]  = {58, 60}, -- Dire Maul
    [16544] = {28, 33}, -- City of Dalaran
    [16550] = {35, 40}, -- The Drowned City
    [16554] = {55, 60}, -- Blackmaw Hold
    [16611] = {15, 20}, -- Ruins of Lordaeron
    [16620] = {48, 53}, -- Alcaz Prison
    [16667] = {58, 60}, -- The Shaper's Terrace
    [16732] = {24, 29}, -- Excavation Site: Wetlands
    [16842] = {40, 45}, -- Krol'dok Stronghold
    [16919] = {13, 18}, -- The Hall of Thanes
}

function ns.GetDungeonLevelRanges(instanceAreas)
    if not C_LFGList or type(instanceAreas) ~= "table" then return dungeonLevels end
    local ids = Read(C_LFGList.GetAvailableActivities, GROUP_FINDER_CATEGORY_ID_DUNGEONS or 2)
    if type(ids) ~= "table" then return dungeonLevels end
    local ranges = {}
    for _, id in ipairs(ids) do
        local info = Read(C_LFGList.GetActivityInfoTable, id)
        if type(info) == "table" then
            local map, low, high = info.mapID, info.minLevelSuggestion, info.maxLevelSuggestion
            if not (issecretvalue and (issecretvalue(map) or issecretvalue(low) or issecretvalue(high)))
                and instanceAreas[map] and type(low) == "number" and type(high) == "number"
                and low > 0 and high >= low then
                local area = instanceAreas[map]
                local range = ranges[area]
                -- A partial list of wings must still cover the entire run.
                if not range and (area == 796 or area == 1583 or area == 2100) then
                    range = dungeonLevels[area]
                end
                ranges[area] = { math.min(low, range and range[1] or low),
                    math.max(high, range and range[2] or high) }
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return setmetatable(ranges, { __index = dungeonLevels })
end

local function AmuletLocation()
    local count = C_Item and C_Item.GetItemCount or GetItemCount
    if Read(C_Item and C_Item.IsEquippedItem or IsEquippedItem, DRAKEFIRE) then return "carried" end
    local carried = Read(count, DRAKEFIRE, false)
    if not carried then return "unknown" end
    if carried > 0 then return "carried" end
    if (Read(count, DRAKEFIRE, true) or 0) > 0 then return "bank" end
    return "missing"
end

-- Bag updates only check one key. Keep the quest paths cached even when
-- moving the amulet between the bank, bags and neck slot.
local lastAmulet
function ns.RaidEntryChanged()
    if not lastAmulet then return false end
    local location = AmuletLocation()
    if location == lastAmulet or location == "unknown" then return false end
    lastAmulet = location
    return true
end

local function DrakefireEntry()
    local location = AmuletLocation()
    if location ~= "unknown" or not lastAmulet then lastAmulet = location end
    if lastAmulet == "carried" then
        return { label="Amulet ready", state="ready", hasAmulet=true,
            hint="You have your Drakefire Amulet. You can leave it in your bags." }
    elseif lastAmulet == "bank" then
        return { label="Amulet in bank", state="warning", hasAmulet=true,
            hint="Take your Drakefire Amulet out of the bank before heading to Onyxia’s Lair." }
    end
    local quest = EntryQuest(ONYXIA)
    if quest and ns.QuestData.IsComplete(quest) then
        return { label="Bring amulet", state="warning",
            hint="You’ve finished the attunement. Carry or equip your Drakefire Amulet to enter." }
    end
    return { label="Amulet required", state="warning",
        hint="Each raider must carry or equip a Drakefire Amulet to enter Onyxia’s Lair." }
end

-- Keep the key check visible on the Raid quests tooltip even after the
-- character finishes the last quest in the lair. Don't create empty groups.
local barrow = { name="The Barrow Deeps", label="No attunement",
    hint="No attunement is needed to enter. One raider needs the Brooch of the Wardens to open the door to the final three bosses." }
local hyjal = { name="Hyjal Summit", label="No attunement",
    hint="You can enter Hyjal Summit without an attunement." }
function ns.RaidEntries()
    local onyxia = DrakefireEntry()
    onyxia.name = "Onyxia's Lair"
    return {
        [ONYXIA]=onyxia, [16871]=barrow, [3606]=hyjal, [16597]=hyjal,
        overview={onyxia, barrow, hyjal},
    }
end

local function Positive(value)
    local id = math.abs(tonumber(value) or 0)
    if id > 0 then return id end
end

local function Prefer(path, id, best, bestID)
    if not best then return true end
    if path.active ~= best.active then return path.active end
    if (path.locked or 0) ~= (best.locked or 0) then
        return (path.locked or 0) < (best.locked or 0)
    end
    if path.distance ~= best.distance then return path.distance < best.distance end
    return id < bestID
end

-- Lore for a Price needs silver bars. Trade goods alone cannot establish
-- a location. Include it as preparation for Back to Uldaman, never as an
-- instance objective in its own right.
-- https://www.wowhead.com/forever/guide/uldaman-dungeon-overview-location-rewards
local function IsRunTarget(areaID, id, evidence)
    if evidence.startsInside or evidence.endsInside or evidence.insideObjective then return true end
    if areaID == 1337 and id == 2199 then return false end
    return not evidence.outsideOnly
end

-- Build once per quest-state revision. Static spawn lookups are separate from
-- log status. Never use nextQuestInChain alone to infer a required step.
function ns.CreateDungeonPlanner(data, db, npcs, items, objects, eligible)
    local skills = data.ProfessionSkills()
    local level = UnitLevel("player")
    local value, complete, inLog = data.Value, data.IsComplete, data.IsInLog
    local memo, visiting = {}, {}

    local function Current(id, depth)
        if visiting[id] or depth > 40 then return nil end
        if memo[id] ~= nil then return memo[id] or nil end
        if ns.YieldForBudget then ns.YieldForBudget() end
        local name = value(db, "name", id)
        if not name or ns.ExcludedQuest(data, db, id, true) or not eligible(id) then
            memo[id] = false
            return nil
        end
        local active = inLog(id) == true
        local allowed, requirement = true, nil
        if not active then allowed, requirement = data.CanPlanDungeonStep(db, id, skills) end
        if not allowed then memo[id] = false return nil end

        local minimum = tonumber(value(db, "requiredLevel", id)) or 0
        -- A live log entry is stronger evidence than missing history.
        if active or data.ChainRequirementsMet(db, id) then
            local step = { id=id, inLog=active, requirement=requirement, distance=0,
                locked=not active and minimum > level and minimum or nil }
            memo[id] = { steps={step}, active=active, locked=step.locked, distance=0 }
            return memo[id]
        end

        visiting[id] = true
        local result = { steps={}, active=false, distance=0 }
        local added = {}
        local function Merge(path)
            if not path then return false end
            for _, step in ipairs(path.steps) do
                if not added[step.id] then
                    result.steps[#result.steps+1] = {
                        id=step.id, inLog=step.inLog, locked=step.locked,
                        distance=step.distance+1, requirement=step.requirement,
                    }
                    added[step.id] = true
                end
            end
            result.active = result.active or path.active
            result.distance = math.max(result.distance, path.distance+1)
            result.locked = math.max(result.locked or 0, path.locked or 0)
            return true
        end

        -- Any single predecessor suffices. Prefer an active path, then one
        -- the character can start now, then the shorter route.
        local best, bestID, needsOne
        for _, raw in pairs(value(db, "preQuestSingle", id) or {}) do
            local prior = Positive(raw)
            if prior and complete(prior) then needsOne = false break end
            if prior then
                needsOne = true
                local path = Current(prior, depth+1)
                if path and Prefer(path, prior, best, bestID) then best, bestID = path, prior end
            end
        end
        local valid = not needsOne or Merge(best)
        for _, raw in pairs(value(db, "preQuestGroup", id) or {}) do
            local prior = Positive(raw)
            if prior and not complete(prior) then valid = valid and Merge(Current(prior, depth+1)) end
        end
        local parent = Positive(value(db, "parentQuest", id))
        if parent and not inLog(parent) then valid = valid and Merge(Current(parent, depth+1)) end
        local gate = Positive(value(db, "availableStartingWith", id))
        if gate and not inLog(gate) and not complete(gate) then
            valid = valid and Merge(Current(gate, depth+1))
        end
        visiting[id] = nil
        -- An unmet requirement with no recorded route isn't a free pickup.
        memo[id] = valid and #result.steps > 0 and result or false
        return memo[id] or nil
    end

    return function(areaID, targets)
        local plans, current = {}, {}
        local function AddTarget(targetID, attunement)
            if ns.YieldForBudget then ns.YieldForBudget() end
            local path = Current(targetID, 0)
            if path then
                local destination = ns.DungeonQuestEvidence(db, npcs, items, objects, targetID, areaID)
                if attunement or IsRunTarget(areaID, targetID, destination) then
                    for _, step in ipairs(path.steps) do
                        local existing = current[step.id]
                        -- Prefer the nearest actual instance objective to a
                        -- mixed pickup (e.g. the Shattered Necklace).
                        local confirmed = destination.insideObjective or destination.endsInside or destination.startsInside
                        local priority = attunement and -1 or (confirmed and 0 or 100) + step.distance
                        if not existing or priority < existing.priority
                            or (priority == existing.priority and targetID < existing.targetID) then
                            local plan = existing or {}
                            if not existing then
                                plans[#plans+1], current[step.id] = plan, plan
                            end
                            plan.id, plan.priority = step.id, priority
                            plan.attunement = attunement
                            plan.inLog, plan.locked = step.inLog, step.locked
                            plan.requirement = step.requirement
                            plan.targetID, plan.targetName = targetID, value(db, "name", targetID)
                            plan.targetLevel = tonumber(value(db, "requiredLevel", targetID)) or 0
                            plan.evidence = step.id == targetID and destination
                                or ns.DungeonQuestEvidence(db, npcs, items, objects, step.id, areaID)
                        end
                    end
                end
            end
        end
        for _, targetID in ipairs(targets) do AddTarget(targetID) end
        -- The amulet is earned outside Onyxia's Lair. Follow the real
        -- prerequisite edges, including alternate and parallel steps.
        local entry = EntryQuest(areaID)
        if entry then AddTarget(entry, true) end
        return plans
    end
end

function ns.DungeonStepText(plan, source)
    local e = plan.evidence
    local status, detail
    if plan.inLog then status = "In your log"
    elseif plan.locked then status = "Requires level " .. plan.locked
    elseif e.startsInside then status = "Pick up inside"
    else status = "To pick up" end
    if plan.attunement then
        local hint = not plan.inLog and source
        return status, "Drakefire Amulet" .. (hint and (" • " .. hint) or " • Onyxia attunement")
    elseif plan.id ~= plan.targetID then
        detail = (e.startsInside and "Starts inside • " or "Before the run • ") .. "Leads to " .. plan.targetName
        if plan.targetLevel > UnitLevel("player") then
            detail = detail .. " (requires level " .. plan.targetLevel .. ")"
        end
    elseif e.startsInside and plan.locked then
        detail = "Pick up inside"
    elseif e.startsInside and plan.inLog then
        detail = e.insideObjective and "Complete the objective inside"
            or (e.endsInside and "Turn in inside" or "Picked up inside")
    elseif e.endsInside then
        detail = "Turn in inside"
    elseif e.insideObjective then
        detail = "Complete the objective inside"
    elseif e.mixed then
        detail = "Can also be completed outside"
    end
    if not plan.inLog and source and plan.id == plan.targetID then
        detail = detail and (detail .. " • " .. source) or source
    end
    return status, detail or source
end

function ns.DungeonStepCounts(candidates)
    local active, pickup, inside, locked = 0, 0, 0, 0
    for _, candidate in ipairs(candidates) do
        local plan = candidate.plan
        if plan.inLog then active = active+1
        elseif plan.locked then locked = locked+1
        elseif plan.evidence.startsInside then inside = inside+1
        else pickup = pickup+1 end
    end
    local parts = {}
    if active > 0 then parts[#parts+1] = active .. " in your log" end
    if pickup > 0 then parts[#parts+1] = pickup .. " to pick up" end
    if inside > 0 then parts[#parts+1] = inside .. " inside" end
    if locked > 0 then parts[#parts+1] = locked .. " level-locked" end
    return table.concat(parts, " • ")
end
