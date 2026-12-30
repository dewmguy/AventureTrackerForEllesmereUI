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
        for _, targetID in ipairs(targets) do
            if ns.YieldForBudget then ns.YieldForBudget() end
            local path = Current(targetID, 0)
            if path then
                local destination = ns.DungeonQuestEvidence(db, npcs, items, objects, targetID, areaID)
                if IsRunTarget(areaID, targetID, destination) then
                    for _, step in ipairs(path.steps) do
                        local existing = current[step.id]
                        -- Prefer the nearest actual instance objective to a
                        -- mixed pickup (e.g. the Shattered Necklace).
                        local confirmed = destination.insideObjective or destination.endsInside or destination.startsInside
                        local priority = (confirmed and 0 or 100) + step.distance
                        if not existing or priority < existing.priority
                            or (priority == existing.priority and targetID < existing.targetID) then
                            local plan = existing or {}
                            if not existing then
                                plans[#plans+1], current[step.id] = plan, plan
                            end
                            plan.id, plan.priority = step.id, priority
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
    if plan.id ~= plan.targetID then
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
