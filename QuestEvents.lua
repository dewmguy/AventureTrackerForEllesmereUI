-------------------------------------------------------------------------------
-- Adventure Tracker: live holiday and recurring-event quest availability.
-------------------------------------------------------------------------------
local _, ns = ...

-- QuestieDB exposes holiday membership through zoneOrSort. These values come
-- from its public sortKeys enum; they are categories, not copied quest data.
local EVENT_SORTS = {
    [-404] = "winter_veil",
    [-402] = "harvest_festival",
    [-378] = "childrens_week",
    [-376] = "love_is_in_the_air",
    [-375] = "pilgrims_bounty",
    [-374] = "noblegarden",
    [-370] = "brewfest",
    [-369] = "midsummer",
    [-368] = "invasion",
    [-366] = "lunar_festival",
    [-365] = "ahn_qiraj_war",
    [-364] = "darkmoon_faire",
    [-41] = "day_of_the_dead",
    [-22] = "seasonal",
    [-21] = "hallows_end",
}

-- Darkmoon Faire Island is itself unavailable outside the Faire. Most holiday
-- quests use the negative sorts above even when their giver stands in a normal
-- city or zone.
local EVENT_ZONES = {
    [5861] = "darkmoon_faire",
}

-- Forever QuestieDB groups both orphan chains under Special (-284).
-- Neither that sort nor the matron alone identifies a holiday quest.
local CHILDRENS_WEEK_QUESTS = {
    -- Stormwind
    [1468] = true, [1479] = true, [1558] = true, [1687] = true,
    [558] = true, [4822] = true, [171] = true,
    -- Orgrimmar
    [172] = true, [910] = true, [911] = true, [1800] = true,
    [915] = true, [925] = true, [5502] = true,
}

local EVENT_ORDER = {
    "winter_veil", "harvest_festival", "childrens_week",
    "love_is_in_the_air", "pilgrims_bounty", "noblegarden", "brewfest",
    "midsummer", "lunar_festival", "darkmoon_faire", "day_of_the_dead",
    "hallows_end", "invasion", "ahn_qiraj_war",
}

local EVENT_LABELS = {
    winter_veil = "Winter Veil",
    harvest_festival = "Harvest Festival",
    childrens_week = "Children's Week",
    love_is_in_the_air = "Love Is in the Air",
    pilgrims_bounty = "Pilgrim's Bounty",
    noblegarden = "Noblegarden",
    brewfest = "Brewfest",
    midsummer = "Midsummer Fire Festival",
    lunar_festival = "Lunar Festival",
    darkmoon_faire = "Darkmoon Faire",
    day_of_the_dead = "Day of the Dead",
    hallows_end = "Hallow's End",
    invasion = "Invasion",
    ahn_qiraj_war = "Ahn'Qiraj War Effort",
}

local EVENT_ALIASES = {
    winter_veil = { "winter veil" },
    harvest_festival = { "harvest festival" },
    childrens_week = { "children's week", "childrens week" },
    love_is_in_the_air = { "love is in the air" },
    pilgrims_bounty = { "pilgrim's bounty", "pilgrims bounty" },
    noblegarden = { "noblegarden" },
    brewfest = { "brewfest" },
    midsummer = { "midsummer", "fire festival" },
    lunar_festival = { "lunar festival" },
    darkmoon_faire = { "darkmoon faire", "darkmoon fair" },
    day_of_the_dead = { "day of the dead" },
    hallows_end = { "hallow's end", "hallows end" },
    invasion = { "scourge invasion", "elemental invasion" },
    ahn_qiraj_war = { "ahn'qiraj", "call of the scarab" },
}

local activeEvents = {}
local calendarScanned = false
local calendarRequested = false
local calendarRequestPending = false
local calendarNotificationPending = false
local availabilityRevision = 0
local lastSignature
local boundaryTimer

local function InCombat()
    return type(InCombatLockdown) == "function" and InCombatLockdown()
end

local function QuestValue(questDB, field, questID)
    local getter = questDB and questDB[field]
    if type(getter) ~= "function" then return nil end
    local ok, value = pcall(getter, questID)
    return ok and value or nil
