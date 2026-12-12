-------------------------------------------------------------------------------
-- Adventure Tracker: WoW Forever library books.
-------------------------------------------------------------------------------
local _, ns = ...

local BOOK_ICON = "Interface\\Icons\\INV_Misc_Book_09"
local DATA = ns.LibraryBookData or {}
local nearbyBooks = {}
local nearbyBookCount = 0
local nearbyWatch
local lastInventorySignature
local availableBookCache

local function IsSecret(value)
    return _G.issecretvalue and _G.issecretvalue(value)
end

local function SafeCount(value)
    if IsSecret(value) then return 0 end
    return math.max(0, tonumber(value) or 0)
end

local function CopyTable(source)
    local result = {}
    if type(source) == "table" then
        for key, value in pairs(source) do result[key] = value end
    end
    return result
end

local function MapName(mapID)
    local zone = type(DATA.zones) == "table" and DATA.zones[tonumber(mapID)]
    if zone and zone.name then return zone.name end
    if C_Map and C_Map.GetMapInfo then
        local ok, info = pcall(C_Map.GetMapInfo, tonumber(mapID))
        if ok and info and info.name then return info.name end
    end
    return "Unknown zone"
end

local function CurrentMapID()
    if not (C_Map and C_Map.GetBestMapForUnit) then return nil end
    local ok, mapID = pcall(C_Map.GetBestMapForUnit, "player")
    if not ok or IsSecret(mapID) then return nil end
    return tonumber(mapID)
end

local function CurrentBookMapID(missingByMap)
    local mapID = CurrentMapID()
    local visited = {}
    while mapID and not visited[mapID] do
        if missingByMap[mapID] then return mapID end
        visited[mapID] = true
        if not (C_Map and C_Map.GetMapInfo) then break end
        local ok, info = pcall(C_Map.GetMapInfo, mapID)
        local parentMapID = ok and info and tonumber(info.parentMapID) or nil
        if not parentMapID or parentMapID == mapID then break end
        mapID = parentMapID
    end
    return CurrentMapID()
end

local function QuestComplete(questID)
    questID = tonumber(questID)
    if not questID then return false end
    local api = C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted
        or _G.IsQuestFlaggedCompleted
    if type(api) ~= "function" then return false end
    local ok, complete = pcall(api, questID)
    return ok and not IsSecret(complete) and complete == true
end

local function QuestInLog(questID)
    questID = tonumber(questID)
    if not questID then return false end
    if C_QuestLog and type(C_QuestLog.IsOnQuest) == "function" then
        local ok, active = pcall(C_QuestLog.IsOnQuest, questID)
        if ok and not IsSecret(active) and active == true then return true end
    end
    if type(GetQuestLogIndexByID) == "function" then
        local ok, index = pcall(GetQuestLogIndexByID, questID)
        if ok and not IsSecret(index) and tonumber(index) and tonumber(index) > 0 then return true end
    end
    return false
end

local function ItemCounts(itemID)
    itemID = tonumber(itemID)
    if not itemID or type(_G.GetItemCount) ~= "function" then return 0, 0 end
    local bagOK, bagCount = pcall(_G.GetItemCount, itemID, false)
    local totalOK, totalCount = pcall(_G.GetItemCount, itemID, true)
    bagCount = bagOK and SafeCount(bagCount) or 0
    totalCount = totalOK and SafeCount(totalCount) or bagCount
    return bagCount, math.max(0, totalCount - bagCount)
end

local function ItemIcon(itemID)
    if C_Item and type(C_Item.GetItemIconByID) == "function" then
        local ok, icon = pcall(C_Item.GetItemIconByID, tonumber(itemID))
        if ok and icon then return icon end
    end
    if type(GetItemIcon) == "function" then
        local ok, icon = pcall(GetItemIcon, tonumber(itemID))
        if ok and icon then return icon end
    end
    return BOOK_ICON
end

local function AvailableBooks()
    if availableBookCache then return availableBookCache end
    local books = {}
    for _, book in ipairs(type(DATA.books) == "table" and DATA.books or {}) do
        if not book.notInForever and type(book.spots) == "table" and #book.spots > 0 then
            books[#books + 1] = book
        end
    end
    availableBookCache = books
    return availableBookCache
end

local function InventorySignature()
    local parts = {}
    for _, book in ipairs(AvailableBooks()) do
        local totalOK, total = pcall(_G.GetItemCount, tonumber(book.item), true)
        total = totalOK and SafeCount(total) or 0
        if total > 0 then
            local bagOK, bags = pcall(_G.GetItemCount, tonumber(book.item), false)
            bags = bagOK and SafeCount(bags) or 0
            parts[#parts + 1] = table.concat({
                tostring(book.item), bags, math.max(0, total - bags),
            }, ":")
        end
    end
    table.sort(parts)
    return table.concat(parts, "|")
