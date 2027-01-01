-------------------------------------------------------------------------------
-- Adventure Tracker: permanent, inventory-aware profession levelling routes.
-------------------------------------------------------------------------------
local _, ns = ...

local trainingCache = {}
local utilityCache
local LearnedMap
local PluralCraftName
local selectedRouteByProfession = {}
local stagedRouteByProfession
local stagedOvertimeRank
local committedRouteInventorySignature = ""
local stagedRouteInventorySignature

local GATHERING_CONSUMERS = {
    [186] = { [164] = true, [202] = true }, -- Mining -> Blacksmithing / Engineering
    [182] = { [171] = true },               -- Herbalism -> Alchemy
    [393] = { [165] = true },               -- Skinning -> Leatherworking
    [356] = { [185] = true },               -- Fishing -> Cooking
}

local TRADE_GOODS_CLASS = 7
local TRADE_GOODS_LEATHER = 6
local TRADE_GOODS_HERB = 9

local EASY_SOURCES = {
    auto = true,
    trainer = true,
    ["quest+trainer"] = true,
}

-- Basic bolts stock the next tier of Tailoring recipes. Use product IDs,
-- leaving the trainer and difficulty data in charge of the skill ranges.
local CLOTH_BOLTS = {
    [2996] = true, [2997] = true, [4305] = true, [4339] = true, [14048] = true,
}

local function ItemCount(itemID)
    local api = C_Item and C_Item.GetItemCount or _G.GetItemCount
    if type(api) ~= "function" then return 0 end
    local ok, count = pcall(api, itemID)
    return ok and math.max(0, tonumber(count) or 0) or 0
end

local function ItemName(itemID)
    local data = ns.RecipeCatalogData
    local name = data and data.names and data.names[itemID]
    if name then return name end
    local api = C_Item and C_Item.GetItemNameByID or GetItemInfo
    if type(api) == "function" then
        local ok, value = pcall(api, itemID)
        if ok and value then return value end
    end
    local enchanting = ns.EnchantingData
    if enchanting and enchanting.reagentNames[itemID] then return enchanting.reagentNames[itemID] end
    if ns.RequestItemData then ns.RequestItemData(itemID, "professions") end
    return "Item " .. tostring(itemID)
end

local function ItemIcon(itemID)
    if C_Item and C_Item.GetItemIconByID then
        local ok, value = pcall(C_Item.GetItemIconByID, itemID)
        if ok and value then return value end
    end
    return 134939
end

local function ItemTooltip(itemID)
    return function(owner)
        GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
        local handled = false
        if GameTooltip.SetItemByID then
            handled = pcall(GameTooltip.SetItemByID, GameTooltip, itemID)
        end
        if not handled and GameTooltip.SetHyperlink then
            handled = pcall(GameTooltip.SetHyperlink, GameTooltip, "item:" .. tostring(itemID))
        end
        if not handled then return false end
        GameTooltip:Show()
        return true
    end
end

local function SpellName(spellID, productID, fallback)
    if C_Spell and C_Spell.GetSpellName then
        local ok, value = pcall(C_Spell.GetSpellName, spellID)
        if ok and value then return value end
    end
    return fallback or ItemName(productID)
end

local function FormatMoney(amount)
    amount = math.max(0, math.floor(tonumber(amount) or 0))
    if amount == 0 then return "free" end
    if ns.FormatMarketPrice then return ns.FormatMarketPrice(amount) end
    return tostring(amount) .. " copper"
end

