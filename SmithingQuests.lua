-------------------------------------------------------------------------------
-- One stock allocation feeds both quest supplies and the skill-up route.
-------------------------------------------------------------------------------
local _, ns = ...
local QUEST_ICON, PLAN_ICON = "Interface\\Icons\\INV_Misc_Note_01", 134939
local recipes, rewards, smelting
local byQuest, quests = {}, ns.SmithingQuests
for _, q in ipairs(quests) do
    byQuest[q[1]] = q
    if q.alternate then byQuest[q.alternate] = q end
end

function ns.GetSmithingQuestInfo(id)
    return byQuest[id]
end

local function Name(itemID)
    return ns.SmithingQuestItems[itemID] or ns.RecipeCatalogData.names[itemID] or ("Item " .. itemID)
end

local function IndexRecipes()
    if recipes then return end
    local products, sources = {}, {}
    for _, entry in ipairs(ns.GetRecipeCatalogForProfession(164)) do
        products[entry.productID] = entry
        ns.YieldForBudget()
    end
    for _, q in ipairs(quests) do
        if q.teaches then sources[q.teaches] = q end
    end
    recipes, rewards = products, sources
end

local function ItemCount(id, bank)
    local api = C_Item and C_Item.GetItemCount or GetItemCount
    if not api then return 0 end
    local ok, count = pcall(api, id, bank == true)
    if not ok or (issecretvalue and issecretvalue(count)) then return 0 end
    return math.max(0, tonumber(count) or 0)
end

-- Publish the watch list only with the profession rows that use it. Bag events
-- compare counts here, without traversing quests, trainers or recipe tables.
local watched, pending, reusable
function ns.BeginSmithingQuestBuild(reuse)
    pending = nil
    reusable = reuse and watched or nil
end
function ns.CommitSmithingQuestBuild() watched, pending, reusable = pending, nil, nil end

function ns.SmithingQuestInventoryChanged(touched)
    if not watched then return false end
    local checkBank = BankFrame and BankFrame:IsShown()
    local inventory = watched.inventory
    for id in pairs(not checkBank and touched or inventory) do
        local stock = inventory[id]
        if stock and (stock.count ~= ItemCount(id) or (checkBank and stock.total ~= ItemCount(id, true))) then
            return true
        end
        ns.YieldForBudget()
    end
    return false
end

local function Stock(plan, id)
    local stock = plan.inventory[id]
    if not stock then
        local count = ItemCount(id)
        local total = math.max(count, ItemCount(id, true))
        stock = { count=count, total=total, bags=math.max(0, count - (plan.equipped[id] or 0)), bank=total-count }
        plan.inventory[id] = stock
        ns.YieldForBudget()
    end
    return stock
end

local function Learned(plan, recipe)
    local spell = recipe.spellID
    if plan.known[spell] == nil then
        plan.known[spell] = (plan.saved[tostring(spell)] or plan.saved[spell]) ~= nil
            or ns.IsProfessionRecipeKnown(spell) == true
    end
    return plan.known[spell]
end