end

local function CurrentCalendarTime()
    local api = C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime
    if type(api) ~= "function" then return nil end
    local ok, value = pcall(api)
    return ok and type(value) == "table" and value or nil
end

local function CompareCalendarTimes(left, right)
    for _, field in ipairs({ "year", "month", "monthDay", "hour", "minute" }) do
        local a, b = tonumber(left and left[field]) or 0, tonumber(right and right[field]) or 0
        if a < b then return -1 end
        if a > b then return 1 end
    end
    return 0
end

local function EventIsActive(info, now)
    if type(info) ~= "table" then return false end
    if type(info.startTime) == "table" and CompareCalendarTimes(now, info.startTime) < 0 then return false end
    if type(info.endTime) == "table" and CompareCalendarTimes(now, info.endTime) >= 0 then return false end
    return true
end

local function SecondsUntilToday(boundary, now)
    if type(boundary) ~= "table" or type(now) ~= "table" then return nil end
    if tonumber(boundary.year) ~= tonumber(now.year)
        or tonumber(boundary.month) ~= tonumber(now.month)
        or tonumber(boundary.monthDay) ~= tonumber(now.monthDay) then
        return nil
    end
    local boundaryMinute = (tonumber(boundary.hour) or 0) * 60 + (tonumber(boundary.minute) or 0)
    local currentMinute = (tonumber(now.hour) or 0) * 60 + (tonumber(now.minute) or 0)
    local difference = boundaryMinute - currentMinute
    return difference > 0 and difference * 60 or nil
end

local function NormalizeTitle(value)
    if type(value) ~= "string" then return nil end
    return value:lower():gsub("’", "'"):gsub("[_%-]", " "):gsub("\\", " ")
end

local function CategoryFromTitle(title)
    title = NormalizeTitle(title)
    if not title then return nil end
    for index = 1, #EVENT_ORDER do
        local category = EVENT_ORDER[index]
        local aliases = EVENT_ALIASES[category]
        for aliasIndex = 1, #(aliases or {}) do
            if title:find(aliases[aliasIndex], 1, true) then return category end
        end
    end
    return nil
end

local function ScheduleBoundaryRefresh(now, earliest)
    if boundaryTimer and boundaryTimer.Cancel then boundaryTimer:Cancel() end
    boundaryTimer = nil
    if not (C_Timer and C_Timer.NewTimer and now) then return end
    local currentMinute = (tonumber(now.hour) or 0) * 60 + (tonumber(now.minute) or 0)
    local untilTomorrow = math.max(60, (24 * 60 - currentMinute) * 60 + 2)
    local delay = math.min(earliest or untilTomorrow, untilTomorrow) + 2
    boundaryTimer = C_Timer.NewTimer(delay, function()
        boundaryTimer = nil
        if ns.RefreshQuestEventAvailability then ns.RefreshQuestEventAvailability(true) end
    end)
end

local function NotifyChanged()
    if ns.InvalidateInstanceQuestRows then ns.InvalidateInstanceQuestRows() end
    if ns.RequestRefresh then
        ns.RequestRefresh({ "zone-quests", "instances", "professions" }, "holiday availability changed")
    end
end