end

local function ExpansionKey(key)
    return tostring(ns.CharacterKey()) .. ":" .. tostring(key)
end

local function Expanded(key, defaultValue)
    local source = ns.Get("libraryBookExpandedByCharacter")
    local value = type(source) == "table" and source[ExpansionKey(key)] or nil
    if value == nil then return defaultValue == true end
    return value == true
end

local function ToggleExpanded(key, defaultValue)
    local source = CopyTable(ns.Get("libraryBookExpandedByCharacter"))
    local savedKey = ExpansionKey(key)
    source[savedKey] = not Expanded(key, defaultValue)
    ns.Set("libraryBookExpandedByCharacter", source, true)
    if ns.RequestPresentationRefresh then
        ns.RequestPresentationRefresh("library book expansion")
    elseif ns.RequestRefresh then
        ns.RequestRefresh(false, "library book expansion")
    end
end

local function FactionEntry(entries)
    local faction = UnitFactionGroup and UnitFactionGroup("player") or nil
    for _, entry in ipairs(type(entries) == "table" and entries or {}) do
        if entry.side == faction then return entry end
    end
    return type(entries) == "table" and entries[1] or nil
end

local function TurnInFor(book)
    return FactionEntry(book.trainer and DATA.trainers or DATA.librarians)
end

local function LocationText(spot)
    local place = spot.place or spot.container
    local coordinates = string.format("%.1f, %.1f", tonumber(spot.x) or 0, tonumber(spot.y) or 0)
    return place and string.format("%s • %s", place, coordinates) or coordinates
end

local function PinHint(kind)
    if ns.Get("questPlaceMapPinsDirectly") then
        return kind == "turnin"
            and "Click to place and track the turn-in location."
            or "Click to place and track this library book."
    end
    return kind == "turnin"
        and "Click to send the turn-in location to chat."
        or "Click to send this library book location to chat."
end

local function ShowBookTooltip(owner, book, lines, clickKind)
    if not GameTooltip then return false end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    local shown
    if GameTooltip.SetItemByID then
        local ok = pcall(GameTooltip.SetItemByID, GameTooltip, tonumber(book.item))
        shown = ok
    end
    if not shown and GameTooltip.SetHyperlink then
        local ok = pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. tostring(book.item))
        shown = ok
    end
    if not shown then GameTooltip:SetText(book.name or "Library book") end
    for _, line in ipairs(lines or {}) do
        if line and line ~= "" then GameTooltip:AddLine(line, 1, 1, 1, true) end
    end
    if clickKind then GameTooltip:AddLine(PinHint(clickKind), 0.55, 0.82, 1, true) end
    GameTooltip:Show()
    return true
end

local function ActivateBookPin(book, spot)
    local zoneName = MapName(spot.map)
    return ns.ActivateMapPin(spot.map, spot.x, spot.y,
        string.format("%s — %s", tostring(book.name), zoneName),
        ns.Get("questPlaceMapPinsDirectly"))
end

local function ActivateTurnInPin(book)
    local turnIn = TurnInFor(book)
    if not turnIn then return false end
    return ns.ActivateMapPin(turnIn.map, turnIn.x, turnIn.y,
        string.format("%s — %s", tostring(turnIn.name), MapName(turnIn.map)),
        ns.Get("questPlaceMapPinsDirectly"))
end

local function NearbyStateChanged(nextState, nextCount)
    if nextCount ~= nearbyBookCount then return true end
    for itemID in pairs(nextState) do
        if not nearbyBooks[itemID] then return true end
    end
    for itemID in pairs(nearbyBooks) do
        if not nextState[itemID] then return true end
    end
    return false
end

