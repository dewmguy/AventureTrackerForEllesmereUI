-------------------------------------------------------------------------------
-- Adventure Tracker: the character exploration behind the Explorer Legacy point.
-------------------------------------------------------------------------------
local _, ns = ...

local zones = ns.ExplorationZones
local cache, mapByAchievement = {}, {}
local revision = 0
-- Entering a capital switches the player's map before its discovery event.
local cityZones = { [1453] = 1429, [1454] = 1411, [1455] = 1426,
    [1456] = 1412, [1457] = 1438, [1458] = 1420 }
local EXPLORER_ICON = 237387
local regions = {
    [1414] = { name = "Kalimdor", icon = 236807 },
    [1415] = { name = "Eastern Kingdoms", icon = 236759 },
}

for mapID, zone in pairs(zones) do mapByAchievement[zone.achievement] = mapID end

function ns.IsExplorerChallenge(id)
    -- Forever has separate Explorer rewards for its rulesets.
    return id == 62382 or id == 64015
end

local function Public(value)
    if _G.issecretvalue and _G.issecretvalue(value) then return nil end
    return value
end

local function MapName(id, fallback)
    if C_Map and C_Map.GetMapInfo then
        local ok, info = pcall(C_Map.GetMapInfo, id)
        if ok and info and Public(info.name) then return info.name end
    end
    return fallback
end

local function CurrentZone()
    local name, id = ns.GetZoneName()
    name, id = Public(name), Public(id)
    if zones[id] then return id end
    if cityZones[id] then return cityZones[id] end
    for mapID, zone in pairs(zones) do
        if zone.name == name then return mapID end
    end
end

local function Earned(id, account)
    if not GetAchievementInfo then return false end
    local ok, _, _, _, done, _, _, _, _, _, _, _, _, mine = pcall(GetAchievementInfo, id)
    return ok and Public(done) == true and (account or Public(mine) ~= false)
end

-- Match the actual criterion. Its position in the UI varies by language and build.
local function FindSpot(zone, asset, criterion, name)
    if asset and zone.areas[asset] then return asset, zone.areas[asset] end
    for overlay, spot in pairs(zone.areas) do
        if spot[1] == criterion or spot[4] == name then return overlay, spot end
    end
end

local function ReadZone(mapID, zone)
    if cache[mapID] then return cache[mapID] end
    local started = revision
    local result = { map = mapID, name = MapName(mapID, zone.name), missing = {} }
    if not Earned(zone.achievement, false) then
        local ok, count = pcall(GetAchievementNumCriteria, zone.achievement)
        if not ok or type(Public(count)) ~= "number" or count < 1 then return end
        result.total = count
        local seen = {}
        for i = 1, count do
            local success, name, _, done, _, _, _, _, asset, _, criterion =
                pcall(GetAchievementCriteriaInfo, zone.achievement, i)
            -- An unanswered query is not evidence that the area is undiscovered.
            if not success or type(Public(done)) ~= "boolean" then return end
            if not done then
                name = Public(name)
                local id, spot = FindSpot(zone, Public(asset), Public(criterion), name)
                if not id or seen[id] then return end
                seen[id] = true
                result.missing[#result.missing + 1] = {
                    id = id, x = spot[2], y = spot[3],
                    name = name and name ~= "" and name or spot[4],
                }
            end
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
        table.sort(result.missing, function(a, b) return a.name < b.name end)
    end
    if started == revision then cache[mapID] = result end
    return result
end

function ns.InvalidateExploration(event, achievementID)
    revision = revision + 1
    if event == "PLAYER_LOGIN" or event == "RECEIVED_ACHIEVEMENT_LIST" then
        cache = {}
    else
        local mapID = event == "ACHIEVEMENT_EARNED" and mapByAchievement[Public(achievementID)] or CurrentZone()
        if mapID then cache[mapID] = nil end
    end
end

