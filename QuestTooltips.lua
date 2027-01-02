-- Quest details are built on hover. Only static QuestieDB facts survive the
-- hover. Never select a quest in the player's log or scan the item catalogue.
local _, ns = ...
local facts, activeOwner, activeID = {}, nil, nil
local GOLD, WHITE, SOFT, BLUE = "ffffd100", "fff1f1f1", "ffb8c4ce", "ff83d5ff"
local GREEN, AMBER, RED = "ff71e689", "ffffc55e", "ffff7676"
local function Tint(text, color)
    return "|c" .. color .. text .. "|r"
end

local function Line(text, color)
    if text and text ~= "" then GameTooltip:AddLine(Tint(text, color or WHITE), 1, 1, 1, true) end
end

local function Heading(text)
    GameTooltip:AddLine(" ")
    Line(text, GOLD)
end

local function Public(value)
    if not (issecretvalue and issecretvalue(value)) then return value end
    return nil
end

local function Read(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, value = pcall(fn, ...)
    if ok then return Public(value) end
    return nil
end

-- Match the game's level colors. Keep unlevelled quests out of gray counts.
local difficulty = {
    { "Trivial", "ffaaaaaa" }, { "Easy", "ff55d959" }, { "Standard", "ffffdf40" },
    { "Hard", "ffff943f" }, { "Very hard", "ffff6060" }, { "Unrated", SOFT },
}
local function Difficulty(level, player, trivial)
    if not level or level <= 0 then return 6 end
    local delta = level - player
    if delta >= 5 then return 5 end
    if delta >= 3 then return 4 end
    if delta >= -2 then return 3 end
    return delta >= -trivial and 2 or 1
end

local function RewardText(xp, money)
    local parts = {}
    if xp and xp > 0 then parts[#parts+1] = ns.QuestTooltipNumber(xp) .. " XP" end
    if money and money > 0 then parts[#parts+1] = ns.QuestTooltipMoney(money) end
    return table.concat(parts, "  •  ")
end

function ns.ShowQuestSummaryTooltip(owner)
    local group = owner.data and owner.data.questSummary
    if not group then return false end
    if group.instancePlans or group.expansionID then
        GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
        GameTooltip:SetText(group.name, 1, 0.82, 0)
        if group.groups then
            local steps = {}
            for _, instance in ipairs(group.groups) do
                for _, quest in ipairs(instance.candidates) do steps[#steps+1] = quest end
            end
            Line(ns.DungeonStepCounts(steps))
            if group.raidEntries then
                Heading("Raid entry")
                for _, entry in ipairs(group.raidEntries) do
                    Line(entry.name .. " • " .. entry.label, entry.state == "warning" and AMBER or GREEN)
                end
            end
        else
            Line(group.levelHint, SOFT)
            Line(ns.DungeonStepCounts(group.candidates))
            local entry = group.raidEntry
            if entry then Line(entry.hint, entry.state == "warning" and AMBER or GREEN) end
            local ahead = 0
            for _, quest in ipairs(group.candidates) do
                if quest.plan.targetID ~= quest.id then ahead = ahead+1 end
            end
            if ahead > 0 then
                Line(string.format("%d current prerequisite%s", ahead, ahead == 1 and "" or "s"), BLUE)
            end
        end
        GameTooltip:Show()
        return true
    end
    local player, trivial = UnitLevel("player"), ns.QuestTrivialRange()
    local counts, total, xp, money = {}, 0, 0, 0
    -- Count only the candidates that survived the player's filters and limits.
    local function Add(candidates)
        for _, quest in ipairs(candidates) do
            local band = Difficulty(quest.questLevel, player, trivial)
            counts[band] = (counts[band] or 0) + 1
            total, xp, money = total + 1, xp + (quest.xp or 0), money + (quest.money or 0)
        end
    end
    if group.groups then
        for _, zone in ipairs(group.groups) do Add(zone.candidates) end
    else
        Add(group.candidates)
    end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(group.name, 1, 0.82, 0)
    Line(group.levelHint, SOFT)
    Line(string.format("%d quest%s available", total, total == 1 and "" or "s"))
    local distribution = {}
    for index, band in ipairs(difficulty) do
        if counts[index] then
            distribution[#distribution+1] = Tint(band[1] .. " " .. counts[index], band[2])
        end
    end
    Line(table.concat(distribution, "   "))
    local rewards = RewardText(xp, money)
    if rewards ~= "" then
        Heading("Combined rewards")
        Line(rewards)
    end
    GameTooltip:Show()
    return true
end

-- Verified Forever turn-ins. Both prose records require four types, while
-- the tuple lists omit Darkspear Islands and give zero quantities.
-- https://www.wowhead.com/forever/quest=8371 and /forever/quest=8367
local marks = { 20560, 20559, 20558, 274895 }

-- The tuple's third value is often zero and can also be an objective index.
-- Only accept explicit quantities next to a complete item name in the prose.
local function TextAmount(text, name)
    if not name or name == "" then return nil end
    local lower = name:lower()
    local offset, found = 1, nil
    while true do
        local first, last = text:find(lower, offset, true)
        if not first then return found end
        local suffix = text:sub(last + 1, last + 3)
        local amount = text:sub(1, first - 1):match("%f[%d](%d+)%s+$")
        if amount and (not suffix:match("^%a") or suffix:match("^s%f[%A]") or suffix:match("^es%f[%A]")) then
            amount = tonumber(amount)
            if found and found ~= amount then return nil end
            if amount > 0 then found = amount end
        end
        offset = last + 1
    end
end

local function QuestFacts(id)
    if facts[id] then return facts[id] end
    local data = ns.QuestData
    local quests, _, items = data.GetEntities()
    if not quests then return nil end
    local prose = {}
    for _, line in ipairs(data.Value(quests, "objectivesText", id) or {}) do
        if type(line) == "string" and line:find("%S") then prose[#prose+1] = line end
    end
    local text = table.concat(prose, " "):gsub("%s+", " ")
    local objectives = data.Value(quests, "objectives", id)
    local rows = ns.GetSmithingTooltipObjectives(id)
    if id == 8371 or id == 8367 then
        rows = {}
        for _, itemID in ipairs(marks) do
            local name = data.Value(items, "name", itemID)
            if not name then rows = nil break end
            rows[#rows+1] = { id = itemID, name = name, required = 3 }
        end
        if rows then text = "Collect three Marks of Honor from each battleground." end
    end
    if not rows then
        local seen, lower = {}, text:lower()
        rows = {}
        for _, objective in pairs(type(objectives) == "table" and objectives[3] or {}) do
            local itemID = type(objective) == "table" and tonumber(objective[1])
            local name = itemID and data.Value(items, "name", itemID)
            if name and not seen[itemID] then
                seen[itemID] = true
                rows[#rows+1] = { id = itemID, name = name, required = TextAmount(lower, name) }
            end
        end
    end
    facts[id] = {
        text = text, items = rows,
        reputation = data.Value(quests, "reputationReward", id) or {},
    }
    return facts[id]
end

local function Objectives(id, info)
    local items, byID = {}, {}
    local function Add(itemID, name, required)
        if not (name and required and required > 0) then return end
        local row = byID[itemID]
        if not row then
            row = { id = itemID, name = name, owned = ns.QuestBagItemCount(itemID) }
            byID[itemID], items[#items+1] = row, row
        end
        row.required = required
    end
    for _, item in ipairs(info.items) do Add(item.id, item.name, item.required) end
    -- Never align objectives by position. The log can omit or reorder them.
    local live = Read(C_QuestLog and C_QuestLog.GetQuestObjectives, id)
    local _, _, itemDB = ns.QuestData.GetEntities()
    local liveText = {}
    for _, objective in ipairs(live or {}) do
        local kind = Public(objective.type)
        local itemID = tonumber(Public(objective.itemID) or (kind == "item" and Public(objective.objectID)))
        if itemID and itemID > 0 and (kind == "item" or not kind) then
            local name = byID[itemID] and byID[itemID].name or ns.QuestData.Value(itemDB, "name", itemID)
            Add(itemID, name, tonumber(Public(objective.numRequired)))
        end
        if info.text == "" and Public(objective.text) then liveText[#liveText+1] = objective.text end
    end
    return items, info.text ~= "" and info.text or table.concat(liveText, "\n")
end

local function Checklist(items, limit)
    for index = 1, math.min(#items, limit) do
        local item = items[index]
        local have, need = item.owned, item.required
        if have then
            local count = string.format("%d/%d", have, need)
            local color = have >= need and GREEN or (have > 0 and AMBER or RED)
            local missing = have < need and string.format("  •  %d short", need - have) or ""
            Line(Tint(count, color) .. "  " .. item.name .. Tint(missing, SOFT))
        else
            Line(string.format("%dx %s", need, item.name))
        end
    end
    if #items > limit then Line(string.format("+%d more", #items - limit), SOFT) end
end

-- Item rewards are queried by quest ID only. Never read the selected quest
-- as a fallback or infer a guaranteed reward from an item's reverse link.
local function NativeItems(id, countAPI, infoAPI)
    local result = {}
    local count = tonumber(Read(countAPI, id)) or 0
    for index = 1, math.min(count, 12) do
        local ok, name, _, quantity, quality = pcall(infoAPI, index, id)
        if ok and Public(name) and name ~= "" then
            local color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[Public(quality)]
            local prefix = color and color.hex
            if prefix and prefix:find("^|c%x%x%x%x%x%x%x%x$") then name = prefix .. name .. "|r" end
            quantity = tonumber(Public(quantity)) or 1
            result[#result+1] = quantity > 1 and (quantity .. "x " .. name) or name
        end
    end
    return result
end

local function ItemRewards(id)
    if not Read(C_QuestLog and C_QuestLog.ShouldShowQuestRewards, id) then return end
    return NativeItems(id, GetNumQuestLogRewards, GetQuestLogRewardInfo),
        NativeItems(id, GetNumQuestLogChoices, GetQuestLogChoiceInfo)
end

local function RepName(id)
    local info = Read(C_Reputation and C_Reputation.GetFactionDataByID, id)
    return info and Public(info.name) or Read(GetFactionInfoByID, id)
end

local function Reputation(pairsByFaction)
    local rows = {}
    for _, pair in ipairs(pairsByFaction) do
        local amount = tonumber(pair[2])
        local name = amount and amount ~= 0 and RepName(pair[1])
        if name then rows[#rows+1] = { name = name, amount = amount } end
    end
    table.sort(rows, function(a,b)
        if a.amount == b.amount then return a.name < b.name end
        -- Keep reputation losses visible even in the compact view.
        if a.amount < 0 or b.amount < 0 then return a.amount < b.amount end
        return a.amount > b.amount
    end)
    return rows
end

local function TaughtRecipe(id)
    local quest = ns.GetSmithingQuestInfo(id)
    local product = quest and quest.teaches
    local name = product and (ns.SmithingQuestItems[product] or ns.RecipeCatalogData.names[product])
    if name then return "Teaches " .. name end
end

local function ShowRewards(ctx, info, expanded)
    local id = ctx.id
    local xp, money = ctx.xp, ctx.money
    if xp == nil then xp, money = ns.QuestTooltipRewards(id) end
    local rewards, choices = ItemRewards(id)
    if rewards then
        if not xp or xp == 0 then xp = tonumber(Read(GetQuestLogRewardXP, id)) end
        local honor = tonumber(Read(GetQuestLogRewardHonor, id))
        if honor and honor > 0 then rewards[#rewards+1] = honor .. " Honor" end
        for _, currency in ipairs(Read(C_QuestLog.GetQuestRewardCurrencies, id) or {}) do
            local name, amount = Public(currency.name), tonumber(Public(currency.totalRewardAmount))
            if name and amount and amount > 0 then rewards[#rewards+1] = amount .. " " .. name end
        end
    else
        rewards, choices = {}, {}
    end
    local basic = RewardText(xp, money)
    local taught = TaughtRecipe(id)
    local rep = Reputation(info.reputation)
    if basic == "" and not taught and #rewards + #choices + #rep == 0 then return false end
    Heading("Rewards")
    Line(basic)
    Line(taught, GREEN)
    local extra = false
    local function List(items, prefix)
        if #items == 0 then return end
        if not expanded and #items > 2 then
            Line(prefix .. #items .. " items", SOFT)
            extra = true
        else
            Line(prefix .. table.concat(items, "  •  "))
        end
    end
    List(rewards, "")
    List(choices, "Choose one of ")
    local limit = expanded and #rep or math.min(#rep, 2)
    for i = 1, limit do
        local entry = rep[i]
        Line(Tint(string.format("%+d", entry.amount), entry.amount < 0 and RED or GREEN)
            .. " " .. entry.name, SOFT)
    end
    if #rep > limit then
        Line(string.format("+%d more faction%s", #rep-limit, #rep-limit == 1 and "" or "s"), SOFT)
        extra = true
    end
    return extra
end

-- A nextQuestInChain value can be an exclusion, not a prerequisite.
-- Follow only explicit child links or a verified reverse prerequisite.
local function Contains(ids, id)
    for _, value in pairs(type(ids) == "table" and ids or {}) do
        if tonumber(value) == id then return true end
    end
    return false
end

local function FollowUps(id, expanded)
    local data, db = ns.QuestData, ns.QuestData.GetEntities()
    local value = data.Value
    local links, seen = {}, { [id] = true }
    local function Add(nextID)
        nextID = tonumber(nextID)
        if not nextID or nextID <= 0 or seen[nextID] or #links >= 4 then return end
        seen[nextID] = true
        if ns.ExcludedQuest(data, db, nextID)
            or (data.IsKnownUnavailable and data.IsKnownUnavailable(nextID))
            or (data.MatchesClassAndRace and not data.MatchesClassAndRace(db, nextID)) then return end
        local name = value(db, "name", nextID)
        if name then links[#links+1] = { id=nextID, name=name, level=tonumber(value(db,"questLevel",nextID)) } end
    end
    local parent = id
    while parent and #links < 4 do
        local before = #links
        local nextID = tonumber(value(db, "nextQuestInChain", parent))
        if nextID and nextID > 0 and (Contains(value(db, "preQuestSingle", nextID), parent)
            or Contains(value(db, "preQuestGroup", nextID), parent)) then Add(nextID) end
        for _, child in pairs(value(db, "childQuests", parent) or {}) do Add(child) end
        Add(value(db, "breadcrumbForQuestId", parent))
        if not expanded then break end
        -- Stop at a fork rather than choosing a path for the character.
        parent = #links == before + 1 and links[#links].id or nil
    end
    return links
end

local function ShowChain(links)
    if #links == 0 then return end
    Heading("Later quests")
    for _, link in ipairs(links) do
        local level = link.level and link.level > 0 and ("  •  Level " .. link.level) or ""
        Line(link.name .. Tint(level, SOFT))
        Line(TaughtRecipe(link.id), GREEN)
        local items, choices = ItemRewards(link.id)
        if items and #items > 0 then Line("  " .. table.concat(items, "  •  "), GREEN) end
        if choices and #choices > 0 then Line("  Choose one of " .. table.concat(choices, "  •  "), GREEN) end
    end
end

local function LevelColor(level)
    local color = Read(GetQuestDifficultyColor, level)
    if color and color.r and color.g and color.b then
        return string.format("ff%02x%02x%02x", math.floor(color.r*255+.5),
            math.floor(color.g*255+.5), math.floor(color.b*255+.5))
    end
    return difficulty[Difficulty(level, UnitLevel("player"), ns.QuestTrivialRange())][2]
end

local function Header(ctx)
    GameTooltip:SetText(ctx.name, 1, 0.82, 0, 1, true)
    local details = {}
    if ctx.questLevel and ctx.questLevel > 0 then
        details[#details+1] = Tint("Level " .. ctx.questLevel, LevelColor(ctx.questLevel))
    end
    local tag = Read(C_QuestLog and C_QuestLog.GetQuestTagInfo, ctx.id)
    local typeName = tag and Public(tag.tagName)
    if ctx.dungeon then
        details[#details+1] = (ctx.isRaid and "Raid" or typeName or "Dungeon") .. " • " .. ctx.dungeon
    elseif ctx.category then
        details[#details+1] = ctx.category:gsub(" quests$", "")
    elseif typeName and typeName ~= "" then
        details[#details+1] = typeName
    end
    if ctx.requiredLevel and ctx.requiredLevel > 1 and ctx.requiredLevel ~= ctx.questLevel then
        details[#details+1] = "Requires level " .. ctx.requiredLevel
    end
    Line(table.concat(details, "  •  "), SOFT)
    Line(ctx.professionRequirement, BLUE)
    local entry = ctx.raidEntry
    if entry then Line(entry.hint, entry.state == "warning" and AMBER or SOFT) end
    if ctx.plan then
        local status, purpose = ns.DungeonStepText(ctx.plan)
        Line(status, ctx.plan.inLog and GREEN or (ctx.plan.locked and AMBER or BLUE))
        Line(purpose, SOFT)
    end
end

local function Place(location)
    local text = location.zoneName or ""
    if location.inside and text ~= "" then text = "Inside " .. text end
    if location.coords then text = text .. " (" .. location.coords .. ")" end
    if location.distance then text = text .. string.format("  •  ~%d yd", location.distance) end
    return text
end

local function Places(ctx)
    local start, finish = ns.QuestTooltipLocations(ctx)
    local same = start and finish and start.kind ~= "item" and start.name == finish.name
        and start.zoneName == finish.zoneName and start.kind == finish.kind
    if ctx.plan and ctx.plan.inLog then
        if finish then
            Line("Turn in to " .. finish.name)
            Line(Place(finish), SOFT)
        end
        return nil
    elseif start then
        if start.kind == "item" then
            Line(start.itemName, GOLD)
            local levels = ""
            if start.minLevel then
                levels = "  •  Level " .. start.minLevel
                if start.maxLevel and start.maxLevel ~= start.minLevel then levels = levels .. "–" .. start.maxLevel end
            end
            Line("Drops from " .. start.name .. levels)
        else
            Line((same and "Start and finish with " or "Start with ") .. start.name)
        end
        Line(Place(start), SOFT)
    else
        Line(ctx.source)
    end
    if finish and not same then
        Line("Turn in to " .. finish.name)
        Line(Place(finish), SOFT)
    end
    return start
end

local function ShortText(text, limit)
    if #text <= limit then return text end
    local prefix = text:sub(1,limit):match("^(.*)%s")
    return prefix and (prefix .. "…") or text
end

local function ShowObjectives(ctx, info, expanded)
    local items, text = Objectives(ctx.id, info)
    local limit = expanded and 12 or 4
    local short = ShortText(text, expanded and 650 or 185)
    if short ~= "" or #items > 0 then
        Heading("Objectives")
        Line(short)
        Checklist(items, limit)
    elseif #info.items > 0 then
        Heading("Quest items")
        for _, item in ipairs(info.items) do Line(item.name) end
    end
    local materials = ns.GetQuestTooltipMaterials(ctx.id, items)
    if expanded and materials then
        Heading("Materials for remaining crafts")
        Checklist(materials, 10)
    end
    return materials or #items > limit or short ~= text
end

local function Hints(owner, start, more, expanded)
    local hints = {}
    if owner.data.onClick and start and start.hasPin then
        local action = not ns.Get("questPlaceMapPinsDirectly") and "share pin in chat"
            or (start.entrancePin and "pin entrance" or "pin location")
        hints[#hints+1] = "Left-click to " .. action
    end
    if owner.data.onRightClick then hints[#hints+1] = "Right-click for options" end
    GameTooltip:AddLine(" ")
    if more and not expanded then Line("Hold Shift for details", GOLD) end
    Line(table.concat(hints, "  •  "), BLUE)
end

function ns.ShowQuestTooltip(owner)
    local ctx = owner.data and owner.data.questContext
    local info = ctx and QuestFacts(ctx.id)
    if not info then return false end
    local expanded = IsShiftKeyDown and IsShiftKeyDown()
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    Header(ctx)
    GameTooltip:AddLine(" ")
    local start = Places(ctx)
    local more = ShowObjectives(ctx, info, expanded)
    more = ShowRewards(ctx, info, expanded) or more
    local links = FollowUps(ctx.id, expanded)
    if expanded then
        ShowChain(links)
    elseif links[1] and not (ctx.plan and ctx.plan.targetID == links[1].id) then
        Line("Leads to " .. links[1].name .. (#links > 1 and " …" or ""), BLUE)
    end
    Hints(owner, start, more or #links > 0, expanded)
    GameTooltip:Show()
    activeOwner, activeID = owner, ctx.id
    return true
end

-- A modifier can change without an OnEnter. Never redraw a recycled row,
-- reopen a dismissed tooltip, or take ownership from a different frame.
function ns.RefreshQuestTooltip(id)
    local owner = activeOwner
    local context = owner and owner.data and owner.data.questContext
    if context and context.id == activeID and (not id or id == context.id) and owner:IsVisible()
        and GameTooltip:IsShown() and GameTooltip:IsOwned(owner) and owner:IsMouseOver() then
        pcall(ns.ShowQuestTooltip, owner)
    end
end

local events = CreateFrame("Frame")
events:RegisterEvent("MODIFIER_STATE_CHANGED")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, event, key)
    if event == "MODIFIER_STATE_CHANGED" then
        if key == "LSHIFT" or key == "RSHIFT" then ns.RefreshQuestTooltip() end
    elseif key == "QuestieDB" then
        facts = {}
    end
end)