local function RefreshNearbyBooks()
    local nextState, nextCount = {}, 0
    local watch = nearbyWatch
    if ns.Get("libraryBookNearbyAlerts") and watch and watch.mapID
        and next(watch.books or {}) and C_Map and C_Map.GetPlayerMapPosition then
        local position
        local ok, value = pcall(C_Map.GetPlayerMapPosition, watch.mapID, "player")
        if ok then position = value end
        local x, y
        if position and type(position.GetXY) == "function" then
            local xyOK, px, py = pcall(position.GetXY, position)
            if xyOK and not IsSecret(px) and not IsSecret(py) then
                x, y = tonumber(px), tonumber(py)
            end
        elseif position then
            x, y = tonumber(position.x), tonumber(position.y)
        end
        if x and y then
            local radius = math.max(1, math.min(15,
                tonumber(ns.Get("libraryBookNearbyRadiusPercent")) or 5)) / 100
            local radiusSquared = radius * radius
            for itemID, points in pairs(watch.books) do
                for index = 1, #points do
                    local point = points[index]
                    local dx, dy = x - point.x, y - point.y
                    if dx * dx + dy * dy <= radiusSquared then
                        nextState[itemID] = true
                        nextCount = nextCount + 1
                        break
                    end
                end
            end
        end
    end

    local changed = NearbyStateChanged(nextState, nextCount)
    nearbyBooks, nearbyBookCount = nextState, nextCount
    if changed and ns.RefreshVisibleTrackerAttention then
        ns.RefreshVisibleTrackerAttention()
    end
end

local function NearbyAttention(itemID)
    return nearbyBooks[tonumber(itemID)] and "warning" or nil
end

local function BookTooltip(book, spot, clickKind)
    return function(owner)
        local lines = {}
        if spot then
            lines[#lines + 1] = string.format("%s in %s.",
                LocationText(spot), MapName(spot.map))
        end
        return ShowBookTooltip(owner, book, lines, clickKind)
    end
end