local function TrainingIndex(skillLineID)
    skillLineID = tonumber(skillLineID)
    -- Prefer an explicit requirement from this character's trainer. Rebuild
    -- the lookup only when a trainer visit replaces the saved snapshot.
    local trainer = skillLineID == 164 and ns.GetSmithingTrainerCache and ns.GetSmithingTrainerCache()
    local cached = trainingCache[skillLineID]
    if cached and cached.trainer == trainer then return cached end
    local requirements = {}
    for _, service in ipairs(trainer and trainer.services or {}) do
        local skill = tonumber(service.requiredSkill)
        if skill and skill > 0 and service.name then requirements[service.name] = skill end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    local rows, bySpell = {}, {}
    local source = ns.ProfessionTrainingData and ns.ProfessionTrainingData.recipes
    for _, raw in ipairs(source and source[skillLineID] or {}) do
        local flags = tostring(raw[8] or "")
        local requirement
        if trainer and raw[4] == "trainer" and raw[3] > 0 then
            requirement = requirements[ns.RecipeCatalogData.names[raw[3]]]
                or requirements[SpellName(raw[1], raw[3])]
        end
        local fact = {
            spellID = tonumber(raw[1]),
            learnAt = requirement or tonumber(raw[2]) or 0,
            productID = tonumber(raw[3]) or 0,
            source = tostring(raw[4] or ""),
            cost = tonumber(raw[5]) or 0,
            teachingItemID = tonumber(raw[6]) or 0,
            level = tonumber(raw[7]) or 0,
            auto = flags:find("auto", 1, true) ~= nil,
            favor = flags:find("favor", 1, true) ~= nil,
            rank = flags:find("rank", 1, true) ~= nil,
        }
        rows[#rows + 1], bySpell[fact.spellID] = fact, fact
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    trainingCache[skillLineID] = { rows=rows, bySpell=bySpell, trainer=trainer }
    return trainingCache[skillLineID]
end

function ns.GetPermanentProfessionTraining(skillLineID)
    return TrainingIndex(skillLineID).rows
end

local function TrainingBySpell(skillLineID)
    return TrainingIndex(skillLineID).bySpell
end
ns.GetProfessionTrainingBySpell = TrainingBySpell

local function SpellKnown(spellID)
    if C_SpellBook and C_SpellBook.IsSpellKnown then
        local bank = Enum and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
        local ok, known = pcall(C_SpellBook.IsSpellKnown, spellID, bank)
        if ok and known == true then return true end
    end
    if IsPlayerSpell then
        local ok, known = pcall(IsPlayerSpell, spellID)
        if ok and known == true then return true end
    end
    if IsSpellKnown then
        local ok, known = pcall(IsSpellKnown, spellID)
        if ok and known == true then return true end
    end
    return false
end


function ns.IsProfessionRecipeKnown(spellID, profession)
    if profession then
        local learned = LearnedMap and LearnedMap(profession)
        if learned and learned[tonumber(spellID)] then return true end
    end
    return SpellKnown(tonumber(spellID))
end

LearnedMap = function(profession)
    local learned = {}
    local cache = ns.GetProfessionRecipeCache
        and ns.GetProfessionRecipeCache(profession.skillLineID, profession.name)
    for _, recipe in pairs(cache and cache.recipes or {}) do
        if recipe.recipeID then learned[tonumber(recipe.recipeID)] = true end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return learned
end
ns.GetLearnedProfessionSpells = LearnedMap

local function BaseChanceAt(entry, skill)
    local yellow, grey = tonumber(entry.yellowAt) or 0, tonumber(entry.greyAt) or 0
    skill = tonumber(skill) or 0
    if yellow <= 0 or grey <= yellow or skill >= grey then return 0 end
    if skill < yellow then return 1 end
    return math.max(0, math.min(1, (grey - skill) / (grey - yellow)))
end

-- The 5/5 crafting log supports a multiplier, with 4% per rank estimated
-- between 0 and 5. Keep difficulty tied to the original recipe thresholds.
-- https://www.curseforge.com/wow/addons/skillup-forever/files/10107557
local function ChanceAt(candidate, skill)
    local base = BaseChanceAt(candidate.entry, skill)
    return math.min(1, base * (1 + 0.04 * candidate.overtimeRank)), base
end

local function DifficultyAt(candidate, skill)
    local chance, base = ChanceAt(candidate, skill)
    if chance <= 0 then return "gray", chance end
    if skill < (tonumber(candidate.entry.yellowAt) or 0) then return "orange", chance end
    if base > 0.5 then return "yellow", chance end
    return "green", chance
end

local function ExpectedCrafts(candidate, fromSkill, toSkill)
    local expected = 0
    for skill = fromSkill, math.max(fromSkill, toSkill - 1) do
        local chance = ChanceAt(candidate, skill)
        if chance <= 0 then return math.huge end
        expected = expected + (1 / chance)
    end
    return math.max(1, math.ceil(expected))
end

local function UtilityIndex()
    if utilityCache then return utilityCache end
    utilityCache = {}
    local skillLines = { 129, 164, 165, 171, 185, 197, 202, 333, 186 }
    for _, skillLineID in ipairs(skillLines) do
        for _, entry in ipairs(ns.GetRecipeCatalogForProfession(skillLineID) or {}) do
            for _, reagent in ipairs(entry.reagents or {}) do
                utilityCache[reagent.itemID] = (utilityCache[reagent.itemID] or 0) + 1
                if ns.YieldForBudget then ns.YieldForBudget() end
            end
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
    end
    return utilityCache
end

local function UnitValue(itemID)
    local price, provider, basis
    if ns.GetMarketPrice then price, provider, basis = ns.GetMarketPrice(itemID) end
    if price then return price, provider, basis, true end
    local vendor = ns.RecipeCatalogData and ns.RecipeCatalogData.buy
    vendor = vendor and tonumber(vendor[itemID])
    if vendor and vendor > 0 then return vendor, "vendor", "price", true end
    return 100, nil, nil, false
end

local function CandidateMaterials(entry, supplies)
    local totalCost, totalUnits, haveCrafts = 0, 0, math.huge
    local priced, provider, basis = true
    for _, reagent in ipairs(entry.reagents or {}) do
        local quantity = math.max(1, tonumber(reagent.quantity) or 1)
        local item = supplies[reagent.itemID]
        if not item then
            local value, source, valueBasis, known = UnitValue(reagent.itemID)
            item = { value=value, provider=source, basis=valueBasis, priced=known, count=ItemCount(reagent.itemID) }
            supplies[reagent.itemID] = item
        end
        totalCost = totalCost + item.value * quantity
        totalUnits = totalUnits + quantity
        haveCrafts = math.min(haveCrafts, math.floor(item.count / quantity))
        priced = priced and item.priced
        provider, basis = provider or item.provider, basis or item.basis
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    if haveCrafts == math.huge then haveCrafts = 0 end
    -- Levelling recommendations should compare the materials the player must
    -- actually spend. Crediting a crafted item's market value assumes an
    -- immediate sale and can make an expensive route look artificially cheap.
    return {
        costPerCraft = totalCost,
        units = totalUnits,
        bagCrafts = haveCrafts,
        provider = provider,
        basis = basis,
        priced = priced,
    }
end

local function SourceEasy(source)
    if EASY_SOURCES[source] then return true end
    return source and source:find("trainer", 1, true) ~= nil
end

local function CarriedRodRank()
    local rods = ns.EnchantingData.rods
    for tier = #rods, 1, -1 do
        if ItemCount(rods[tier]) > 0 then return tier end
    end
    return 0
end

-- The item catalogue cannot describe an effect applied to existing gear.
-- Join these spells only for Enchanting routes, leaving product searches alone.
local function EnchantingRecipes(profession, catalog)
    local data = ns.EnchantingData
    local cache = ns.GetProfessionRecipeCache and ns.GetProfessionRecipeCache(333, profession.name)
    local recipes = {}
    for _, entry in ipairs(catalog) do
        if not data.rodRank[entry.productID] then recipes[#recipes + 1] = entry end
    end
    for id, entry in pairs(data.direct) do
        if entry.greyAt > profession.rank then
            local saved = cache and cache.recipes and cache.recipes[tostring(id)]
            if saved then
                -- Use the character's actual schematic where available. Scan
                -- colors go stale as skill increases, so use numeric thresholds.
                entry = {
                    spellID = id, enchantName = saved.name or entry.enchantName, icon = saved.icon,
                    yellowAt = entry.yellowAt, greyAt = entry.greyAt,
                    reagents = #(saved.reagents or {}) > 0 and saved.reagents or entry.reagents,
                }
            end
            recipes[#recipes + 1] = entry
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return recipes
end

-- Compare future recipes using the same prices and starting inventory,
-- subtracting the ingredients already used to reach each checkpoint.
local function ScoreAt(candidate, rank, supplies, spent)
    local entry = candidate.entry
    local difficulty, chance = DifficultyAt(candidate, rank)
    if chance <= 0 then return end
    local tier = difficulty == "orange" and 5 or difficulty == "yellow" and 4 or 3
    -- Apply the same preference at a future lesson and after learning it.
    -- Leftover cloth should not extend the old batch past an orange bolt.
    if candidate.clothBolt and difficulty == "orange" then tier = 6 end
    local materials = candidate.materials
    if not materials then
        materials = CandidateMaterials(entry, supplies)
        candidate.materials = materials
    end
    local bagCrafts = materials.bagCrafts
    if spent and bagCrafts > 0 then
        for _, part in ipairs(entry.reagents) do
            local used = spent[part.itemID]
            if used then
                local left = math.max(0, supplies[part.itemID].count - used)
                bagCrafts = math.min(bagCrafts, math.floor(left / part.quantity))
            end
        end
    end
    if candidate.enchanting then
        -- Each color has four groups (rod and ingredients on hand).
        -- Cost per expected point ranks recipes within their group.
        local group = tier * 4 + (candidate.missingRod and 0 or 2) + (bagCrafts > 0 and 1 or 0)
        local cost = materials.costPerCraft / chance
        return group + 1 / (1 + cost), tier, chance
    end
    local bonus = 0
    if bagCrafts > 0 then
        local target = difficulty == "orange" and entry.yellowAt or math.min(entry.greyAt, rank + 10)
        bonus = bagCrafts >= ExpectedCrafts(candidate, rank, target) and 6000000 or 2000000
    end

    -- A trainable recipe and a learned recipe compete on reagent cost.
    local fact = candidate.training
    local score = tier * 100000000
        + ((candidate.learned or candidate.easy) and 2500000
            or candidate.acquisition.localSource and 1000000 or 400000)
        + bonus
        + math.floor(chance * 1000000)
        + math.min(25, bagCrafts) * 30000
        + math.min(50, candidate.utility) * 10000
        - math.min(2000000, materials.costPerCraft / math.max(chance, 0.1))
        - materials.units * 100
        - (not candidate.easy and fact and fact.cost or 0)
    return score, tier, chance
end

local function BreakScoreTie(a, b)
    if a.enchanting and (a.learned == true) ~= (b.learned == true) then return a.learned == true end
    return a.entry.spellID < b.entry.spellID
end

local function CandidateList(profession, mapID, supplies, overtimeRank)
    local rank, cap = tonumber(profession.rank) or 0, tonumber(profession.maxRank) or 0
    if rank >= cap then return {} end
    local training = TrainingBySpell(profession.skillLineID)
    local learned = LearnedMap(profession)
    local utility = profession.skillLineID ~= 333 and UtilityIndex()
    local candidates, future = {}, {}
    local recipes = ns.GetRecipeCatalogForProfession(profession.skillLineID) or {}
    local enchanting = profession.skillLineID == 333 and ns.EnchantingData
    local rodRank
    if enchanting then
        recipes = EnchantingRecipes(profession, recipes)
        rodRank = CarriedRodRank()
    end
    for _, entry in ipairs(recipes) do
        local fact = training[entry.spellID]
        local learnAt = fact and fact.learnAt or math.max(1, (tonumber(entry.yellowAt) or 1) - 25)
        local known = learned[entry.spellID] == true or SpellKnown(entry.spellID)
            or (fact and fact.auto == true and learnAt <= rank)
        if entry.enchantName and known then learnAt = math.min(learnAt, rank) end
        local easy = fact and SourceEasy(fact.source) or false
        local acquisition = not entry.enchantName and not known and not easy and ns.GetRecipeAcquisitionFact
            and ns.GetRecipeAcquisitionFact(entry, mapID) or nil
        -- A random creature or world-object drop belongs in the attainable
        -- recipe catalogue, not in the player's primary levelling instruction.
        -- It becomes actionable here only after the teaching item is owned.
        local actionableAcquisition = acquisition and (acquisition.kind == "owned"
            or acquisition.kind == "vendor" or acquisition.kind == "quest")
        if learnAt < cap and BaseChanceAt(entry, math.max(rank, learnAt)) > 0
            and (known or easy or actionableAcquisition) and #(entry.reagents or {}) > 0 then
            local rod = enchanting and enchanting.rodBySpell[entry.spellID]
            local candidate = {
                entry = entry, training = fact, learnAt = learnAt, overtimeRank = overtimeRank,
                learned = known, easy = easy, acquisition = acquisition,
                enchanting = profession.skillLineID == 333,
                rodID = rod, missingRod = rod and rodRank < enchanting.rodRank[rod],
                clothBolt = profession.skillLineID == 197 and CLOTH_BOLTS[entry.productID],
                utility = utility and utility[entry.productID] or 0,
            }
            if learnAt <= rank then
                candidate.score, candidate.tier, candidate.chance = ScoreAt(candidate, rank, supplies)
                candidate.orange = rank < entry.yellowAt
                candidates[#candidates + 1] = candidate
            else
                future[#future + 1] = candidate
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    ns.BudgetedSort(candidates, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        return BreakScoreTie(a, b)
    end)
    return candidates, future
end

-- Compare at lessons and difficulty changes. Combine consecutive batches
-- while the same craft still wins, up to the rank cap or gray threshold.
local function BatchTarget(best, candidates, future, rank, cap, supplies)
    local entry = best.entry
    local green = math.ceil((entry.yellowAt + entry.greyAt) / 2)
    local limit = math.min(cap, entry.greyAt)
    if best.utilityException then
        -- This detour is worthwhile only while we already have the supplies.
        local target = rank + 1
        while target < limit and ChanceAt(best, target) >= 0.35
            and ExpectedCrafts(best, rank, target + 1) <= best.materials.bagCrafts do
            target = target + 1
        end
        limit = target
    end
    local checks, seen = {}, {}
    local function CheckAt(skill)
        if skill > rank and skill < limit and not seen[skill] then
            checks[#checks + 1] = skill
            seen[skill] = true
        end
    end
    CheckAt(entry.yellowAt)
    CheckAt(green)
    for _, other in ipairs(future) do CheckAt(other.learnAt) end
    table.sort(checks)
    for _, skill in ipairs(checks) do
        local spent = {}
        local crafts = ExpectedCrafts(best, rank, skill)
        for _, part in ipairs(entry.reagents) do spent[part.itemID] = part.quantity * crafts end
        local score = ScoreAt(best, skill, supplies, spent)
        for _, pool in ipairs({candidates, future}) do
            for _, other in ipairs(pool) do
                if other ~= best and other.learnAt <= skill then
                    local value = ScoreAt(other, skill, supplies, spent)
                    if value and (value > score or (value == score and BreakScoreTie(other, best))) then
                        return skill
                    end
                end
                if ns.YieldForBudget then ns.YieldForBudget() end
            end
        end
    end
    return limit
end

local function OvertimeRank()
    return stagedOvertimeRank or (ns.GetWorkingOvertimeRank and ns.GetWorkingOvertimeRank()) or 0
end

local function PickCandidate(profession, mapID, overtimeRank)
    local supplies = {}
    local candidates, future = CandidateList(profession, mapID, supplies, overtimeRank or OvertimeRank())
    local best = candidates[1]
    if not best then return nil end

    -- A useful bulk component is the one deliberate exception to the orange
    -- default: use it when bags support several crafts and the orange route
    -- cannot even be started from current materials.
    if best.orange and not best.clothBolt and not best.enchanting and best.materials.bagCrafts == 0 then
        for _, candidate in ipairs(candidates) do
            if not candidate.orange and candidate.chance >= 0.35
                and candidate.utility >= 2 and candidate.materials.bagCrafts >= 5 then
                candidate.utilityException = true
                best = candidate
                break
            end
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
    end

    local rank = tonumber(profession.rank) or 0
    best.rank, best.cap = profession.rank, profession.maxRank
    best.target = BatchTarget(best, candidates, future, rank, tonumber(profession.maxRank), supplies)
    -- Keep the low-odds tail visible for shopping without asking players to
    -- grind hundreds of expensive items just to turn a recipe gray.
    local green = math.ceil((best.entry.yellowAt + best.entry.greyAt) / 2)
    if rank < green and best.target > green then
        best.optionalTarget = best.target
        best.optionalCrafts = ExpectedCrafts(best, rank, best.target)
        best.target = green
    end
    best.expectedCrafts = ExpectedCrafts(best, rank, best.target)
    best.estimated = best.expectedCrafts > best.target - rank
    best.materials.routeCrafts = best.expectedCrafts
    return best, candidates
end

ns.GetProfessionRouteCandidate = PickCandidate

local function RefreshCandidateInventory(candidate)
    if not candidate then return nil end
    local materials = {}
    for key, value in pairs(candidate.materials or {}) do materials[key] = value end
    local haveCrafts = math.huge
    for _, reagent in ipairs(candidate.entry.reagents or {}) do
        local quantity = math.max(1, tonumber(reagent.quantity) or 1)
        haveCrafts = math.min(haveCrafts, math.floor(ItemCount(reagent.itemID) / quantity))
    end
    materials.bagCrafts = haveCrafts == math.huge and 0 or haveCrafts
    candidate.materials = materials
    if candidate.rodID then
        candidate.missingRod = CarriedRodRank() < ns.EnchantingData.rodRank[candidate.rodID]
    end
    return candidate
end

local function SelectProfessionRoute(profession, mapID, reuseSelected)
    local routeKey = tostring(profession.skillLineID)
    local routeSelections = stagedRouteByProfession or selectedRouteByProfession
    local candidate = routeSelections[routeKey]
    local plan = candidate and (candidate.smithingOptions or candidate)
    local overtimeRank = OvertimeRank()
    if plan and plan.rank == profession.rank and plan.cap == profession.maxRank and candidate.overtimeRank == overtimeRank then
        return reuseSelected and RefreshCandidateInventory(candidate) or candidate
    end
    candidate = PickCandidate(profession, mapID, overtimeRank)
    routeSelections[routeKey] = candidate
    return candidate
end

-- The ranked list already passed skill, source and difficulty checks. Keep
-- it with the committed selection so finishing a turn-in only needs a short
-- pass over viable crafts, without querying the recipe catalogue again.
local function SmithingRoute(profession, options, goals)
    local choice, goal
    for _, candidate in ipairs(options.ranked) do
        if candidate.tier < (choice or options.normal).tier then break end
        local wanted = goals[candidate.entry.spellID]
        local eligible = not options.normal.utilityException or candidate.orange or candidate == options.normal
        if eligible and wanted and (candidate.learned or candidate.easy
            or (candidate.acquisition and candidate.acquisition.kind == "owned")) then
            if not goal or (wanted.active and not goal.active) then
                choice, goal = candidate, wanted
                if goal.active then break end
            end
        end
    end
    local route = { smithingOptions=options, quest=goal }
    for key, value in pairs(choice or options.normal) do route[key] = value end
    if not goal then return RefreshCandidateInventory(route) end

    -- A quest needs a fixed quantity, even if it takes more crafts to
    -- reach the next unlock. Never promise a target for a chance skill-up.
    local rank = profession.rank
    local stop = choice.orange and choice.entry.yellowAt or choice.entry.greyAt
    route.expectedCrafts = math.min(goal.crafts, math.min(stop, profession.maxRank) - rank)
    route.estimated = false
    route.optionalTarget, route.optionalCrafts = nil, nil
    route.target = choice.orange and (rank + route.expectedCrafts) or nil
    if goal.reagents ~= choice.entry.reagents then
        route.entry = {}
        for key, value in pairs(choice.entry) do route.entry[key] = value end
        route.entry.reagents = goal.reagents
    end
    RefreshCandidateInventory(route)
    route.materials.routeCrafts = route.expectedCrafts
    return route
end

function ns.PrepareProfessionRouteCandidate(profession, mapID, reuseSelected, goals)
    if not goals then return SelectProfessionRoute(profession, mapID, reuseSelected) end
    local selections = stagedRouteByProfession or selectedRouteByProfession
    local key = tostring(profession.skillLineID)
    local previous = reuseSelected and selections[key]
    local options = previous and previous.smithingOptions
    local overtimeRank = OvertimeRank()
    if not options or options.rank ~= profession.rank or options.cap ~= profession.maxRank
        or previous.overtimeRank ~= overtimeRank then
        local normal, ranked = PickCandidate(profession, mapID, overtimeRank)
        if not normal then
            selections[key] = nil
            return nil
        end
        options = { normal=normal, ranked=ranked, rank=profession.rank, cap=profession.maxRank }
    end
    selections[key] = SmithingRoute(profession, options, goals)
    return selections[key]
end

function ns.GetSelectedProfessionRouteCandidate(skillLineID)
    local routeSelections = stagedRouteByProfession or selectedRouteByProfession
    return routeSelections[tostring(skillLineID)]
end

local function RouteInventorySignature(routes)
    local values = {}
    for skillLineID, candidate in pairs(routes or {}) do
        local reagents, seen = {}, {}
        if candidate.rodID then
            values[#values + 1] = "rod:" .. CarriedRodRank()
        end
        for _, reagent in ipairs(candidate.entry and candidate.entry.reagents or {}) do
            local itemID = tonumber(reagent.itemID)
            if itemID and not seen[itemID] then
                seen[itemID] = true
                reagents[#reagents + 1] = itemID
            end
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
        for _, tracked in pairs(candidate.gatheringTrackedItems or {}) do
            for itemID in pairs(tracked) do
                itemID = tonumber(itemID)
                if itemID and not seen[itemID] then
                    seen[itemID] = true
                    reagents[#reagents + 1] = itemID
                end
                if ns.YieldForBudget then ns.YieldForBudget() end
            end
        end
        ns.BudgetedSort(reagents, function(a, b) return a < b end)
        for _, itemID in ipairs(reagents) do
            values[#values + 1] = string.format("%s:%d:%d", tostring(skillLineID), itemID, ItemCount(itemID))
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    ns.BudgetedSort(values, function(a, b) return a < b end)
    return table.concat(values, ";")
end

function ns.GetProfessionRouteInventorySignature()
    return RouteInventorySignature(selectedRouteByProfession)
end

function ns.GetCommittedProfessionRouteInventorySignature()
    return committedRouteInventorySignature
end

function ns.ResetProfessionRouteSelections()
    local target = stagedRouteByProfession or selectedRouteByProfession
    wipe(target)
end

function ns.BeginProfessionRouteBuild(reuseSelected)
    stagedRouteByProfession = {}
    -- One character trait read for the entire set of crafting and gathering
    -- plans, even when work is spread across multiple game frames.
    stagedOvertimeRank = ns.GetWorkingOvertimeRank and ns.GetWorkingOvertimeRank() or 0
    stagedRouteInventorySignature = nil
    if reuseSelected then
        for key, candidate in pairs(selectedRouteByProfession) do
            stagedRouteByProfession[key] = candidate
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
    end
end

function ns.FinalizeProfessionRouteBuild()
    stagedRouteInventorySignature = RouteInventorySignature(stagedRouteByProfession or {})
end

function ns.CommitProfessionRouteBuild()
    if not stagedRouteByProfession then return end
    selectedRouteByProfession = stagedRouteByProfession
    committedRouteInventorySignature = stagedRouteInventorySignature
        or RouteInventorySignature(selectedRouteByProfession)
    stagedRouteByProfession = nil
    stagedOvertimeRank = nil
    stagedRouteInventorySignature = nil
end

function ns.DiscardProfessionRouteBuild()
    stagedRouteByProfession = nil
    stagedOvertimeRank = nil
    stagedRouteInventorySignature = nil
end

local function RouteExpansionKey(profession)
    return string.format("%s:%s:route-materials",
        tostring(ns.CharacterKey()), tostring(profession.skillLineID))
end

local function RouteMaterialsExpanded(profession)
    local source = ns.Get("professionRecipeCatalogExpandedByCharacter")
    return type(source) == "table" and source[RouteExpansionKey(profession)] == true
end

local function ToggleRouteMaterials(profession)
    local source = ns.Get("professionRecipeCatalogExpandedByCharacter")
    local copy = {}
    if type(source) == "table" then
        for key, value in pairs(source) do copy[key] = value end
    end
    local key = RouteExpansionKey(profession)
    copy[key] = not (copy[key] == true)
    ns.Set("professionRecipeCatalogExpandedByCharacter", copy, true)
    if ns.RequestPresentationRefresh then
        ns.RequestPresentationRefresh("profession route materials")
    elseif ns.RequestRefresh then
        ns.RequestRefresh(false, "profession route materials")
    end
end

local function RouteMaterials(candidate)
    local materials = {}
    for _, reagent in ipairs(candidate.entry.reagents or {}) do
        local required = (tonumber(reagent.quantity) or 0) * candidate.expectedCrafts
        local have = ItemCount(reagent.itemID)
        materials[#materials + 1] = {
            itemID = reagent.itemID,
            name = ItemName(reagent.itemID),
            required = required,
            optional = candidate.optionalCrafts and reagent.quantity * candidate.optionalCrafts,
            need = math.max(0, required - have),
            have = have,
        }
    end
    return materials
end

local function ItemTradeClassification(itemID)
    if C_Item and C_Item.GetItemInfoInstant then
        local ok, _, _, _, _, _, classID, subClassID = pcall(C_Item.GetItemInfoInstant, itemID)
        if ok then return tonumber(classID), tonumber(subClassID) end
    end
    if GetItemInfo then
        local result = { pcall(GetItemInfo, itemID) }
        if result[1] then return tonumber(result[13]), tonumber(result[14]) end
    end
end

local function RawGatheringMaterial(gatheringSkillLineID, itemID)
    if gatheringSkillLineID == 186 then
        local source = ns.GetMiningMaterialSource and ns.GetMiningMaterialSource(itemID)
        return source and (source.action == "mine" or source.action == "gather") or false
    end
    if gatheringSkillLineID == 356 then return ns.IsFishingMaterial(itemID) end

    local classID, subClassID = ItemTradeClassification(itemID)
    if classID ~= TRADE_GOODS_CLASS then return false end
    if gatheringSkillLineID == 182 then return subClassID == TRADE_GOODS_HERB end
    if gatheringSkillLineID == 393 and subClassID == TRADE_GOODS_LEATHER then
        local name = ItemName(itemID):lower()
        return not name:find("^cured ")
            and (name:find("leather", 1, true) or name:find("hide", 1, true)
                or name:find("scale", 1, true) or name:find("scrap", 1, true)) ~= nil
    end
    return false
end

local producerCatalogCache = {}

local function ProducerCatalog(skillLineID)
    skillLineID = tonumber(skillLineID)
    if producerCatalogCache[skillLineID] then return producerCatalogCache[skillLineID] end
    local result = {}
    for _, entry in ipairs(ns.GetRecipeCatalogForProfession(skillLineID) or {}) do
        if #(entry.reagents or {}) > 0 then
            local list = result[entry.productID]
            if not list then list = {}; result[entry.productID] = list end
            list[#list + 1] = entry
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    producerCatalogCache[skillLineID] = result
    return result
end

local function KnownProducerResolver(consumer, gatherer)
    local states = {}
    for _, profession in ipairs({ consumer, gatherer }) do
        states[#states + 1] = {
            profession = profession,
            learned = LearnedMap(profession),
            training = TrainingBySpell(profession.skillLineID),
            catalog = ProducerCatalog(profession.skillLineID),
        }
    end
    return function(itemID)
        local best, bestOutput
        for _, state in ipairs(states) do
            for _, entry in ipairs(state.catalog[itemID] or {}) do
                local fact = state.training[entry.spellID]
                local known = state.learned[entry.spellID] == true or SpellKnown(entry.spellID)
                    or (fact and fact.auto == true
                        and fact.learnAt <= (tonumber(state.profession.rank) or 0))
                local output = math.max(1, tonumber(entry.minimum) or 1)
                if known and (not bestOutput or output > bestOutput) then
                    best, bestOutput = { entry = entry, profession = state.profession }, output
                end
            end
        end
        return best
    end
end

local function GatheringTargets(candidate, consumer, gatherer)
    local ProducerForItem = KnownProducerResolver(consumer, gatherer)
    local inventory, targets, targetByItem, trackedItems = {}, {}, {}, {}
    local stock = {}

    local function MissingAfterInventory(itemID, required)
        trackedItems[itemID] = true
        local available = inventory[itemID]
        if available == nil then
            stock[itemID] = stock[itemID] or ItemCount(itemID)
            available = stock[itemID]
        end
        local used = math.min(available, required)
        inventory[itemID] = available - used
        return required - used
    end

    local function Expand(itemID, required, depth, path)
        if required <= 0 or depth > 8 then return end
        local missing = MissingAfterInventory(itemID, required)
        if missing <= 0 then return end

        if RawGatheringMaterial(gatherer.skillLineID, itemID) then
            local target = targetByItem[itemID]
            if not target then
                target = { itemID = itemID, name = ItemName(itemID), need = 0 }
                targetByItem[itemID] = target
                targets[#targets + 1] = target
            end
            target.need = target.need + missing
            return
        end

        local producer = ProducerForItem(itemID)
        if not producer or path[itemID] then return end
        local entry = producer.entry
        local output = math.max(1, tonumber(entry.minimum) or 1)
        local crafts = math.ceil(missing / output)
        path[itemID] = true
        for _, reagent in ipairs(entry.reagents or {}) do
            Expand(reagent.itemID, crafts * math.max(1, tonumber(reagent.quantity) or 1), depth + 1, path)
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
        path[itemID] = nil
    end

    local function ExpandBatch(crafts)
        for _, reagent in ipairs(candidate.entry.reagents) do
            Expand(reagent.itemID, math.max(1, reagent.quantity) * crafts, 0, {})
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
    end
    ExpandBatch(candidate.expectedCrafts)
    if candidate.optionalCrafts and #targets > 0 then
        local main = targets
        inventory, targets, targetByItem = {}, {}, {}
        ExpandBatch(candidate.optionalCrafts)
        for _, item in ipairs(main) do
            local extra = targetByItem[item.itemID]
            if extra then item.optional = extra.need end
        end
        targets = main
    end
    ns.BudgetedSort(targets, function(a, b)
        if a.need ~= b.need then return a.need > b.need end
        return a.name < b.name
    end)
    return targets, trackedItems
end

local function GatheringExpansionKey(gatherer, consumer)
    return string.format("%s:%s:gathering-route:%s", tostring(ns.CharacterKey()),
        tostring(gatherer.skillLineID), tostring(consumer.skillLineID))
end

local function GatheringRouteExpanded(gatherer, consumer)
    local source = ns.Get("professionRecipeCatalogExpandedByCharacter")
    return type(source) == "table" and source[GatheringExpansionKey(gatherer, consumer)] == true
end

local function ToggleGatheringRoute(gatherer, consumer)
    local source = ns.Get("professionRecipeCatalogExpandedByCharacter")
    local copy = {}
    if type(source) == "table" then
        for key, value in pairs(source) do copy[key] = value end
    end
    local key = GatheringExpansionKey(gatherer, consumer)
    copy[key] = not (copy[key] == true)
    ns.Set("professionRecipeCatalogExpandedByCharacter", copy, true)
    if ns.RequestPresentationRefresh then
        ns.RequestPresentationRefresh("profession gathering route")
    elseif ns.RequestRefresh then
        ns.RequestRefresh(false, "profession gathering route")
    end
end

local function FishingDirections(material, mapID, skill)
    local spot = ns.GetFishingMaterialSpot(material.itemID, mapID, skill)
    if not spot then return end
    local place = spot.water .. ", " .. spot.zone
    local where = spot.school and ("Look for schools at " .. place) or ("Fish in open water at " .. place)
    local detail = place
    if spot.x and spot.y then
        detail = string.format("%s (%.1f, %.1f)", place, spot.x, spot.y)
        material.pin = function()
            ns.ActivateMapPin(spot.mapID, spot.x, spot.y, material.name .. " • " .. place,
                ns.Get("questPlaceMapPinsDirectly"))
        end
    end
    material.detail = detail
    material.place = place
    local hint = string.format("%d Fishing recommended.", spot.target)
    if spot.minimum and skill < spot.minimum then
        hint = string.format("Reach %d Fishing to cast here • %d recommended.", spot.minimum, spot.target)
    end
    return string.format("%s\n%s. %s", material.name, where, hint)
end

local function GatheringTargetSummary(targets, estimate)
    local parts = {}
    for index = 1, math.min(3, #targets) do
        parts[#parts + 1] = string.format("%s%dx %s", estimate and "~" or "", targets[index].need, targets[index].name)
    end
    if #targets > 3 then parts[#parts + 1] = string.format("+%d more", #targets - 3) end
    if #targets == 1 and targets[1].place then parts[#parts + 1] = targets[1].place end
    return table.concat(parts, " • ")
end

function ns.AddProfessionGatheringRouteRows(rows, gatherer, professions, mapID)
    local consumers = GATHERING_CONSUMERS[tonumber(gatherer.skillLineID)]
    if not consumers then return false end
    local added = false
    for _, consumer in ipairs(professions or {}) do
        if consumers[tonumber(consumer.skillLineID)] then
            local candidate = ns.GetSelectedProfessionRouteCandidate(consumer.skillLineID)
            local targets, trackedItems = {}, {}
            if candidate then targets, trackedItems = GatheringTargets(candidate, consumer, gatherer) end
            if candidate then
                candidate.gatheringTrackedItems = candidate.gatheringTrackedItems or {}
                candidate.gatheringTrackedItems[tostring(gatherer.skillLineID)] = trackedItems
            end
            if #targets > 0 then
                local recipeName = SpellName(candidate.entry.spellID, candidate.entry.productID)
                local crafts = math.max(1, tonumber(candidate.expectedCrafts) or 1)
                local targetSkill = tonumber(candidate.target) or tonumber(consumer.rank) or 0
                local fishing = tonumber(gatherer.skillLineID) == 356
                local directions = {}
                if fishing then
                    local skill = (tonumber(gatherer.rank) or 0) + (tonumber(gatherer.rankBonus) or 0)
                    for _, material in ipairs(targets) do
                        directions[#directions + 1] = FishingDirections(material, mapID, skill)
                    end
                end
                local function ExpandedNow() return GatheringRouteExpanded(gatherer, consumer) end
                rows[#rows + 1] = {
                    key = string.format("profession-gathering-route-%s-%s",
                        tostring(gatherer.skillLineID), tostring(consumer.skillLineID)),
                    label = function()
                        return string.format("%s Gather for %s", ExpandedNow() and "−" or "+", consumer.name)
                    end,
                    detail = GatheringTargetSummary(targets, candidate.estimated),
                    tooltip = candidate.quest and string.format("Craft %dx %s for %s.",
                        crafts, PluralCraftName(recipeName, crafts), candidate.quest.name)
                        or #directions > 0 and (table.concat(directions, "\n\n")
                        .. string.format("\n\nCook %dx %s to reach %d %s.", crafts, recipeName, targetSkill, consumer.name))
                        or string.format(
                        "Gather these materials, then craft about %d %s to work toward %d %s. Counts account for matching materials already in your bags.",
                        crafts, PluralCraftName(recipeName, crafts), targetSkill, consumer.name),
                    state = "info",
                    icon = ItemIcon(targets[1].itemID) or gatherer.icon,
                    onClick = function() ToggleGatheringRoute(gatherer, consumer) end,
                    clickHint = function()
                        return ExpandedNow() and "Click to collapse gathering materials."
                            or "Click to expand gathering materials."
                    end,
                    disclosure = true,
                    expanded = ExpandedNow,
                }
                for index = 1, #targets do
                    local material = targets[index]
                    rows[#rows + 1] = {
                        key = string.format("profession-gathering-material-%s-%s-%s",
                            tostring(gatherer.skillLineID), tostring(consumer.skillLineID), tostring(material.itemID)),
                        label = string.format("%s %s%dx %s", fishing and "Catch" or "Gather",
                            candidate.estimated and "~" or "", material.need, material.name),
                        detail = material.detail or string.format("For %s's %s skill-up route.", consumer.name, recipeName),
                        sourceText = material.optional and string.format("If continuing to %d • Gather ~%d total",
                            candidate.optionalTarget, material.optional),
                        onClick = material.pin,
                        tooltipFunc = ItemTooltip(material.itemID),
                        state = "info",
                        icon = ItemIcon(material.itemID),
                        indentLevel = 1,
                        visible = ExpandedNow,
                    }
                end
                added = true
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return added
end

PluralCraftName = function(name, count)
    if count == 1 then return name end
    if name:match("^Bolt of ") then return (name:gsub("^Bolt of ", "Bolts of ")) end
    local lower = name:lower()
    if lower:sub(-4) == "fish" or lower:sub(-1) == "s" then return name end
    if lower:match("[^aeiou]y$") then return name:sub(1, -2) .. "ies" end
    local ending = lower:sub(-2)
    if ending == "ch" or ending == "sh" or lower:sub(-1) == "x" or lower:sub(-1) == "z" then
        return name .. "es"
    end
    return name .. "s"
end

local function RecipeLearnText(candidate, profession, recipeName, mapID)
    local fact = candidate.training
    local source = fact and fact.source or ""
    if source:find("trainer", 1, true) then
        local actualCost = ns.GetProfessionTrainerPrice
            and ns.GetProfessionTrainerPrice(profession.skillLineID, recipeName, fact.cost)
        local price = ""
        if actualCost ~= nil then
            price = actualCost > 0 and (" for " .. FormatMoney(actualCost)) or ""
        elseif fact.cost > 0 then
            price = " (base price " .. FormatMoney(fact.cost) .. ")"
        end
        return "Learn it from a profession trainer" .. price
    end
    local acquisition = ns.GetRecipeAcquisitionFact and ns.GetRecipeAcquisitionFact(candidate.entry, mapID)
    if acquisition then
        if acquisition.kind == "owned" then
            return "Use the recipe in your " .. tostring(acquisition.inventoryLocation or "inventory")
        end
        if type(acquisition.detail) == "string" and acquisition.detail ~= "" then
            return acquisition.detail
        end
    end
    if source == "vendor" then return "Buy its recipe from a vendor" end
    if source == "drop" then return "Find its recipe as a creature drop" end
    if source == "quest" then return "Earn its recipe from a quest" end
    return "Learn the recipe before continuing"
end

local function RouteIcon(entry, profession)
    if not entry.enchantName then return ItemIcon(entry.productID) end
    if entry.icon then return entry.icon end
    if C_Spell and C_Spell.GetSpellTexture then
        local ok, icon = pcall(C_Spell.GetSpellTexture, entry.spellID)
        if ok and icon then return icon end
    end
    return profession.icon
end

-- Keep small bonuses visible, e.g. 2.5% to 2.6% for the last green point.
local function ChancePercent(chance)
    return string.format("%.3g%%", chance * 100)
end

function ns.AddProfessionRouteRow(rows, profession, _professions, mapID, _zoneName, reuseSelected)
    local candidate = SelectProfessionRoute(profession, mapID, reuseSelected)
    if not candidate then return false end

    local enchant = candidate.entry.enchantName
    local recipeName = SpellName(candidate.entry.spellID, candidate.entry.productID, enchant)
    local chance = candidate.chance
    local percent = ChancePercent(chance)
    local chanceText = percent .. " estimated skill-up chance"
    local crafts = candidate.expectedCrafts
    local craftName = enchant and recipeName or PluralCraftName(recipeName, crafts)
    local estimate = candidate.estimated
    local label = string.format("%s%s%dx %s", enchant and "" or "Craft ", estimate and "~" or "", crafts, craftName)
    if candidate.target then label = label .. " to reach " .. candidate.target end
    if not candidate.learned then label = "Learn " .. recipeName .. " first" end
    local materials = RouteMaterials(candidate)
    local missingCount = 0
    for index = 1, #materials do
        if materials[index].need > 0 then missingCount = missingCount + 1 end
    end
    local tooltip = string.format("At %d %s, each %s has a %s.",
        profession.rank, profession.name, recipeName, chanceText:lower())
    if enchant then
        tooltip = string.format("Apply %s %s%d time%s to reach %d Enchanting.\n%s.",
            recipeName, estimate and "about " or "", crafts, crafts == 1 and "" or "s", candidate.target, chanceText)
    elseif not candidate.quest then
        tooltip = tooltip .. string.format(" About %d craft%s should reach %d.",
            crafts, crafts == 1 and "" or "s", candidate.target)
    end
    local detail = string.format("%s • %d ingredient%s",
        chanceText, #materials, #materials == 1 and "" or "s")
    if estimate then
        detail = percent .. " skill-up chance now"
        if profession.rank < candidate.entry.yellowAt then
            detail = detail .. " • Turns yellow at " .. candidate.entry.yellowAt
        end
        tooltip = tooltip .. "\nSkill-ups become less frequent as you go. You may need more or fewer materials."
    end
    local state = missingCount > 0 and "warning" or "ready"
    local learnText
    if not candidate.learned then
        learnText = RecipeLearnText(candidate, profession, recipeName, mapID)
        if enchant then
            detail = string.format("%s • %s%d cast%s to reach %d", learnText,
                estimate and "~" or "", crafts, crafts == 1 and "" or "s", candidate.target)
        else
            detail = candidate.quest and learnText or string.format("%s. Craft %s%d to reach %d.",
                learnText, estimate and "about " or "", crafts, candidate.target)
        end
        tooltip = detail .. "\n" .. tooltip
        state = "warning"
    end
    local sourceText
    if candidate.quest then
        sourceText = string.format("Craft %d for %s", crafts, candidate.quest.name)
        tooltip = sourceText .. ".\n" .. tooltip
        if candidate.learned then
            detail = chanceText .. " • " .. candidate.quest.name
            sourceText = nil
        end
    elseif candidate.optionalTarget then
        sourceText = string.format("Turns green at %d • ~%d %s total if continuing to %d",
            candidate.target, candidate.optionalCrafts, enchant and "casts" or "crafts", candidate.optionalTarget)
        tooltip = tooltip .. "\n" .. sourceText
    elseif candidate.tier == 3 and not candidate.utilityException then
        if not enchant or candidate.learned then label = recipeName .. " is green" end
        sourceText = learnText
        detail = string.format("%s skill-up chance now • ~%d %s to reach %d",
            percent, crafts, enchant and "casts" or "crafts", candidate.target)
    end
    local base = BaseChanceAt(candidate.entry, profession.rank)
    if chance > base then
        tooltip = tooltip .. string.format("\nWorking Overtime (%d/5) • %s → %s",
            candidate.overtimeRank, ChancePercent(base), percent)
    end
    if candidate.missingRod then
        state = "warning"
        local required = "Requires " .. ItemName(candidate.rodID)
        tooltip = tooltip .. "\n" .. required .. " or better."
        sourceText = sourceText or required
    end

    local function ExpandedNow() return RouteMaterialsExpanded(profession) end
    rows[#rows + 1] = {
        key = "profession-route-" .. tostring(profession.skillLineID),
        label = function()
            return string.format("%s %s", ExpandedNow() and "−" or "+", label)
        end,
        detail = detail,
        sourceText = sourceText,
        tooltip = tooltip,
        spellID = candidate.entry.spellID,
        state = state,
        icon = RouteIcon(candidate.entry, profession) or profession.icon,
        onClick = function() ToggleRouteMaterials(profession) end,
        clickHint = function()
            return ExpandedNow() and "Click to collapse crafting materials."
                or "Click to expand crafting materials."
        end,
        disclosure = true,
        expanded = ExpandedNow,
    }
    if candidate.learned and ns.AddCraftRecipeShortcut then
        ns.AddCraftRecipeShortcut(rows[#rows], profession.skillLineID, candidate.entry.spellID)
    end
    if candidate.missingRod then
        local rod = candidate.rodID
        rows[#rows + 1] = {
            key = "profession-route-tool-333-" .. rod,
            label = ItemName(rod),
            detail = "Bring one • Reusable enchanting tool",
            tooltipFunc = ItemTooltip(rod),
            state = "warning", icon = ItemIcon(rod),
            indentLevel = 1, visible = ExpandedNow,
        }
    end
    for index = 1, #materials do
        local material = materials[index]
        rows[#rows + 1] = {
            key = string.format("profession-route-material-%s-%s",
                tostring(profession.skillLineID), tostring(material.itemID)),
            label = string.format("%s%dx %s", estimate and "~" or "", material.required, material.name),
            detail = material.need > 0
                and string.format("%d in bags • %d more needed", material.have, material.need)
                or string.format("%d in bags • ready", material.have),
            sourceText = material.optional and string.format("If continuing to %d • ~%d total • %d short",
                candidate.optionalTarget, material.optional, math.max(0, material.optional - material.have)),
            tooltipFunc = ItemTooltip(material.itemID),
            state = material.need > 0 and "warning" or "ready",
            icon = ItemIcon(material.itemID),
            indentLevel = 1,
            visible = ExpandedNow,
        }
    end
    return true
end