function ns.RefreshQuestEventAvailability(notify)
    local now = CurrentCalendarTime()
    local nextActive, earliest = {}, nil
    local getCount = C_Calendar and C_Calendar.GetNumDayEvents
    local getEvent = C_Calendar and C_Calendar.GetDayEvent
    local supported = now and type(getCount) == "function" and type(getEvent) == "function"
    if supported then
        local ok, count = pcall(getCount, 0, tonumber(now.monthDay) or 1)
        if ok then
            calendarScanned = true
            for index = 1, math.max(0, tonumber(count) or 0) do
                local eventOK, info = pcall(getEvent, 0, tonumber(now.monthDay) or 1, index)
                if eventOK and type(info) == "table" then
                    local startDelay = SecondsUntilToday(info.startTime, now)
                    local endDelay = SecondsUntilToday(info.endTime, now)
                    if startDelay and (not earliest or startDelay < earliest) then earliest = startDelay end
                    if endDelay and (not earliest or endDelay < earliest) then earliest = endDelay end
                    if EventIsActive(info, now) then
                        local category = CategoryFromTitle(info.title or info.name)
                            or CategoryFromTitle(info.texture or info.textureName or info.iconTexture)
                        if category then nextActive[category] = true end
                    end
                end
            end
        end
    else
        calendarScanned = true
    end

    local parts = {
        tostring(now and now.year or 0), tostring(now and now.month or 0),
        tostring(now and now.monthDay or 0),
    }
    for index = 1, #EVENT_ORDER do
        local category = EVENT_ORDER[index]
        if nextActive[category] then parts[#parts + 1] = category end
    end
    local signature = table.concat(parts, ":")
    local changed = signature ~= lastSignature
    activeEvents, lastSignature = nextActive, signature
    if changed then availabilityRevision = availabilityRevision + 1 end
    ScheduleBoundaryRefresh(now, earliest)
    if changed and notify then
        if InCombat() then
            calendarNotificationPending = true
        else
            NotifyChanged()
        end
    end
    return changed
end

local function EnsureCalendarRequested()
    if calendarRequested then return end
    -- Opening the calendar can touch protected Blizzard UI on Forever. Defer
    -- the one-time request instead of allowing a reload inside combat to taint
    -- unrelated action-bar updates.
    if InCombat() then
        calendarRequestPending = true
        return
    end
    calendarRequestPending = false
    calendarRequested = true
    if C_Calendar and type(C_Calendar.OpenCalendar) == "function" then
        pcall(C_Calendar.OpenCalendar)
    end
    ns.RefreshQuestEventAvailability(false)
    if C_Timer and C_Timer.After then
        C_Timer.After(1, function() ns.RefreshQuestEventAvailability(true) end)
        C_Timer.After(5, function() ns.RefreshQuestEventAvailability(true) end)
    end
end

function ns.GetQuestEventRevision()
    return availabilityRevision
end

local function QuestEventCategory(questDB, questID)
    if CHILDRENS_WEEK_QUESTS[tonumber(questID)] then return "childrens_week" end
    local sort = tonumber(QuestValue(questDB, "zoneOrSort", questID))
    local category = EVENT_SORTS[sort] or EVENT_ZONES[sort]
    if category == "seasonal" then
        category = CategoryFromTitle(QuestValue(questDB, "name", questID)) or "seasonal_unknown"
    end
    return category
end

-- Public classification helpers let Quest Progress group active event quests
-- without maintaining a second holiday database or rescanning the calendar.
function ns.GetQuestEventCategory(questDB, questID)
    local category = QuestEventCategory(questDB, questID)
    return category, category and EVENT_LABELS[category]
end

function ns.GetActiveQuestEventCategory(questDB, questID)
    EnsureCalendarRequested()
    local category = QuestEventCategory(questDB, questID)
    if category and calendarScanned and activeEvents[category] == true then
        return category, EVENT_LABELS[category] or "Current event"
    end
end

function ns.IsQuestEventAvailable(questDB, questID)
    EnsureCalendarRequested()
    local category = QuestEventCategory(questDB, questID)
    if not category then return true end

    -- Questie's generic Seasonal bucket does not identify which event owns an
    -- entry. Only admit it when the quest name itself identifies an active
    -- event; otherwise hiding it is safer than advertising an unavailable NPC.
    return calendarScanned and activeEvents[category] == true
end

local events = CreateFrame("Frame")
for _, event in ipairs({
    "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED",
    "CALENDAR_UPDATE_EVENT_LIST",
}) do
    pcall(events.RegisterEvent, events, event)
end
events:SetScript("OnEvent", function(_, event)
    if event == "CALENDAR_UPDATE_EVENT_LIST" then
        ns.RefreshQuestEventAvailability(true)
    elseif event == "PLAYER_REGEN_ENABLED" then
        if calendarRequestPending then EnsureCalendarRequested() end
        if calendarNotificationPending then
            calendarNotificationPending = false
            NotifyChanged()
        end
    else
        EnsureCalendarRequested()
    end
end)