local function AppendBookLocationRows(rows, book, parentVisible, indentLevel)
    local spots = book.spots or {}
    local itemID = tonumber(book.item)
    local icon = ItemIcon(itemID)
    if #spots == 1 then
        local spot = spots[1]
        rows[#rows + 1] = {
            key = "library-book-" .. tostring(itemID),
            label = book.name,
            detail = LocationText(spot),
            state = "info",
            icon = icon,
            indentLevel = indentLevel,
            visible = parentVisible,
            attention = function() return NearbyAttention(itemID) end,
            tooltipFunc = BookTooltip(book, spot, "source"),
            onClick = function() ActivateBookPin(book, spot) end,
            clickHint = function() return PinHint("source") end,
        }
        return
    end

    local expansionID = "book:" .. tostring(itemID)
    local function BookExpanded() return Expanded(expansionID, false) end
    rows[#rows + 1] = {
        key = "library-book-" .. tostring(itemID),
        label = function()
            return string.format("%s %s", BookExpanded() and "−" or "+", tostring(book.name))
        end,
        detail = string.format("%d known locations", #spots),
        state = "info",
        icon = icon,
        indentLevel = indentLevel,
        visible = parentVisible,
        attention = function() return NearbyAttention(itemID) end,
        tooltipFunc = function(owner)
            return ShowBookTooltip(owner, book,
                {
                    string.format("%d known locations.", #spots),
                    BookExpanded() and "Click to hide the known locations."
                        or "Click to show the known locations.",
                }, nil)
        end,
        onClick = function() ToggleExpanded(expansionID, false) end,
        clickHint = function()
            return BookExpanded() and "Click to hide the known locations."
                or "Click to show the known locations."
        end,
        disclosure = true,
        expanded = BookExpanded,
    }
    for index, spot in ipairs(spots) do
        local location = spot
        rows[#rows + 1] = {
            key = string.format("library-book-%s-location-%d", tostring(itemID), index),
            label = location.place or location.container or ("Location " .. tostring(index)),
            detail = string.format("%s • %.1f, %.1f", MapName(location.map),
                tonumber(location.x) or 0, tonumber(location.y) or 0),
            state = "info",
            icon = icon,
            indentLevel = indentLevel + 1,
            visible = function() return parentVisible() and BookExpanded() end,
            attention = function() return NearbyAttention(itemID) end,
            tooltipFunc = BookTooltip(book, location, "source"),
            onClick = function() ActivateBookPin(book, location) end,
            clickHint = function() return PinHint("source") end,
        }
    end
end

local function AppendZoneRows(rows, mapID, books, parentVisible, indentLevel, current)
    local zoneName = MapName(mapID)
    local expansionID = "zone:" .. tostring(mapID)
    local function ZoneExpanded() return Expanded(expansionID, current == true) end
    local count = #books
    rows[#rows + 1] = {
        key = "library-books-zone-" .. tostring(mapID),
        label = function()
            return string.format("%s %d library book%s in %s",
                ZoneExpanded() and "−" or "+", count, count == 1 and "" or "s", zoneName)
        end,
        detail = count == 1 and "One book is still missing."
            or string.format("%d books are still missing.", count),
        state = "info",
        icon = BOOK_ICON,
        indentLevel = indentLevel,
        visible = parentVisible,
        attention = function()
            return current and nearbyBookCount > 0 and "warning" or nil
        end,
        tooltip = function()
            return ZoneExpanded()
                and string.format("Collapse the missing library books in %s.", zoneName)
                or string.format("Expand the missing library books in %s.", zoneName)
        end,
        onClick = function() ToggleExpanded(expansionID, current == true) end,
        clickHint = function()
            return ZoneExpanded() and "Click to collapse this zone."
                or "Click to expand this zone."
        end,
        disclosure = true,
        expanded = ZoneExpanded,
    }
    table.sort(books, function(a, b) return tostring(a.name) < tostring(b.name) end)
    for _, book in ipairs(books) do
        local currentBook = book
        AppendBookLocationRows(rows, currentBook,
            function() return parentVisible() and ZoneExpanded() end, indentLevel + 1)
    end
end

local function Build()
    if not ns.Get("showLibraryBooks") then
        nearbyWatch = nil
        RefreshNearbyBooks()
        return {}
    end

    local allBooks = AvailableBooks()
    local delivered, collected, missing = 0, {}, {}
    local bagCount, bankCount = 0, 0
    local missingByMap = {}

    for _, book in ipairs(allBooks) do
        if QuestComplete(book.quest) then
            delivered = delivered + 1
        else
            local bags, bank = ItemCounts(book.item)
            local active = QuestInLog(book.quest)
            if bags > 0 or bank > 0 or active then
                collected[#collected + 1] = {
                    book = book, bags = bags, bank = bank, active = active,
                }
                bagCount = bagCount + bags
                bankCount = bankCount + bank
            else
                missing[#missing + 1] = book
                for _, spot in ipairs(book.spots or {}) do
                    local mapID = tonumber(spot.map)
                    if mapID then
                        missingByMap[mapID] = missingByMap[mapID] or {}
                        local already
                        for _, existing in ipairs(missingByMap[mapID]) do
                            if existing == book then already = true break end
                        end
                        if not already then missingByMap[mapID][#missingByMap[mapID] + 1] = book end
                    end
                end
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end

    local currentMapID = CurrentBookMapID(missingByMap)
    lastInventorySignature = InventorySignature()
    local rows = {}
    local collectedCount = #collected
    local remainingCount = #missing
    local progressParts = {}
    if collectedCount > 0 then progressParts[#progressParts + 1] = string.format("%d collected", collectedCount) end
    progressParts[#progressParts + 1] = string.format("%d still to find", remainingCount)
    rows[#rows + 1] = {
        key = "library-books-progress",
        label = string.format("Library collection: %d of %d donated", delivered, #allBooks),
        detail = table.concat(progressParts, " • "),
        tooltip = "Missing library books are grouped by zone. Click an individual location to place a map pin.",
        state = "info",
        icon = BOOK_ICON,
    }

    if collectedCount > 0 then
        local expansionID = "collected"
        local function CollectedExpanded() return Expanded(expansionID, false) end
        local detailParts = {}
        if bagCount > 0 then detailParts[#detailParts + 1] = string.format("%d in your bags", bagCount) end
        if bankCount > 0 then detailParts[#detailParts + 1] = string.format("%d in your bank", bankCount) end
        rows[#rows + 1] = {
            key = "library-books-collected",
            label = function()
                return string.format("%s %d collected library book%s",
                    CollectedExpanded() and "−" or "+", collectedCount,
                    collectedCount == 1 and "" or "s")
            end,
            detail = table.concat(detailParts, " • "),
            state = "ready",
            icon = BOOK_ICON,
            onClick = function() ToggleExpanded(expansionID, false) end,
            clickHint = function()
                return CollectedExpanded() and "Click to hide collected books."
                    or "Click to show collected books and their turn-in locations."
            end,
            disclosure = true,
            expanded = CollectedExpanded,
        }
        table.sort(collected, function(a, b)
            return tostring(a.book.name) < tostring(b.book.name)
        end)
        for _, record in ipairs(collected) do
            local book = record.book
            local turnIn = TurnInFor(book)
            local detail
            if record.active then
                detail = turnIn and ("Ready for " .. tostring(turnIn.name)) or "Ready to turn in"
            elseif record.bags > 0 then
                detail = turnIn and ("In your bags • take it to " .. tostring(turnIn.name))
                    or "In your bags"
            else
                detail = "In your bank"
            end
            rows[#rows + 1] = {
                key = "library-book-collected-" .. tostring(book.item),
                label = book.name,
                detail = detail,
                state = "ready",
                icon = ItemIcon(book.item),
                indentLevel = 1,
                visible = CollectedExpanded,
                tooltipFunc = function(owner)
                    local lines = {}
                    if turnIn then
                        lines[#lines + 1] = string.format("Turn in to %s in %s (%.1f, %.1f).",
                            tostring(turnIn.name), MapName(turnIn.map),
                            tonumber(turnIn.x) or 0, tonumber(turnIn.y) or 0)
                    end
                    return ShowBookTooltip(owner, book, lines, turnIn and "turnin" or nil)
                end,
                onClick = turnIn and function() ActivateTurnInPin(book) end or nil,
                clickHint = turnIn and function() return PinHint("turnin") end or nil,
            }
        end
    end

    local currentBooks = currentMapID and missingByMap[currentMapID] or nil
    if currentBooks and #currentBooks > 0 then
        AppendZoneRows(rows, currentMapID, currentBooks, function() return true end, 0, true)
    end

    local otherMaps, otherCount = {}, 0
    for mapID, books in pairs(missingByMap) do
        if mapID ~= currentMapID then
            otherMaps[#otherMaps + 1] = { mapID = mapID, books = books }
            otherCount = otherCount + #books
        end
    end
    table.sort(otherMaps, function(a, b)
        local zoneA, zoneB = MapName(a.mapID), MapName(b.mapID)
        if zoneA ~= zoneB then return zoneA < zoneB end
        return a.mapID < b.mapID
    end)

    if otherCount > 0 then
        local expansionID = "other-zones"
        local function OtherExpanded() return Expanded(expansionID, false) end
        rows[#rows + 1] = {
            key = "library-books-other-zones",
            label = function()
                return string.format("%s Library books in other zones",
                    OtherExpanded() and "−" or "+")
            end,
            detail = string.format("%d book%s in %d zone%s",
                otherCount, otherCount == 1 and "" or "s",
                #otherMaps, #otherMaps == 1 and "" or "s"),
            state = "info",
            icon = BOOK_ICON,
            onClick = function() ToggleExpanded(expansionID, false) end,
            clickHint = function()
                return OtherExpanded() and "Click to hide other zones."
                    or "Click to show every zone with a missing library book."
            end,
            disclosure = true,
            expanded = OtherExpanded,
        }
        for _, zone in ipairs(otherMaps) do
            local currentZone = zone
            AppendZoneRows(rows, currentZone.mapID, currentZone.books,
                OtherExpanded, 1, false)
        end
    end

    local watch = { mapID = currentMapID, books = {} }
    if currentMapID and currentBooks and ns.Get("libraryBookNearbyAlerts") then
        for _, book in ipairs(currentBooks) do
            local points = {}
            for _, spot in ipairs(book.spots or {}) do
                if tonumber(spot.map) == currentMapID and tonumber(spot.x) and tonumber(spot.y) then
                    points[#points + 1] = {
                        x = tonumber(spot.x) / 100,
                        y = tonumber(spot.y) / 100,
                    }
                end
            end
            if #points > 0 then watch.books[tonumber(book.item)] = points end
        end
    end
    nearbyWatch = watch
    RefreshNearbyBooks()

    return {
        id = "library-books",
        title = "Library Books",
        rows = rows,
    }
end

ns.RegisterProvider("library-books", 23, Build)

local events = CreateFrame("Frame")
for _, event in ipairs({
    "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA",
    "QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN",
    "BAG_UPDATE_DELAYED",
}) do
    pcall(events.RegisterEvent, events, event)
end
events:SetScript("OnEvent", function(_, event)
    if event == "BAG_UPDATE_DELAYED" then
        local signature = InventorySignature()
        if lastInventorySignature == nil then
            lastInventorySignature = signature
            return
        end
        if signature == lastInventorySignature then return end
        lastInventorySignature = signature
    end
    if ns.RequestRefresh then ns.RequestRefresh("library-books", event) end
end)

if C_Timer and C_Timer.NewTicker then
    C_Timer.NewTicker(5, RefreshNearbyBooks)
end