-- The item order in QuestieDB can differ from the objective order in WoW.
-- Never assign an objective's quantity by position on multi-item quests.
local function LiveAmounts(q, questID)
    local api = C_QuestLog and C_QuestLog.GetQuestObjectives
    if not api then return end
    local ok, objectives = pcall(api, questID)
    if not ok or type(objectives) ~= "table" then return end
    local amounts = {}
    for _, obj in ipairs(objectives) do
        local amount = tonumber(obj.numRequired)
        if amount and amount > 0 and (obj.type == "item" or obj.type == nil) then
            local objectID = tonumber(obj.itemID or obj.objectID)
            for i = 1, #q[4], 2 do
                local id = q[4][i]
                if objectID == id or (#q[4] == 2 and #objectives == 1)
                    or (type(obj.text) == "string" and obj.text:lower():find(Name(id):lower(), 1, true)) then
                    amounts[id] = amount
                    break
                end
            end
        end
    end
    return amounts
end

local function Choices()
    local all = ns.Get("smithingQuestChoices") or {}
    return all[ns.CharacterKey()] or {}
end

local function ChangeChoice(q)
    local key = ns.CharacterKey()
    local all, choices = {}, {}
    for character, prefs in pairs(ns.Get("smithingQuestChoices") or {}) do all[character] = prefs end
    for k, value in pairs(all[key] or {}) do choices[k] = value end
    if q.path then
        if choices.path == q.path then choices.path = nil else choices.path = q.path end
    elseif q.branch then
        if choices.branch == q.branch then choices.branch = nil else choices.branch = q.branch end
    else
        choices[q[1]] = not choices[q[1]] or nil
    end
    all[key] = choices
    ns.Set("smithingQuestChoices", all, true)
    ns.RequestRefresh("professions", "smithing quest progress")
end

local function QuestLists(plan)
    local data = ns.QuestData
    local faction = UnitFactionGroup("player")
    local choices = Choices()
    local path, branch
    if ns.IsProfessionRecipeKnown(9788) then path = "armor"
    elseif ns.IsProfessionRecipeKnown(9787) then path = "weapon" end
    local future = {}
    for _, q in ipairs(quests) do
        local id = q[1]
        if not q.faction or q.faction == faction then
            local alternateActive = q.alternate and data.IsInLog(q.alternate)
            local active = alternateActive or data.IsInLog(id)
            local done = data.IsComplete(id) or (q.alternate and data.IsComplete(q.alternate))
            if q.path and (active or done) then path = q.path end
            if q.branch and (active or done or ns.IsProfessionRecipeKnown(q.branch)) then
                branch, path = q.branch, "weapon"
            end
            if active then
                local liveID = alternateActive and q.alternate or id
                plan.active[#plan.active+1] = { q=q, active=true, included=true, amounts=LiveAmounts(q, liveID) }
            elseif not done and not (ns.IsQuestHidden and ns.IsQuestHidden(id)) then
                future[#future+1] = q
            end
        end
        ns.YieldForBudget()
    end
    for _, q in ipairs(future) do
        if not (q.path and path) and not (q.branch and (branch or (path or choices.path) ~= "weapon")) then
            local included = not choices[q[1]]
            if q.path then included = choices.path == q.path end
            if q.branch then included = choices.branch == q.branch end
            plan.future[#plan.future+1] = { q=q, included=included }
            if included then plan.planned = plan.planned + 1 end
        end
    end
end

-- Reserve finished items before calculating crafts. Each unit in bags or bank
-- can be spent once. Unselected alternatives use a private preview balance.
local function Allocate(plan, task, id, quantity, depth)
    local stock = Stock(plan, id)
    local ledger = task.included and plan.used or task.preview
    local used = ledger[id] or 0
    local bags = math.min(quantity, math.max(0, stock.bags - used))
    local bank = math.min(quantity - bags, math.max(0, stock.bank - math.max(0, used-stock.bags)))
    local need = quantity - bags - bank
    ledger[id] = used + bags + bank
    local recipe = recipes[id]
    local reagents = recipe and recipe.reagents or (depth == 0 and task.q.halves)
    local item = { id=id, total=quantity, bags=bags, bank=bank, need=need, parts={} }
    if recipe then
        item.known = Learned(plan, recipe)
        local saved = plan.saved[tostring(recipe.spellID)] or plan.saved[recipe.spellID]
        if saved and saved.resultItemID == id and type(saved.reagents) == "table" and #saved.reagents > 0 then
            reagents = saved.reagents
        end
    end
    if task.included and (depth > 0 or not reagents) then
        local total = plan.materials[id] or { id=id, now=0, later=0, bags=0, bank=0, need=0 }
        local period = task.active and "now" or "later"
        total[period] = total[period] + quantity
        total.bags, total.bank = total.bags + bags, total.bank + bank
        total.need = total.need + need
        plan.materials[id] = total
    end
    if need > 0 and reagents and depth < 2 then
        local crafts = math.ceil(need / math.max(1, recipe and recipe.minimum or 1))
        item.crafts = crafts
        if recipe then
            local spell = recipe.spellID
            local fact = plan.training[spell] or {}
            if not item.known then
                if (fact.learnAt or 0) > plan.rank then
                    item.locked = "Requires " .. fact.learnAt .. " Blacksmithing"
                elseif (fact.level or 0) > plan.level then
                    item.locked = "Requires level " .. fact.level
                end
                if task.included and not plan.lessons[id] then
                    plan.lessons[id] = { id=id, recipe=recipe, active=task.active, fact=fact, locked=item.locked }
                end
            end
            -- Active quests are allocated first. Keep a batch tied to one
            -- turn-in even when several quests need the same component.
            if task.included and not item.locked and not plan.goals[spell] then
                plan.goals[spell] = { name=task.q[2], active=task.active, crafts=crafts, reagents=reagents }
            end
        end
        for _, part in ipairs(reagents) do
            local component = Allocate(plan, task, part.itemID, part.quantity * crafts, depth+1)
            item.parts[#item.parts+1] = component
        end
    end
    return item
end

local function PlanTask(plan, task)
    local q = task.q
    task.items, task.preview, task.total, task.bags, task.bank, task.crafts = {}, {}, 0, 0, 0, 0
    for i = 1, #q[4], 2 do
        local id = q[4][i]
        local amount = task.amounts and task.amounts[id] or q[4][i+1]
        local item = Allocate(plan, task, id, amount, 0)
        task.items[#task.items+1] = item
        task.total = task.total + amount
        task.bags, task.bank = task.bags + item.bags, task.bank + item.bank
        task.crafts = task.crafts + (item.crafts or 0)
    end
    if task.active and task.total == task.bags then plan.ready = plan.ready + 1 end
    ns.YieldForBudget()
end

local function BuildPlan(profession)
    IndexRecipes()
    local cache = ns.GetProfessionRecipeCache(164, profession.name)
    local plan = {
        active={}, future={}, materials={}, lessons={}, goals={}, inventory={}, used={}, equipped={},
        training=ns.GetProfessionTrainingBySpell(164), rank=profession.rank, level=UnitLevel and UnitLevel("player") or 0,
        saved=cache and cache.recipes or {}, known={}, planned=0, ready=0,
    }
    if GetInventoryItemID then
        for slot = 1, 19 do
            local id = GetInventoryItemID("player", slot)
            if id then plan.equipped[id] = (plan.equipped[id] or 0) + 1 end
        end
    end
    QuestLists(plan)
    for _, task in ipairs(plan.active) do PlanTask(plan, task) end
    for _, task in ipairs(plan.future) do PlanTask(plan, task) end
    return plan
end

-- Expansion only changes row visibility. It never invokes BuildPlan.
local function Disclosure(rows, key, parent, row)
    local pref = ns.CharacterKey() .. ":smithing:" .. key
    local function Expanded()
        return ns.Get("professionRecipeCatalogExpandedByCharacter")[pref] == true
    end
    local title = row.label
    row.label = function() return (Expanded() and "− " or "+ ") .. title end
    row.key, row.visible = "smithing-" .. key, parent
    row.disclosure, row.expanded = true, Expanded
    row.onClick = function()
        local prefs = ns.Get("professionRecipeCatalogExpandedByCharacter")
        local copy = {}
        for k, value in pairs(prefs) do copy[k] = value end
        copy[pref] = not Expanded() or nil
        ns.Set("professionRecipeCatalogExpandedByCharacter", copy, true)
        ns.RequestPresentationRefresh("smithing quest supplies")
    end
    rows[#rows+1] = row
    return function() return (not parent or parent()) and Expanded() end
end

local function Quantity(n, name)
    return n .. " " .. name .. (n == 1 and "" or "s")
end

local function Have(item)
    local text = item.bags .. (item.total and " from bags" or " in bags")
    if item.bank > 0 then text = text .. " • " .. item.bank .. (item.total and " from bank" or " in bank") end
    return text
end

local function Action(item)
    if item.need == 0 then
        return item.bank > 0 and ("Withdraw " .. item.bank) or "Ready"
    elseif item.crafts then
        if not recipes[item.id] then return "Combine halves" end
        if item.known then return "Craft " .. item.crafts end
        return "Need " .. item.need
    end
    return item.need .. " short"
end

local function ItemRow(rows, key, item, parent, depth)
    local detail = Have(item)
    if item.locked then
        detail = detail .. " • " .. item.locked
    elseif item.crafts and recipes[item.id] and not item.known then
        detail = detail .. " • Learn the plan to craft " .. item.crafts
    end
    local row = {
        label = item.total .. "x " .. Name(item.id), detail = detail,
        rightText = Action(item), icon = ns.ProfessionItemIcon(item.id),
        tooltipFunc = ns.ProfessionItemTooltip(item.id),
        state = item.need + item.bank == 0 and "ready" or "warning", indentLevel = depth,
    }
    if #item.parts > 0 and depth < 4 then
        local expanded = Disclosure(rows, key, parent, row)
        for _, part in ipairs(item.parts) do
            ItemRow(rows, key .. "-" .. part.id, part, expanded, depth+1)
        end
    else
        if #item.parts == 1 then
            local part = item.parts[1]
            row.sourceText = part.total .. "x " .. Name(part.id) .. " • " .. Action(part)
        end
        row.visible, row.key = parent, "smithing-" .. key
        rows[#rows+1] = row
    end
    ns.YieldForBudget()
end

local function QuestRow(rows, parent, task, profession)
    local q = task.q
    local detail = task.bags .. "/" .. task.total .. " packed"
    if task.bank > 0 then detail = detail .. " • " .. task.bank .. " in bank" end
    if task.crafts > 0 and not q.book then
        detail = detail .. " • " .. task.crafts .. " left to craft"
    end
    if not task.active and profession.rank < q[3] then
        detail = detail .. " • " .. q[3] .. " Blacksmithing"
    end
    local ready = task.bags == task.total
    local row = {
        label=q[2], detail=detail, icon=ns.ProfessionItemIcon(task.items[1].id),
        state=ready and "ready" or task.active and "warning" or "info",
        indentLevel=task.active and 1 or 2,
        rightText=task.active and (ready and "Ready to turn in" or "In quest log")
            or (task.included and "Planned" or "Not planned"),
        tooltip=detail,
    }
    if q.teaches then row.tooltip = row.tooltip .. "\nTeaches " .. Name(q.teaches) .. "." end
    if not task.active then
        row.onRightClick = function() ChangeChoice(q) end
        row.rightClickHint = task.included and "Right-click to stop saving supplies."
            or "Right-click to save supplies for this quest."
        if q.path or q.branch then
            row.tooltip = row.tooltip .. "\nChoose one specialization to plan for."
        end
    end
    local key = "quest-" .. q[1]
    local expanded = Disclosure(rows, key, parent, row)
    for _, item in ipairs(task.items) do
        ItemRow(rows, key .. "-" .. item.id, item, expanded, row.indentLevel+1)
    end
end

local function MaterialRows(rows, parent, plan)
    local list, missing, withdrawals = {}, 0, 0
    for _, item in pairs(plan.materials) do
        list[#list+1] = item
        if item.need > 0 then missing = missing + 1 end
        if item.bank > 0 then withdrawals = withdrawals + 1 end
    end
    if #list == 0 then return end
    ns.BudgetedSort(list, function(a, b)
        if (a.now > 0) ~= (b.now > 0) then return a.now > 0 end
        if (a.need > 0) ~= (b.need > 0) then return a.need > 0 end
        return Name(a.id) < Name(b.id)
    end)
    local detail = missing > 0 and Quantity(missing, "material") .. " short" or "All materials on hand"
    if withdrawals > 0 then detail = detail .. " • " .. withdrawals .. " to withdraw" end
    local expanded = Disclosure(rows, "stock", parent, {
        label="Materials to keep", detail=detail, indentLevel=1, icon=ns.ProfessionItemIcon(3860),
        tooltip="Active quests get first pick. Later quantities cover the quests marked Planned.\nGrinding stones are shown with the raw stone needed to make any missing ones.",
        state=missing + withdrawals > 0 and "info" or "ready",
    })
    for _, item in ipairs(list) do
        local id = item.id
        local timing = item.now > 0 and (item.now .. " now") or ""
        if item.later > 0 then
            timing = timing .. (item.now > 0 and " • " or "") .. item.later .. " later"
        end
        local shortage = item.need > 0 and (item.need .. " short") or Action(item)
        if item.need > 0 and recipes[id] and Learned(plan, recipes[id]) then
            shortage = "Craft " .. math.ceil(item.need / math.max(1, recipes[id].minimum))
        end
        rows[#rows+1] = {
            key="smithing-stock-" .. id, label=(item.now + item.later) .. "x " .. Name(id),
            detail=timing .. " • " .. Have(plan.inventory[id]), rightText=shortage,
            state=item.need + item.bank == 0 and "ready" or "warning",
            icon=ns.ProfessionItemIcon(id), tooltipFunc=ns.ProfessionItemTooltip(id),
            indentLevel=2, visible=expanded,
        }
        ns.YieldForBudget()
    end
end

-- Start from the materials for unfinished crafts. Use one balance for bars
-- requested directly and bars used in alloys (e.g. Iron Bars for Steel).
-- Include future smelts even if the miner has yet to train them.
local function OreRows(rows, plan)
    if not smelting then
        local conversions = {}
        for _, skill in ipairs({186, 333}) do
            for _, recipe in ipairs(ns.GetRecipeCatalogForProfession(skill)) do
                local source = ns.GetMiningMaterialSource(recipe.productID)
                if (skill == 186 and source and source.action == "smelt")
                    or (skill == 333 and recipe.productID == 12655) then -- Enchanted Thorium Bar
                    conversions[recipe.productID] = recipe
                end
                ns.YieldForBudget()
            end
        end
        smelting = conversions
    end

    local balance, ores, totals = {}, {}, { now=0, later=0 }
    local function Consume(id, count, period)
        if count <= 0 then return end
        local recipe = smelting[id]
        local source = ns.GetMiningMaterialSource(id)
        if not recipe and not (source and source.action == "mine") then return end
        local stock = Stock(plan, id)
        local available = balance[id] or (stock.bags + stock.bank)
        local used = math.min(available, count)
        balance[id] = available - used
        local missing = count - used
        if missing == 0 then return end
        if recipe then
            local output = math.max(1, recipe.minimum)
            local crafts = math.ceil(missing / output)
            balance[id] = crafts * output - missing
            for _, reagent in ipairs(recipe.reagents) do
                Consume(reagent.itemID, reagent.quantity * crafts, period)
            end
        else
            local ore = ores[id] or { id=id, now=0, later=0 }
            ore[period] = ore[period] + missing
            ores[id] = ore
            totals[period] = totals[period] + missing
        end
    end
    for _, period in ipairs({"now", "later"}) do
        for id, item in pairs(plan.materials) do
            Consume(id, item[period], period)
            ns.YieldForBudget()
        end
    end
    if not next(ores) then return end
    local list = {}
    for _, ore in pairs(ores) do list[#list+1] = ore end
    ns.BudgetedSort(list, function(a, b)
        if a.now ~= b.now then return a.now > b.now end
        if a.later ~= b.later then return a.later > b.later end
        return Name(a.id) < Name(b.id)
    end)
    local function Breakdown(ore)
        return ore.now .. " for active quests • " .. ore.later .. " for planned quests"
    end
    local expanded = Disclosure(rows, "ore", nil, {
        label="Ore for Blacksmithing quests", detail=Breakdown(totals),
        icon=ns.ProfessionItemIcon(list[1].id), state="info",
        tooltip="Active quests get first pick of finished items, bars and ore in your bags and bank. Each quest craft counts once.",
    })
    for _, ore in ipairs(list) do
        local id = ore.id
        local stock = plan.inventory[id]
        rows[#rows+1] = {
            key="smithing-ore-" .. id, label=(ore.now + ore.later) .. "x " .. Name(id),
            detail=Breakdown(ore), rightText=Have({bags=stock.bags, bank=stock.bank}),
            icon=ns.ProfessionItemIcon(id), tooltipFunc=ns.ProfessionItemTooltip(id),
            state=ore.now > 0 and "warning" or "info", indentLevel=1, visible=expanded,
        }
    end
end

local function LessonRows(rows, parent, plan, mapID)
    local list = {}
    for _, lesson in pairs(plan.lessons) do
        list[#list+1] = lesson
    end
    if #list == 0 then return end
    ns.BudgetedSort(list, function(a, b)
        if a.active ~= b.active then return a.active end
        local left, right = a.fact.learnAt or 0, b.fact.learnAt or 0
        if left ~= right then return left < right end
        return Name(a.id) < Name(b.id)
    end)
    local expanded = Disclosure(rows, "lessons", parent, {
        label="Plans to learn", detail=Quantity(#list, "plan") .. " for unfinished crafts",
        indentLevel=1, icon=PLAN_ICON, state="info",
        tooltip="Only crafts still needed for your active and planned quests are listed.",
    })
    for _, lesson in ipairs(list) do
        local fact, id = lesson.fact, lesson.id
        local planID = (fact.teachingItemID or 0) > 0 and fact.teachingItemID or nil
        local source, hint
        if planID then
            local stock = Stock(plan, planID)
            if stock.bags > 0 then hint = "Plan in bags"
            elseif stock.bank > 0 then hint = "Plan in bank" end
        end
        if not hint then
            if rewards[id] then
                hint = "Reward from " .. rewards[id][2]
            elseif fact.source == "trainer" then
                hint = lesson.locked and "Trainer" or "Blacksmithing trainer"
            elseif fact.source == "vendor" then
                source = ns.GetRecipeAcquisitionFact(lesson.recipe, mapID)
                hint = source and source.detail or "Vendor plan"
                if source and source.vendorName and source.coordinateText then
                    hint = source.vendorName .. " • " .. (source.zoneName or "") .. " " .. source.coordinateText
                end
            end
        end
        local detail = hint or "Plans: " .. Name(id)
        if lesson.locked then detail = lesson.locked .. " • " .. detail end
        local row = {
            key="smithing-plan-" .. id, label=Name(id), rightText=lesson.active and "Active quest" or "Planned quest",
            detail=detail, icon=ns.ProfessionItemIcon(planID or id), state="info",
            indentLevel=2, visible=expanded,
        }
        if source then ns.AttachRecipeVendorPin(row, source) end
        if planID then
            row.tooltipFunc = ns.ProfessionItemTooltip(planID, row.clickHint and row.clickHint())
        else
            row.spellID, row.tooltip = lesson.recipe.spellID, ""
        end
        rows[#rows+1] = row
        ns.YieldForBudget()
    end
end

local function BuildRows(rows, plan, profession, mapID)
    if #plan.active + #plan.future == 0 then return end
    local detail = #plan.active .. " active • " .. plan.planned .. " planned"
    if plan.ready > 0 then detail = plan.ready .. " ready to turn in • " .. detail end
    local expanded = Disclosure(rows, "supplies", nil, {
        label="Quest supplies", detail=detail, icon=QUEST_ICON,
        state=plan.ready > 0 and "ready" or "info",
        tooltip="Check finished turn-ins, materials and missing plans. Active quests use your supplies first.",
    })
    for _, task in ipairs(plan.active) do QuestRow(rows, expanded, task, profession) end
    MaterialRows(rows, expanded, plan)
    LessonRows(rows, expanded, plan, mapID)
    if #plan.future > 0 then
        local future = Disclosure(rows, "future", expanded, {
            label="Upcoming quests", detail=plan.planned .. " planned • Right-click a quest to change your list",
            tooltip="Plan ahead for later turn-ins, including quests you haven't unlocked yet.\nOnly quests marked Planned count toward supplies.",
            indentLevel=1, icon=QUEST_ICON, state="info",
        })
        for _, task in ipairs(plan.future) do QuestRow(rows, future, task, profession) end
    end
end

function ns.PrepareSmithingQuests(profession, mapID, includeOre)
    if pending then return pending.goals end
    if reusable and reusable.character == ns.CharacterKey() then
        pending = reusable
    else
        local plan = BuildPlan(profession)
        local result = { inventory=plan.inventory, goals=plan.goals, rows={}, oreRows={}, character=ns.CharacterKey() }
        BuildRows(result.rows, plan, profession, mapID)
        if includeOre then OreRows(result.oreRows, plan) end
        pending = result
    end
    return pending.goals
end

function ns.AddSmithingOreRows(rows)
    if not pending then return end
    for _, row in ipairs(pending.oreRows) do rows[#rows+1] = row end
end

function ns.AddSmithingQuestRows(rows, profession, mapID)
    ns.PrepareSmithingQuests(profession, mapID)
    for _, row in ipairs(pending.rows) do
        rows[#rows+1] = row
        ns.YieldForBudget()
    end
end

function ns.RefreshSmithingQuests(questID)
    if (watched or pending) and (not questID or byQuest[tonumber(questID)]) then
        ns.RequestRefresh("professions", "smithing quest progress")
    end
end

local events = CreateFrame("Frame")
for _, event in ipairs({"QUEST_ACCEPTED", "QUEST_REMOVED", "QUEST_TURNED_IN", "BANKFRAME_CLOSED"}) do
    pcall(events.RegisterEvent, events, event)
end
events:SetScript("OnEvent", function(_, event, first, second)
    local id = event == "QUEST_ACCEPTED" and second or first
    if event == "BANKFRAME_CLOSED" then ns.RefreshSmithingQuests()
    elseif id then ns.RefreshSmithingQuests(id) end
end)