local function Collect()
    local here = CurrentZone()
    local progress = { total = 0, complete = 0, remaining = 0, groups = {} }
    for mapID, zone in pairs(zones) do
        local record = ReadZone(mapID, zone)
        if record then
            progress.total = progress.total + 1
            local left = #record.missing
            progress.remaining = progress.remaining + left
            if left == 0 then
                progress.complete = progress.complete + 1
            elseif mapID == here then
                progress.current = record
            else
                local group = progress.groups[zone.continent] or { left = 0 }
                group.left = group.left + left
                group[#group + 1] = record
                progress.groups[zone.continent] = group
            end
        else
            progress.partial = true
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    for _, group in pairs(progress.groups) do
        table.sort(group, function(a, b) return a.name < b.name end)
    end
    return progress
end

local function AreaRow(record, area, indent)
    local coordinates = string.format("%.2f, %.2f", area.x, area.y)
    local detail = area.id == 228 and ("Underground • " .. coordinates) or coordinates
    return {
        key = "explore-area-" .. area.id, label = area.name,
        detail = detail, state = "info", indentLevel = indent, hideIcon = true,
        tooltip = area.id == 228 and "Enter the Undercity beneath the Ruins of Lordaeron."
            or ("Discover " .. area.name .. " in " .. record.name .. "."),
        clickHint = function()
            return ns.Get("questPlaceMapPinsDirectly") and "Click to pin this area and open the map."
                or "Click to send a map pin to chat."
        end,
        onClick = function()
            ns.ActivateMapPin(record.map, area.x, area.y, area.name .. " — " .. record.name,
                ns.Get("questPlaceMapPinsDirectly"))
        end,
    }
end

local function AreasLeft(count)
    return count == 1 and "1 area left" or (count .. " areas left")
end

-- Keep only open branches in the rendered list. Expanding one reuses the
-- current progress snapshot without querying achievements or other providers.
local function AppendRows(rows, progress, expanded, toggle)
    local function Summary(key, label, detail, icon, depth, tooltip)
        local open = expanded[key]
        if open == nil then open = key == "azeroth" end
        rows[#rows + 1] = {
            key = "explore-" .. key, label = (open and "− " or "+ ") .. label,
            detail = detail, tooltip = tooltip, icon = icon, state = "info",
            indentLevel = depth, disclosure = true, expanded = open,
            clickHint = open and "Click to collapse." or "Click to expand.",
            onClick = function() toggle(key, not open) end,
        }
        return open
    end
    local function Zone(record, depth)
        local left = #record.missing
        local detail = string.format("%d/%d discovered • %s", record.total - left, record.total, AreasLeft(left))
        if Summary("zone-" .. record.map, "Explore " .. record.name, detail,
            zones[record.map].icon, depth, "Discover the remaining areas in " .. record.name .. ".") then
            for _, area in ipairs(record.missing) do
                rows[#rows + 1] = AreaRow(record, area, depth + 1)
            end
        end
    end
    local detail = progress.partial and "Explore both continents on this character."
        or string.format("%d/%d zones complete • %s", progress.complete, progress.total, AreasLeft(progress.remaining))
    if not Summary("azeroth", "Explore Azeroth", detail, EXPLORER_ICON, 0,
        "Explore every required area in Kalimdor and the Eastern Kingdoms on this character to earn 1 Legacy point.") then
        return
    end
    if progress.current then Zone(progress.current, 1) end
    for _, id in ipairs({ 1414, 1415 }) do
        local group = progress.groups[id]
        if group then
            local region = regions[id]
            local count = #group
            local other = progress.current and zones[progress.current.map].continent == id
            local text = count .. (other and " other" or "") .. (count == 1 and " zone" or " zones")
            if Summary("continent-" .. id, MapName(id, region.name), text .. " • " .. AreasLeft(group.left),
                region.icon, 1, "Zones with undiscovered areas on this character.") then
                for _, record in ipairs(group) do Zone(record, 2) end
            end
        end
    end
end

function ns.AttachExploration(section, after)
    if not ns.Get("showLegacyExploration") or not GetAchievementNumCriteria or not GetAchievementCriteriaInfo then return end
    if Earned(62382, true) or Earned(64015, true) or Earned(62053, false) then return end
    local progress = Collect()
    if progress.remaining == 0 then return end

    local db = ns.DB()
    local key = ns.CharacterKey()
    local preferences = db.legacyExplorationExpandedByCharacter
    if type(preferences) ~= "table" then
        preferences = {}
        db.legacyExplorationExpandedByCharacter = preferences
    end
    if type(preferences[key]) ~= "table" then preferences[key] = {} end
    local expanded = preferences[key]
    local base = section.rows
    local function Display(branch, open)
        if branch then expanded[branch] = open end
        local rows = {}
        for i = 1, after do rows[i] = base[i] end
        AppendRows(rows, progress, expanded, Display)
        for i = after + 1, #base do rows[#rows + 1] = base[i] end
        section.rows = rows
        if branch then ns.RequestPresentationRefresh("exploration expansion") end
    end
    Display()
end
