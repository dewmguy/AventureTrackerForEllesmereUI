-------------------------------------------------------------------------------
-- Adventure Tracker: build-stamped recipe catalogue and acquisition overlay.
-------------------------------------------------------------------------------
local _, ns = ...

local PROFESSION_INDEX = {
    [171] = 1,  -- Alchemy
    [164] = 2,  -- Blacksmithing
    [185] = 3,  -- Cooking
    [333] = 4,  -- Enchanting
    [202] = 5,  -- Engineering
    [129] = 6,  -- First Aid
    [165] = 7,  -- Leatherworking
    [186] = 8,  -- Mining
    [197] = 9,  -- Tailoring
    [182] = 10, -- Herbalism
    [393] = 11, -- Skinning
    [356] = 12, -- Fishing
}
local MERCHANT_FAVOR_CURRENCY_ID = 3402
local RECIPE_ICON = 134939
local EVENT_VENDOR_RECIPE_SPELLS = {
    [21143] = "Feast of Winter Veil", -- Gingerbread Cookie
    [21144] = "Feast of Winter Veil", -- Egg Nog
}
local RECIPE_CLASS_ELIGIBILITY = {
    [9513] = { ROGUE = true, DRUID = true }, -- Thistle Tea
}
-- Season of Discovery teaching items with unconfirmed Forever sources.
-- Key by item so other plans from the same vendor remain available.
local UNCONFIRMED_RECIPE_ITEMS = {
    [215384] = true, -- Plans: Low-Background Truesilver Plates (wowhead.com/forever/item=215384)
}
local catalogByProfession, catalogBySpell
local recipeItemsBySpell
local sourceIndexState
local RecipeSource
local areaNameCache = {}
local areaMapIDCache = {}
local dungeonAreaSetCache
local vendorLocationCache = {}
local recipeItemLookup
local recipeItemsByBag = {}
local dirtyRecipeBags = {}
local recipeBagsInitialized = false
local productMetadataCache = {}
local productMetadataPending = {}
local AreaName

local function Materialize(value)
    if type(value) == "table" then return value end
    if type(value) ~= "string" or type(loadstring) ~= "function" then return nil end
    local chunk = loadstring(value)
    if type(chunk) ~= "function" then return nil end
    local ok, result = pcall(chunk)
    return ok and type(result) == "table" and result or nil
end

local function ItemCount(itemID, includeBank)
    local api = C_Item and C_Item.GetItemCount or _G.GetItemCount
    if type(api) ~= "function" then return 0 end
    local ok, count = pcall(api, itemID, includeBank == true)
    return ok and tonumber(count) or 0
end

local function RecipeItemLookup()
    if recipeItemLookup then return recipeItemLookup end
    recipeItemLookup = {}
    -- Rank books have no crafted output, so the generated recipe index omits them.
    for _, itemID in pairs(ns.ProfessionTrainingData and ns.ProfessionTrainingData.rankBooks or {}) do
        recipeItemLookup[itemID] = true
    end
    local generated = ns.RecipeSourceIndexData and ns.RecipeSourceIndexData.recipeItems
    for _, itemIDs in pairs(type(generated) == "table" and generated or {}) do
        if type(itemIDs) == "number" then
            recipeItemLookup[itemIDs] = true
        elseif type(itemIDs) == "table" then
            for index = 1, #itemIDs do
                local itemID = tonumber(itemIDs[index])
                if itemID then recipeItemLookup[itemID] = true end
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return recipeItemLookup
end

local function EquippedBagLimit()
    return tonumber(NUM_BAG_SLOTS) or tonumber(NUM_TOTAL_EQUIPPED_BAG_SLOTS) or 4
end

function ns.MarkRecipeInventoryBagDirty(bag)
    bag = tonumber(bag)
    if bag and bag >= 0 and bag <= EquippedBagLimit() then dirtyRecipeBags[bag] = true end
end

-- Reuse the dirty-bag pass for quest supplies. Include the previous contents
-- so a sale, final craft or bank deposit is detected even when a slot empties.
local itemsByBag, touchedItems = {}, nil
local function ScanRecipeBag(bag, lookup, getSlots, getItemID)
    local found, current = {}, {}
    touchedItems = touchedItems or {}
    for id in pairs(itemsByBag[bag] or {}) do touchedItems[id] = true end
    local ok, slots = pcall(getSlots, bag)
    slots = ok and tonumber(slots) or 0
    for slot = 1, slots do
        local itemOK, itemID = pcall(getItemID, bag, slot)
        itemID = itemOK and tonumber(itemID) or nil
        if itemID then
            current[itemID] = true
            touchedItems[itemID] = true
        end
        if itemID and lookup[itemID] then found[itemID] = true end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    recipeItemsByBag[bag] = found
    itemsByBag[bag] = current
    dirtyRecipeBags[bag] = nil
end

function ns.GetRecipeItemInventorySignature()
    touchedItems = nil
    local getSlots = C_Container and C_Container.GetContainerNumSlots or GetContainerNumSlots
    local getItemID = C_Container and C_Container.GetContainerItemID or GetContainerItemID
    if type(getSlots) ~= "function" or type(getItemID) ~= "function" then return "" end
    local lookup = RecipeItemLookup()
    if not recipeBagsInitialized then
        for bag = 0, EquippedBagLimit() do
            ScanRecipeBag(bag, lookup, getSlots, getItemID)
        end
        recipeBagsInitialized = true
    else
        for bag = 0, EquippedBagLimit() do
            if dirtyRecipeBags[bag] then ScanRecipeBag(bag, lookup, getSlots, getItemID) end
        end
    end
    local seen, values = {}, {}
    for _, itemIDs in pairs(recipeItemsByBag) do
        for itemID in pairs(itemIDs) do seen[itemID] = true end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    for itemID in pairs(seen) do values[#values + 1] = tostring(itemID) end
    ns.BudgetedSort(values, function(a, b) return a < b end)
    return table.concat(values, ";"), touchedItems
end

local function RecipeItemTooltip(itemID, clickHint)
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
        if clickHint then GameTooltip:AddLine(clickHint, 0.55, 0.82, 1, true) end
        GameTooltip:Show()
        return true
    end
end

local function ItemName(itemID)
    local data = ns.RecipeCatalogData
    local name = data and data.names and data.names[itemID]
    if name then return name end
    local api = C_Item and C_Item.GetItemInfo or GetItemInfo
    if type(api) == "function" then
        local ok, value = pcall(api, itemID)
        if ok and value then return value end
    end
    return "Item " .. tostring(itemID)
end

local function ItemIcon(itemID)
    if C_Item and C_Item.GetItemIconByID then
        local ok, value = pcall(C_Item.GetItemIconByID, itemID)
        if ok and value then return value end
    end
    if GetItemIcon then
        local ok, value = pcall(GetItemIcon, itemID)
        if ok and value then return value end
    end
    return RECIPE_ICON
end

local function MerchantFavorInfo()
    local api = C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo
    if type(api) == "function" then
        local ok, info = pcall(api, MERCHANT_FAVOR_CURRENCY_ID)
        if ok and type(info) == "table" then
            return math.max(0, tonumber(info.quantity) or 0), info.iconFileID
        end
    end
    if type(GetCurrencyInfo) == "function" then
        local ok, _, quantity, icon = pcall(GetCurrencyInfo, MERCHANT_FAVOR_CURRENCY_ID)
        if ok then return math.max(0, tonumber(quantity) or 0), icon end
    end
    return 0, nil
end

local function ItemRequiredLevel(itemID)
    local generated = ns.RecipeSourceIndexData and ns.RecipeSourceIndexData.requiredLevels
    if generated and generated[itemID] then return tonumber(generated[itemID]) end
    local api = C_Item and C_Item.GetItemInfo or GetItemInfo
    if type(api) ~= "function" then return nil end
    local result = { pcall(api, itemID) }
    if not result[1] then return nil end
    return tonumber(result[6])
end

local function DecodeRecipe(row, budgeted)
    local product, minimum, maximum, professionIndex, yellowAt, greyAt, spellID, reagents =
        row:match("^(%d+);(%d+);(%d+);(%d+);(%d+);(%d+);(%d+);(.+)$")
    product, professionIndex, yellowAt, greyAt, spellID =
        tonumber(product), tonumber(professionIndex), tonumber(yellowAt), tonumber(greyAt), tonumber(spellID)
    if product and professionIndex and spellID then
        local entry = {
            productID = product,
            minimum = tonumber(minimum) or 1,
            maximum = tonumber(maximum) or tonumber(minimum) or 1,
            professionIndex = professionIndex,
            yellowAt = yellowAt or 0,
            greyAt = greyAt or 0,
            spellID = spellID,
            reagents = {},
        }
        for itemID, quantity in reagents:gmatch("(%d+):(%d+)") do
            entry.reagents[#entry.reagents + 1] = {
                itemID = tonumber(itemID),
                quantity = tonumber(quantity),
            }
            if budgeted and ns.YieldForBudget then ns.YieldForBudget() end
        end
        return entry
    end
end

-- Quest hovers need only one product. Binary search the sorted rows without
-- triggering the full profession index. Ambiguous yields and recipes are skipped.
local products = {}
local function SingleRecipe(id)
    local catalog = ns.RecipeCatalogData
    if catalog.hidden and catalog.hidden[id] then return nil end
    local rows = catalog.recipes
    local lo, hi = 1, #rows
    while lo <= hi do
        local mid = math.floor((lo + hi) / 2)
        local product = tonumber(rows[mid]:match("^(%d+);"))
        if not product then return nil end
        if product < id then
            lo = mid + 1
        elseif product > id then
            hi = mid - 1
        else
            local prefix = id .. ";"
            if (rows[mid-1] or ""):sub(1, #prefix) == prefix
                or (rows[mid+1] or ""):sub(1, #prefix) == prefix then return nil end
            local entry = DecodeRecipe(rows[mid], false)
            if entry and entry.minimum > 0 and entry.minimum == entry.maximum then return entry end
            return nil
        end
    end
end

function ns.GetSingleProductRecipe(id, skill)
    if products[id] == nil then products[id] = SingleRecipe(id) or false end
    local entry = products[id]
    if entry and entry.professionIndex == PROFESSION_INDEX[skill] then return entry end
end

local function ParseCatalog()
    if catalogByProfession then return catalogByProfession end
    -- Parsing can yield between rows. Publish both indexes together so a
    -- concurrent recipe-learn event never sees a half-built catalogue.
    local byProfession, bySpell = {}, {}
    local data = ns.RecipeCatalogData
    for index = 1, #(data and data.recipes or {}) do
        if catalogByProfession then return catalogByProfession end
        local entry = DecodeRecipe(data.recipes[index], true)
        if entry then
            local professionIndex = entry.professionIndex
            local list = byProfession[professionIndex]
            if not list then list = {}; byProfession[professionIndex] = list end
            list[#list + 1] = entry
            bySpell[entry.spellID] = entry
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    catalogByProfession, catalogBySpell = byProfession, bySpell
    return catalogByProfession
end

function ns.GetRecipeCatalogForProfession(skillLineID)
    return ParseCatalog()[PROFESSION_INDEX[tonumber(skillLineID)]] or {}
end

function ns.GetCatalogRecipeBySpell(skillLineID, spellID)
    ParseCatalog()
    local entry = catalogBySpell[tonumber(spellID)]
    if entry and entry.professionIndex == PROFESSION_INDEX[tonumber(skillLineID)] then
        return entry
    end
end

local function StartSourceIndex()
    if sourceIndexState then return sourceIndexState end
    if ns.Get("showProfessionAttainableRecipes") ~= true then return "disabled" end
    local generated = ns.RecipeSourceIndexData and ns.RecipeSourceIndexData.recipeItems
    if type(generated) ~= "table" then
        sourceIndexState = "unavailable"
        return sourceIndexState
    end
    local data = ns.QuestData
    local itemDB
    if data and type(data.GetEntities) == "function" then
        local _, _, resolvedItemDB = data.GetEntities()
        itemDB = resolvedItemDB
    end
    if not (itemDB and type(itemDB.GetAllIds) == "function") then
        sourceIndexState = "unavailable"
        return sourceIndexState
    end
    recipeItemsBySpell = generated
    sourceIndexState = "ready"
    return sourceIndexState
end

local function Names(entity, ids, limit)
    local values, seen = {}, {}
    if type(ids) == "table" then
        for _, id in pairs(ids) do
            local name = ns.QuestData.Value(entity, "name", tonumber(id))
            if name and not seen[name] then
                seen[name] = true
                values[#values + 1] = name
            end
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
    end
    ns.BudgetedSort(values, function(a, b) return a < b end)
    local total = #values
    while #values > (limit or 3) do
        values[#values] = nil
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    local text = table.concat(values, ", ")
    if total > #values then text = text .. string.format(" +%d more", total - #values) end
    return text, total
end

local function QuestRewardNames(questDB, ids, limit)
    local values, seen = {}, {}
    if type(ids) == "table" then
        for _, id in pairs(ids) do
            id = tonumber(id)
            local name = id and ns.QuestData.Value(questDB, "name", id)
            if name then
                local zoneName = AreaName(ns.QuestData.Value(questDB, "zoneOrSort", id))
                local value = zoneName and (name .. " in " .. zoneName) or name
                if not seen[value] then
                    seen[value] = true
                    values[#values + 1] = value
                end
            end
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
    end
    ns.BudgetedSort(values, function(a, b) return a < b end)
    local total = #values
    while #values > (limit or 2) do
        values[#values] = nil
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    local text = table.concat(values, ", ")
    if total > #values then text = text .. string.format(" +%d more", total - #values) end
    return text, total
end

local function FactionEligibleVendors(npcDB, ids)
    if type(ids) ~= "table" then return nil end
    local playerFaction = UnitFactionGroup and UnitFactionGroup("player")
    local factionCode = playerFaction == "Alliance" and "A"
        or playerFaction == "Horde" and "H" or nil
    if not factionCode then return ids end

    local eligible = {}
    for _, id in pairs(ids) do
        id = tonumber(id)
        local friendlyTo = id and ns.QuestData.Value(npcDB, "friendlyToFaction", id) or nil
        if friendlyTo == factionCode or friendlyTo == "AH" then
            eligible[#eligible + 1] = id
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return #eligible > 0 and eligible or nil
end

local function SpawnsHere(entity, id, areaID)
    if not areaID then return false end
    local spawns = ns.QuestData.Value(entity, "spawns", tonumber(id))
    if type(spawns) ~= "table" then return false end
    for zoneID in pairs(spawns) do
        if tonumber(zoneID) == tonumber(areaID) then return true end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return false
end

local function AnySpawnHere(entity, ids, areaID)
    if type(ids) ~= "table" then return false end
    for _, id in pairs(ids) do
        if SpawnsHere(entity, id, areaID) then return true end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return false
end

local function LocalSpawnIDs(entity, ids, areaID)
    if type(ids) ~= "table" or not areaID then return ids end
    local localIDs = {}
    for _, id in pairs(ids) do
        if SpawnsHere(entity, id, areaID) then localIDs[#localIDs + 1] = id end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return #localIDs > 0 and localIDs or ids
end

AreaName = function(areaID)
    areaID = tonumber(areaID)
    if not areaID then return nil end
    local cached = areaNameCache[areaID]
    if cached ~= nil then return cached or nil end

    local library = _G.LibQuestieDB
    if not (library and library.Support and type(library.Support.Get) == "function") then
        areaNameCache[areaID] = false
        return nil
    end
    local ok, zones = pcall(library.Support.Get, "ZoneDB")
    if not ok or type(zones) ~= "table" then
        areaNameCache[areaID] = false
        return nil
    end
    local private = type(zones.private) == "table" and zones.private or {}

    local dungeons = Materialize(zones.dungeons or private.dungeons)
    local dungeon = dungeons and dungeons[areaID]
    if not dungeon and type(dungeons) == "table" then
        for _, entry in pairs(dungeons) do
            for _, alternativeID in ipairs(type(entry) == "table" and entry[2] or {}) do
                if tonumber(alternativeID) == areaID then dungeon = entry break end
            end
            if dungeon then break end
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
    end
    if type(dungeon) == "table" and type(dungeon[1]) == "string" then
        areaNameCache[areaID] = dungeon[1]
        return dungeon[1]
    end

    local reverse = Materialize(zones.areaIdToUiMapId or private.areaIdToUiMapId)
    local mapID = reverse and tonumber(reverse[areaID])
    local info = mapID and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
    local name = info and info.name or nil
    areaNameCache[areaID] = name or false
    return name
end

local function AreaMapID(areaID)
    areaID = tonumber(areaID)
    if not areaID then return nil end
    local cached = areaMapIDCache[areaID]
    if cached ~= nil then return cached or nil end

    local library = _G.LibQuestieDB
    if not (library and library.Support and type(library.Support.Get) == "function") then
        return nil
    end
    local ok, zones = pcall(library.Support.Get, "ZoneDB")
    if not ok or type(zones) ~= "table" then return nil end
    local private = type(zones.private) == "table" and zones.private or {}
    local reverse = Materialize(zones.areaIdToUiMapId or private.areaIdToUiMapId)
    local mapID = reverse and tonumber(reverse[areaID])
    areaMapIDCache[areaID] = mapID or false
    return mapID
end

local function SpawnZoneName(entity, ids, preferredAreaID)
    if AnySpawnHere(entity, ids, preferredAreaID) then return AreaName(preferredAreaID) end
    local names = {}
    for _, id in pairs(type(ids) == "table" and ids or {}) do
        local spawns = ns.QuestData.Value(entity, "spawns", tonumber(id))
        if type(spawns) == "table" then
            for areaID in pairs(spawns) do
                local name = AreaName(areaID)
                if name then names[name] = true end
                if ns.YieldForBudget then ns.YieldForBudget() end
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    local ordered = {}
    for name in pairs(names) do
        ordered[#ordered + 1] = name
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    ns.BudgetedSort(ordered, function(a, b) return a < b end)
    return ordered[1]
end

local function BetterVendorLocation(candidate, current)
    if not current then return true end
    if candidate.localSource ~= current.localSource then return candidate.localSource end
    if candidate.zoneName ~= current.zoneName then return candidate.zoneName < current.zoneName end
    if candidate.vendorName ~= current.vendorName then return candidate.vendorName < current.vendorName end
    if candidate.x ~= current.x then return candidate.x < current.x end
    return candidate.y < current.y
end

local function NpcVendorLocation(npcDB, npcID, preferredAreaID)
    npcID = tonumber(npcID)
    if not npcID then return nil end
    local cacheKey = string.format("%d:%s", npcID, tostring(preferredAreaID or 0))
    if vendorLocationCache[cacheKey] then return vendorLocationCache[cacheKey] end

    local vendorName = ns.QuestData.Value(npcDB, "name", npcID)
    local spawns = ns.QuestData.Value(npcDB, "spawns", npcID)
    if not vendorName or type(spawns) ~= "table" then return nil end

    local best
    for areaID, coordinates in pairs(spawns) do
        areaID = tonumber(areaID)
        local zoneName = areaID and AreaName(areaID)
        if zoneName and type(coordinates) == "table" then
            for _, coordinate in pairs(coordinates) do
                local x = type(coordinate) == "table" and tonumber(coordinate[1]) or nil
                local y = type(coordinate) == "table" and tonumber(coordinate[2]) or nil
                if x and y and x >= 0 and y >= 0 then
                    local candidate = {
                        vendorName = vendorName,
                        zoneName = zoneName,
                        coordinateText = string.format("%.1f, %.1f", x, y),
                        localSource = tonumber(areaID) == tonumber(preferredAreaID),
                        areaID = areaID,
                        x = x,
                        y = y,
                    }
                    if BetterVendorLocation(candidate, best) then best = candidate end
                end
                if ns.YieldForBudget then ns.YieldForBudget() end
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    if best then vendorLocationCache[cacheKey] = best end
    return best
end

local function PreferredVendorLocation(npcDB, ids, preferredAreaID)
    local best
    for _, npcID in pairs(type(ids) == "table" and ids or {}) do
        local candidate = NpcVendorLocation(npcDB, npcID, preferredAreaID)
        if candidate and BetterVendorLocation(candidate, best) then best = candidate end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return best
end

local function DungeonAreaSet()
    if dungeonAreaSetCache ~= nil then return dungeonAreaSetCache or nil end
    local library = _G.LibQuestieDB
    if not (library and library.Support and type(library.Support.Get) == "function") then
        dungeonAreaSetCache = false
        return nil
    end
    local ok, zones = pcall(library.Support.Get, "ZoneDB")
    if not ok or type(zones) ~= "table" then
        dungeonAreaSetCache = false
        return nil
    end
    local private = type(zones.private) == "table" and zones.private or {}
    local dungeons = Materialize(zones.dungeons or private.dungeons)
    local areas, count = {}, 0
    for areaID, entry in pairs(type(dungeons) == "table" and dungeons or {}) do
        areaID = tonumber(areaID)
        if areaID and not areas[areaID] then areas[areaID], count = true, count + 1 end
        local alternatives = type(entry) == "table" and entry[2] or nil
        for _, alternativeID in ipairs(type(alternatives) == "table" and alternatives or {}) do
            alternativeID = tonumber(alternativeID)
            if alternativeID and not areas[alternativeID] then
                areas[alternativeID], count = true, count + 1
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    dungeonAreaSetCache = count > 0 and areas or false
    return dungeonAreaSetCache or nil
end

local function BroadDropCategory(npcDB, ids)
    local dungeonAreas = DungeonAreaSet()
    if not dungeonAreas then return "Broad creature drop" end
    local hasDungeon, hasWorld, hasUnknown = false, false, false
    for _, id in pairs(type(ids) == "table" and ids or {}) do
        local spawns = ns.QuestData.Value(npcDB, "spawns", tonumber(id))
        if type(spawns) ~= "table" or not next(spawns) then
            hasUnknown = true
        else
            for areaID in pairs(spawns) do
                areaID = tonumber(areaID)
                if not areaID then
                    hasUnknown = true
                elseif dungeonAreas[areaID] then
                    hasDungeon = true
                else
                    hasWorld = true
                end
                if hasDungeon and hasWorld then return "World and dungeon drop" end
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    if hasDungeon and not hasUnknown then return "Dungeon-only drop" end
    if hasDungeon then return "Dungeon drop" end
    if hasWorld then return "World drop" end
    return "Broad creature drop"
end

local function ReasonableDrops(npcDB, ids)
    if type(ids) ~= "table" then return nil end
    local playerLevel = UnitLevel and UnitLevel("player") or 0
    local result = {}
    for _, id in pairs(ids) do
        id = tonumber(id)
        local minimum = id and tonumber(ns.QuestData.Value(npcDB, "minLevel", id)) or nil
        if id and (not minimum or minimum <= playerLevel + 7) then result[#result + 1] = id end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return #result > 0 and result or nil
end

local function BestSourceForItem(itemID, areaID, ignoreInventory)
    local questDB, npcDB, itemDB, objectDB = ns.QuestData.GetEntities()
    if not itemDB then return nil end
    local bagCount = not ignoreInventory and ItemCount(itemID) or 0
    local totalCount = not ignoreInventory and ItemCount(itemID, true) or 0
    if totalCount > 0 then
        local bankCount = math.max(0, totalCount - bagCount)
        local inventoryLocation = bagCount > 0 and bankCount > 0 and "bags and bank"
            or bagCount > 0 and "bags"
            or "bank"
        return {
            score = 140, localSource = true, itemID = itemID,
            detail = "", tooltip = "", inventoryLocation = inventoryLocation,
            bagCount = bagCount, bankCount = bankCount,
            kind = "owned",
        }
    end
    -- An actual copy in bags or bank takes precedence over a source filter.
    if UNCONFIRMED_RECIPE_ITEMS[itemID] then return nil end

    local best
    local function Consider(score, localSource, detail, kind, zoneName, names, note,
        vendorName, coordinateText, vendorAreaID, vendorX, vendorY)
        score = score + (localSource and 30 or 0)
        if not best or score > best.score then
            if zoneName then detail = detail .. " in " .. zoneName end
            best = {
                score = score, localSource = localSource, itemID = itemID,
                detail = detail,
                tooltip = detail .. "." .. (note and (" " .. note) or ""),
                kind = kind, zoneName = zoneName, names = names,
                vendorName = vendorName, coordinateText = coordinateText,
                vendorAreaID = vendorAreaID, vendorX = vendorX, vendorY = vendorY,
            }
        end
    end

    -- Never fall back to an obsolete vendor when the creature is too high level.
    local dropsByItem = ns.ProfessionTrainingData and ns.ProfessionTrainingData.dropSources
    local drop = dropsByItem and dropsByItem[itemID]
    if drop then
        if not ReasonableDrops(npcDB, { drop.npcID }) then return nil end
        local name = ns.QuestData.Value(npcDB, "name", drop.npcID) or drop.name
        local prefix = drop.chance and (drop.chance .. " drop from ") or "Drops from "
        Consider(90, areaID == drop.areaID, prefix .. name, "drop", AreaName(drop.areaID) or drop.zone, name)
        return best
    end

    local vendors = FactionEligibleVendors(npcDB, ns.QuestData.Value(itemDB, "vendors", itemID))
    local vendorNames, vendorCount = Names(npcDB, vendors, 3)
    if vendorCount > 0 then
        local localSource = AnySpawnHere(npcDB, vendors, areaID)
        local location = PreferredVendorLocation(npcDB, vendors, areaID)
        Consider(120, localSource, "Sold by " .. vendorNames,
            "vendor", location and location.zoneName or SpawnZoneName(npcDB, vendors, areaID),
            vendorNames, "Stock and price may vary.", location and location.vendorName,
            location and location.coordinateText, location and location.areaID,
            location and location.x, location and location.y)
    end

    local drops = ReasonableDrops(npcDB, ns.QuestData.Value(itemDB, "npcDrops", itemID))
    if type(drops) == "table" and #drops > 0 then
        local localSource = AnySpawnHere(npcDB, drops, areaID)
        if #drops > 6 then
            local category = BroadDropCategory(npcDB, drops)
            Consider(90, localSource, category, "drop", nil, nil,
                "This recipe is recorded from many enemies rather than a single named source.")
        else
            local namedDrops = LocalSpawnIDs(npcDB, drops, areaID)
            local dropNames, dropCount = Names(npcDB, namedDrops, 3)
            if dropCount > 0 then
                Consider(90, localSource, "Drops from " .. dropNames,
                    "drop", SpawnZoneName(npcDB, namedDrops, areaID), dropNames)
            end
        end
    end

    local objects = ns.QuestData.Value(itemDB, "objectDrops", itemID)
    local objectNames, objectCount = Names(objectDB, objects, 3)
    if objectCount > 0 then
        local localSource = AnySpawnHere(objectDB, objects, areaID)
        Consider(75, localSource, "Looted from " .. objectNames,
            "object", SpawnZoneName(objectDB, objects, areaID), objectNames)
    end

    local questRewards = ns.QuestData.Value(itemDB, "questRewards", itemID)
    if type(questRewards) == "table" then
        local available = {}
        for _, questID in pairs(questRewards) do
            questID = tonumber(questID)
            if questID and not ns.QuestData.IsComplete(questID) and not ns.QuestData.IsInLog(questID)
                and ns.QuestData.RequirementsMet(questDB, questID) then
                available[#available + 1] = questID
            end
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
        local questNames, questCount = QuestRewardNames(questDB, available, 2)
        if questCount > 0 then
            Consider(100, false, "Reward from " .. questNames,
                "quest", nil, questNames)
        end
    end
    return best
end

function ns.GetItemAcquisitionFact(itemID, mapID)
    if StartSourceIndex() ~= "ready" then return nil end
    local areaID = ns.ResolveQuestieAreaID and ns.ResolveQuestieAreaID(mapID)
    return BestSourceForItem(tonumber(itemID), areaID, true)
end

function ns.GetRecipeAcquisitionFact(entry, mapID)
    if StartSourceIndex() ~= "ready" then return nil end
    local areaID = ns.ResolveQuestieAreaID and ns.ResolveQuestieAreaID(mapID)
    return RecipeSource(entry, areaID)
end

RecipeSource = function(entry, areaID, skillReady)
    if sourceIndexState ~= "ready" then return nil end
    local itemIDs = recipeItemsBySpell[entry.spellID]
    if type(itemIDs) == "number" then itemIDs = { itemIDs } end
    local best
    for index = 1, #(itemIDs or {}) do
        local source = BestSourceForItem(itemIDs[index], areaID)
        if source and (not best
            or (source.kind == "owned" and best.kind ~= "owned")
            or (source.kind == best.kind and source.score > best.score)
            or (best.kind ~= "owned" and source.score > best.score)) then
            best = source
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    -- Keep an owned scroll first. Named teachers have their own group and
    -- must stay out of the general trainer list and its levelling shortcuts.
    local teachers = ns.ProfessionTrainingData and ns.ProfessionTrainingData.specialists
    local teacher = teachers and teachers[entry.spellID]
    if teacher and skillReady ~= false and not (best and best.kind == "owned")
        and (not teacher.faction or (UnitFactionGroup and UnitFactionGroup("player") == teacher.faction)) then
        return { kind = "specialist", teacher = teacher,
            detail = teacher.name .. " • " .. teacher.location .. " • " .. teacher.price }
    end
    return best
end

local function LearnedSpells(profession)
    local cache = ns.GetProfessionRecipeCache
        and ns.GetProfessionRecipeCache(profession.skillLineID, profession.name)
    if not cache or type(cache.recipes) ~= "table" then return nil, cache end
    local learned = {}
    for _, recipe in pairs(cache.recipes) do
        if recipe.recipeID then learned[tonumber(recipe.recipeID)] = true end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return learned, cache
end

local function RecipeIsKnown(spellID, learned)
    spellID = tonumber(spellID)
    if not spellID then return false end
    if learned and learned[spellID] then return true end
    -- The persistent profession snapshot is the fast path, but the spellbook
    -- remains authoritative when an older snapshot omitted a learned recipe.
    return ns.IsProfessionRecipeKnown and ns.IsProfessionRecipeKnown(spellID) == true
end

local function RecipeIsClassEligible(spellID)
    local eligibleClasses = RECIPE_CLASS_ELIGIBILITY[tonumber(spellID)]
    if not eligibleClasses then return true end
    local classToken
    if UnitClass then
        local _, token = UnitClass("player")
        classToken = token
    end
    return classToken and eligibleClasses[classToken] == true or false
end

local function ExpansionKey(profession, group)
    local key = tostring(ns.CharacterKey()) .. ":" .. tostring(profession.skillLineID)
    return group and (key .. ":" .. group) or key
end

local function Expanded(profession, group)
    local source = ns.Get("professionRecipeCatalogExpandedByCharacter")
    return type(source) == "table" and source[ExpansionKey(profession, group)] == true
end

local function ToggleExpanded(profession, group)
    local source = ns.Get("professionRecipeCatalogExpandedByCharacter")
    local copy = {}
    if type(source) == "table" then
        for key, value in pairs(source) do
            copy[key] = value
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
    end
    local key = ExpansionKey(profession, group)
    copy[key] = not (copy[key] == true)
    ns.Set("professionRecipeCatalogExpandedByCharacter", copy, true)
    if ns.RequestPresentationRefresh then
        ns.RequestPresentationRefresh("profession recipe expansion")
    elseif ns.RequestRefresh then
        ns.RequestRefresh(false, "profession recipe expansion")
    end
end

local function CrossProfessionSynergy(profession, professions)
    if not ns.Get("showProfessionSynergy") then return nil end
    -- ProfessionRoutes handles permanent, inventory-aware material synergies.
    -- Keep this cache-based implementation only as a compatibility fallback.
    if ns.GetProfessionRouteCandidate then return nil end
    local consumer = ns.GetProfessionRecipeCache
        and ns.GetProfessionRecipeCache(profession.skillLineID, profession.name)
    if not consumer or type(consumer.recipes) ~= "table" then return nil end
    local products = {}
    for index = 1, #professions do
        local producerProfession = professions[index]
        if producerProfession.skillLineID ~= profession.skillLineID then
            local cache = ns.GetProfessionRecipeCache(producerProfession.skillLineID, producerProfession.name)
            for _, recipe in pairs(cache and cache.recipes or {}) do
                if recipe.resultItemID then
                    products[recipe.resultItemID] = {
                        profession = producerProfession,
                        recipe = recipe,
                    }
                end
                if ns.YieldForBudget then ns.YieldForBudget() end
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    local best
    for _, recipe in pairs(consumer.recipes) do
        if (recipe.difficulty or 0) >= 2 then
            for _, reagent in ipairs(recipe.reagents or {}) do
                local producer = products[reagent.itemID]
                local missing = math.max(0, (reagent.quantity or 0) - ItemCount(reagent.itemID))
                if producer and missing > 0 then
                    local score = (recipe.difficulty or 0) * 100 + missing
                    if not best or score > best.score then
                        best = { score = score, consumer = recipe, producer = producer, reagent = reagent, missing = missing }
                    end
                end
                if ns.YieldForBudget then ns.YieldForBudget() end
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    if not best then return nil end
    local reagentName = ItemName(best.reagent.itemID)
    return {
        key = "cross-profession-" .. tostring(profession.skillLineID),
        label = "Synergy: Craft " .. reagentName,
        detail = string.format("Make %dx with %s (%s), then use it for %s.",
            best.missing, best.producer.profession.name, best.producer.recipe.name, best.consumer.name),
        tooltip = string.format("%s produces a reagent needed by the current %s skill-up recipe.",
            best.producer.profession.name, profession.name),
        state = "info",
        icon = best.producer.recipe.icon or profession.icon,
    }
end

local function RecipeTerms(profession)
    if tonumber(profession and profession.skillLineID) == 164 then
        return "plan", "plans", "Plans", "Plans"
    end
    return "recipe", "recipes", "Recipe", "Recipes"
end

local function RecipeCountText(profession, count)
    local singular, plural = RecipeTerms(profession)
    return string.format("%d %s", count, count == 1 and singular or plural)
end

local function TooltipSkillRequirement(itemID, professionName)
    local api = C_TooltipInfo and C_TooltipInfo.GetItemByID
    if type(api) ~= "function" or not itemID or not professionName then return nil end
    local ok, tooltip = pcall(api, itemID)
    if not ok or type(tooltip) ~= "table" then return nil end
    local professionPattern = professionName:gsub("([^%w])", "%%%1")
    for _, line in ipairs(tooltip.lines or {}) do
        local text = line and line.leftText
        if type(text) == "string" and not (_G.issecretvalue and _G.issecretvalue(text)) then
            local skill = text:match("[Rr]equires%s+" .. professionPattern .. "%s*%((%d+)%)")
                or text:match(professionPattern .. "%s*%((%d+)%)")
            if skill then return tonumber(skill) end
        end
    end
    return nil
end

local function RequiredSkillText(candidate)
    local skill = tonumber(candidate.skill)
        or TooltipSkillRequirement(candidate.source.itemID, candidate.profession.name)
    local currentSkill = tonumber(candidate.profession and candidate.profession.rank) or 0
    if (skill or 0) > 0 then
        return skill > currentSkill and string.format("Requires %d", skill) or ""
    elseif candidate.source.itemID and ns.RequestItemData then
        ns.RequestItemData(candidate.source.itemID, ns.ITEM_DATA_PRESENTATION_CONSUMER)
    end
    return ""
end

local PRODUCT_SLOT_LABELS = {
    INVTYPE_HEAD = "Head", INVTYPE_NECK = "Neck", INVTYPE_SHOULDER = "Shoulders",
    INVTYPE_BODY = "Shirt", INVTYPE_CHEST = "Chest", INVTYPE_ROBE = "Chest",
    INVTYPE_WAIST = "Waist", INVTYPE_LEGS = "Legs", INVTYPE_FEET = "Feet",
    INVTYPE_WRIST = "Wrists", INVTYPE_HAND = "Hands", INVTYPE_FINGER = "Finger",
    INVTYPE_TRINKET = "Trinket", INVTYPE_CLOAK = "Back", INVTYPE_WEAPON = "One-Hand",
    INVTYPE_2HWEAPON = "Two-Hand", INVTYPE_WEAPONMAINHAND = "Main Hand",
    INVTYPE_WEAPONOFFHAND = "Off Hand", INVTYPE_SHIELD = "Shield",
    INVTYPE_HOLDABLE = "Off Hand", INVTYPE_RANGED = "Ranged",
    INVTYPE_RANGEDRIGHT = "Ranged", INVTYPE_THROWN = "Ranged",
}

local function ProductQualityName(quality)
    return _G["ITEM_QUALITY" .. tostring(tonumber(quality) or 1) .. "_DESC"]
end

local function ProfessionProductMetadata(itemID)
    itemID = tonumber(itemID)
    if not itemID then return nil end
    if productMetadataCache[itemID] then return productMetadataCache[itemID] end
    if productMetadataPending[itemID] then return nil end
    local api = C_Item and C_Item.GetItemInfo or GetItemInfo
    if type(api) == "function" then
        local ok, name, _, quality, itemLevel, _, itemType, itemSubType, _, equipLoc = pcall(api, itemID)
        if ok and name then
            local headline, classification = {}, {}
            itemLevel = tonumber(itemLevel) or 0
            local slotName = PRODUCT_SLOT_LABELS[equipLoc]
            local qualityColor = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[tonumber(quality)]
            if slotName and not qualityColor then
                local qualityName = ProductQualityName(quality)
                if qualityName then headline[#headline + 1] = qualityName end
            end
            if itemLevel > 0 then headline[#headline + 1] = string.format("ilvl %d", itemLevel) end
            if slotName then classification[#classification + 1] = slotName end
            local typeName = type(itemSubType) == "string" and itemSubType ~= "" and itemSubType or itemType
            if type(typeName) == "string" and typeName ~= "" then classification[#classification + 1] = typeName end
            local combined = {}
            for index = 1, #headline do combined[#combined + 1] = headline[index] end
            for index = 1, #classification do combined[#combined + 1] = classification[index] end
            local metadata = {
                headline = table.concat(headline, " • "),
                classification = table.concat(classification, " • "),
                combined = table.concat(combined, " • "),
                quality = tonumber(quality),
            }
            productMetadataCache[itemID] = metadata
            productMetadataPending[itemID] = nil
            return metadata
        elseif ns.RequestItemData then
            -- Rows call this only while visible, so collapsed worldwide lists
            -- never cause a bulk product-item load.
            productMetadataPending[itemID] = ns.RequestItemData(
                itemID, ns.ITEM_DATA_PRESENTATION_CONSUMER) == true
        end
    end
    return nil
end

function ns.ResolveProfessionProductMetadata(itemID, succeeded)
    itemID = tonumber(itemID)
    if not itemID then return end
    productMetadataPending[itemID] = nil
    if succeeded ~= false then ProfessionProductMetadata(itemID) end
end

function ns.GetProfessionProductMetadata(itemID, part)
    local metadata = ProfessionProductMetadata(itemID)
    if not metadata then return "" end
    if part == "headline" then return metadata.headline end
    if part == "classification" then return metadata.classification end
    return metadata.combined
end

function ns.GetProfessionProductQuality(itemID)
    local metadata = ProfessionProductMetadata(itemID)
    return metadata and metadata.quality or nil
end

local function CandidateDetail(candidate, sourceDetail)
    if tonumber(candidate.profession.skillLineID) == 185 then
        if candidate.source.kind == "owned" and ns.GetFoodEffectSummary then
            return ns.GetFoodEffectSummary(candidate.entry.productID) or ""
        end
        return sourceDetail
    end
    local requirement = RequiredSkillText(candidate)
    local classification = ns.GetProfessionProductMetadata(candidate.craftedItemID, "classification")
    if requirement ~= "" and classification ~= "" then return requirement .. " • " .. classification end
    return requirement ~= "" and requirement or classification
end

local function ActivateVendorMapPin(source)
    local mapID = AreaMapID(source.vendorAreaID)
    local label = string.format("%s — %s", source.vendorName or "Recipe vendor",
        source.zoneName or "Vendor location")
    ns.ActivateMapPin(mapID, source.vendorX, source.vendorY, label,
        ns.Get("questPlaceMapPinsDirectly"))
end

local function VendorMapPinHint()
    return ns.Get("questPlaceMapPinsDirectly")
        and "Click to pin and open this vendor, and print its chat link."
        or "Click to send this vendor's map-pin link to chat."
end

-- Use the same native item tooltips and vendor pins in quest supply lists.
ns.ProfessionItemTooltip = RecipeItemTooltip
ns.ProfessionItemIcon = ItemIcon

local function AttachVendorPin(row, source)
    if source.vendorAreaID and source.vendorX and source.vendorY then
        row.onClick = function() ActivateVendorMapPin(source) end
        row.clickHint = VendorMapPinHint
    end
end
ns.AttachRecipeVendorPin = AttachVendorPin

local function SpecialistPin(row, teacher)
    local point, label
    if teacher.dungeonAreaID then
        point = ns.GetDungeonEntranceForArea and ns.GetDungeonEntranceForArea(teacher.dungeonAreaID)
        label = teacher.location .. " entrance"
    else
        local _, npcDB = ns.QuestData.GetEntities()
        local location = NpcVendorLocation(npcDB, teacher.npcID)
        if location then
            point = { mapID = AreaMapID(location.areaID), x = location.x, y = location.y }
        end
        label = teacher.name
    end
    if not (point and point.mapID) then return end
    row.onClick = function()
        ns.ActivateMapPin(point.mapID, point.x, point.y, label, ns.Get("questPlaceMapPinsDirectly"))
    end
    row.clickHint = function()
        return ns.Get("questPlaceMapPinsDirectly") and ("Click to pin " .. label .. ".")
            or ("Click to send a map pin for " .. label .. " to chat.")
    end
end

local function CandidateRow(candidate, indent, group)
    local entry, source = candidate.entry, candidate.source
    local productName = ItemName(entry.productID)
    local _, _, term = RecipeTerms(candidate.profession)
    local sourceDetail = source.detail or ""
    if source.kind == "vendor" and source.names then
        sourceDetail = "Sold by " .. (source.vendorName or source.names)
        if source.zoneName then sourceDetail = sourceDetail .. " • " .. source.zoneName end
        if source.coordinateText then sourceDetail = sourceDetail .. " (" .. source.coordinateText .. ")" end
    elseif source.kind == "owned" then
        sourceDetail = ""
    end
    local row = {
        key = string.format("catalog-recipe-%s-%d", tostring(candidate.profession.skillLineID), entry.spellID),
        label = term .. ": " .. productName,
        rightText = function() return ns.GetProfessionProductMetadata(candidate.craftedItemID, "headline") end,
        itemQuality = function() return ns.GetProfessionProductQuality(candidate.craftedItemID) end,
        detail = function() return CandidateDetail(candidate, sourceDetail) end,
        sourceText = tonumber(candidate.profession.skillLineID) ~= 185 and sourceDetail or "",
        state = group == "ready-to-learn-bags"
            and (candidate.canLearn and "ready" or "missing") or "info",
        icon = ItemIcon(entry.productID),
        indentLevel = indent,
    }
    if source.teacher then
        row.spellID = entry.spellID
        row.tooltip = ""
        SpecialistPin(row, source.teacher)
    elseif source.itemID then
        -- Every item-taught profession recipe should behave like the recipe
        -- item itself. Source information remains in the row detail while the
        -- native tooltip supplies the exact taught recipe and requirements.
        row.tooltipFunc = RecipeItemTooltip(source.itemID, source.vendorAreaID
            and VendorMapPinHint() or nil)
    else
        row.tooltip = source.tooltip
    end
    AttachVendorPin(row, source)
    return row
end

local function CatalogCandidates(profession, mapID, learned, excludedSpells)
    learned = learned or LearnedSpells(profession)
    if not learned then return nil end
    local areaID = ns.ResolveQuestieAreaID and ns.ResolveQuestieAreaID(mapID)
    local candidates = {}
    local rank = tonumber(profession.rank) or 0
    local playerLevel = UnitLevel and UnitLevel("player") or 0
    local hidden = ns.RecipeCatalogData.hidden or {}
    local requiredSkills = {}
    for _, fact in ipairs(ns.GetPermanentProfessionTraining
        and ns.GetPermanentProfessionTraining(profession.skillLineID) or {}) do
        requiredSkills[tonumber(fact.spellID)] = tonumber(fact.learnAt)
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    for _, entry in ipairs(ns.GetRecipeCatalogForProfession(profession.skillLineID)) do
        local approximateSkill = math.max(1, (entry.yellowAt or 0) - 25)
        local requiredSkill = requiredSkills[entry.spellID]
        local filterSkill = requiredSkill or approximateSkill
        local requiredLevel = ItemRequiredLevel(entry.productID)
        if RecipeIsClassEligible(entry.spellID)
            and not RecipeIsKnown(entry.spellID, learned)
            and not (excludedSpells and excludedSpells[entry.spellID])
            and not hidden[entry.productID] then
            local source = RecipeSource(entry, areaID, rank >= filterSkill)
            local owned = source and source.kind == "owned"
            if source and (owned or (filterSkill <= rank + 15
                and (not requiredLevel or requiredLevel <= playerLevel + 5))) then
                -- For a recipe item the character actually owns, its native
                -- tooltip is the most exact client-build-specific requirement.
                -- It must override a stale permanent catalog fact rather than
                -- being consulted only when the catalog has no value.
                local tooltipSkill = owned and TooltipSkillRequirement(source.itemID, profession.name)
                requiredSkill = tooltipSkill or requiredSkill
                local canLearn
                if owned and requiredSkill then
                    canLearn = rank >= requiredSkill
                elseif owned and IsUsableItem and source.itemID then
                    local ok, usable = pcall(IsUsableItem, source.itemID)
                    if ok then canLearn = usable == true end
                end
                candidates[#candidates + 1] = {
                    entry = entry, source = source, profession = profession,
                    skill = requiredSkill, craftedItemID = entry.productID,
                    canLearn = canLearn == true,
                }
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    ns.BudgetedSort(candidates, function(a, b)
        local aSkill = tonumber(a.skill) or math.huge
        local bSkill = tonumber(b.skill) or math.huge
        if aSkill ~= bSkill then return aSkill < bSkill end
        return ItemName(a.entry.productID) < ItemName(b.entry.productID)
    end)
    return candidates
end

local function AddCandidateGroup(rows, profession, group, candidates, singular, plural, detail, tooltip,
    state, icon, labelFunc, parentVisible, baseIndent)
    if #candidates == 0 then return end
    local function IsExpanded() return Expanded(profession, group) end
    local function ChildrenVisible()
        return (not parentVisible or parentVisible()) and IsExpanded()
    end
    rows[#rows + 1] = {
        key = "catalog-" .. group .. "-" .. tostring(profession.skillLineID),
        label = function()
            local text = labelFunc and labelFunc(candidates)
                or string.format("%d %s", #candidates, #candidates == 1 and singular or plural)
            return string.format("%s %s", IsExpanded() and "−" or "+", text)
        end,
        detail = detail,
        tooltip = tooltip,
        state = state or "info",
        icon = icon or profession.icon,
        onClick = function() ToggleExpanded(profession, group) end,
        disclosure = true,
        expanded = IsExpanded,
        visible = parentVisible,
        indentLevel = baseIndent,
    }
    for index = 1, #candidates do
        local row = CandidateRow(candidates[index], (baseIndent or 0) + 1, group)
        row.visible = ChildrenVisible
        rows[#rows + 1] = row
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
end

local function OwnedRecipeDetail(profession, candidates)
    return RecipeCountText(profession, #candidates)
end

local function EventVendorDetail(profession, candidates)
    local events = {}
    for index = 1, #candidates do
        local eventName = candidates[index].eventName
        if eventName then events[eventName] = true end
    end
    local names = {}
    for eventName in pairs(events) do names[#names + 1] = eventName end
    ns.BudgetedSort(names, function(a, b) return a < b end)
    local suffix = #names == 1 and (" • Available during " .. names[1] .. ".")
        or " • Available during a holiday or event."
    return RecipeCountText(profession, #candidates) .. suffix
end

local function MerchantFavorCandidates(profession, mapID, learned)
    local areaID = ns.ResolveQuestieAreaID and ns.ResolveQuestieAreaID(mapID)
    local candidates = {}
    local rank = tonumber(profession.rank) or 0
    local playerLevel = UnitLevel and UnitLevel("player") or 0
    local training = ns.GetPermanentProfessionTraining
        and ns.GetPermanentProfessionTraining(profession.skillLineID) or {}
    for index = 1, #training do
        local fact = training[index]
        local skill = tonumber(fact.learnAt) or 0
        local requiredLevel = tonumber(fact.level) or 0
        local productID = tonumber(fact.productID) or 0
        local teachingItemID = tonumber(fact.teachingItemID) or 0
        local displayItemID = productID > 0 and productID or teachingItemID
        if fact.favor and fact.spellID and displayItemID > 0 and teachingItemID > 0
            and not RecipeIsKnown(fact.spellID, learned)
            and skill <= rank + 15
            and (requiredLevel <= 0 or requiredLevel <= playerLevel + 5) then
            local source = BestSourceForItem(teachingItemID, areaID, true)
            if not source or source.kind ~= "vendor" then
                source = {
                    score = 120,
                    kind = "vendor",
                    itemID = teachingItemID,
                    detail = "Purchased with Merchant's Favor",
                    tooltip = "Purchase this recipe from a Merchant's Favor vendor.",
                }
            end
            candidates[#candidates + 1] = {
                entry = { spellID = fact.spellID, productID = displayItemID },
                source = source,
                profession = profession,
                skill = math.max(1, skill),
                craftedItemID = productID > 0 and productID or nil,
                merchantFavor = true,
            }
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    ns.BudgetedSort(candidates, function(a, b)
        local aSkill = tonumber(a.skill) or math.huge
        local bSkill = tonumber(b.skill) or math.huge
        if aSkill ~= bSkill then return aSkill < bSkill end
        return ItemName(a.entry.productID) < ItemName(b.entry.productID)
    end)
    return candidates
end

function ns.AddRecipeCatalogRows(rows, profession, professions, mapID)
    local synergy = CrossProfessionSynergy(profession, professions)
    if synergy then rows[#rows + 1] = synergy end
    if not ns.Get("showProfessionAttainableRecipes") or not PROFESSION_INDEX[profession.skillLineID] then return end
    local learned = LearnedSpells(profession)
    if not learned then return end
    local state = StartSourceIndex()
    if state ~= "ready" then return end

    local merchantFavor = MerchantFavorCandidates(profession, mapID, learned)
    local merchantFavorSpells = {}
    for index = 1, #merchantFavor do
        merchantFavorSpells[merchantFavor[index].entry.spellID] = true
    end
    local candidates = CatalogCandidates(profession, mapID, learned, merchantFavorSpells) or {}
    local favorQuantity, favorIcon = MerchantFavorInfo()
    if #candidates == 0 and #merchantFavor == 0 then return end
    local singularTerm, pluralTerm, _, pluralTitle = RecipeTerms(profession)

    local grouped = {
        ownedBags = {},
        ownedBank = {},
        specialist = {},
        vendor = {},
        eventVendor = {},
        quest = {},
        loot = {},
        other = {},
    }
    for index = 1, #candidates do
        local candidate = candidates[index]
        if candidate.source.kind == "owned" then
            if (tonumber(candidate.source.bagCount) or 0) > 0 then
                grouped.ownedBags[#grouped.ownedBags + 1] = candidate
            end
            if (tonumber(candidate.source.bankCount) or 0) > 0 then
                grouped.ownedBank[#grouped.ownedBank + 1] = candidate
            end
        elseif candidate.source.kind == "drop" or candidate.source.kind == "object" then
            grouped.loot[#grouped.loot + 1] = candidate
        elseif candidate.source.kind == "vendor" and tonumber(profession.skillLineID) == 185
            and EVENT_VENDOR_RECIPE_SPELLS[tonumber(candidate.entry.spellID)] then
            candidate.eventName = EVENT_VENDOR_RECIPE_SPELLS[tonumber(candidate.entry.spellID)]
            grouped.eventVendor[#grouped.eventVendor + 1] = candidate
        else
            local target = grouped[candidate.source.kind] or grouped.other
            target[#target + 1] = candidate
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end

    AddCandidateGroup(rows, profession, "ready-to-learn-bags", grouped.ownedBags,
        singularTerm .. " in bags", pluralTerm .. " in bags",
        OwnedRecipeDetail(profession, grouped.ownedBags),
        "Expand this list to review the " .. pluralTerm .. " in your bags.", "info", nil,
        function() return pluralTitle .. " available in your bags" end)

    AddCandidateGroup(rows, profession, "ready-to-learn-bank", grouped.ownedBank,
        singularTerm .. " in bank", pluralTerm .. " in bank",
        OwnedRecipeDetail(profession, grouped.ownedBank),
        "Expand this list to review the " .. pluralTerm .. " in your bank.", "info", nil,
        function() return pluralTitle .. " available in your bank" end)

    AddCandidateGroup(rows, profession, "specialists", grouped.specialist,
        singularTerm, pluralTerm, RecipeCountText(profession, #grouped.specialist),
        "Visit the named cook to learn each recipe.",
        nil, nil, function() return pluralTitle .. " taught by specialists" end)

    AddCandidateGroup(rows, profession, "vendor-purchased", grouped.vendor,
        "vendor-purchased " .. singularTerm, "vendor-purchased " .. pluralTerm,
        RecipeCountText(profession, #grouped.vendor),
        "Expand this list to see each " .. singularTerm .. ", along with the vendor and location.",
        nil, nil, function() return pluralTitle .. " available from vendors" end)

    local nestEventVendors = #grouped.vendor > 0
    local function VendorGroupExpanded()
        return Expanded(profession, "vendor-purchased")
    end
    AddCandidateGroup(rows, profession, "event-vendors", grouped.eventVendor,
        "event vendor " .. singularTerm, "event vendor " .. pluralTerm,
        EventVendorDetail(profession, grouped.eventVendor),
        "These vendors are available only while their holiday or event is active.",
        nil, nil, function() return "Holiday and event recipes" end,
        nestEventVendors and VendorGroupExpanded or nil, nestEventVendors and 1 or nil)

    if #merchantFavor > 0 then
        local detail = favorQuantity > 0
            and string.format("%s • You have %d Merchant's Favor.",
                RecipeCountText(profession, #merchantFavor), favorQuantity)
            or RecipeCountText(profession, #merchantFavor)
        AddCandidateGroup(rows, profession, "merchant-favor", merchantFavor,
            "Merchant's Favor " .. singularTerm, "Merchant's Favor " .. pluralTerm, detail,
            string.format("You currently have %d Merchant's Favor. Check the vendor for the exact Favor cost and reputation requirement.", favorQuantity),
            favorQuantity > 0 and "ready" or "info", favorIcon or profession.icon,
            function() return pluralTitle .. " available from Merchant's Favor vendors" end)
    end

    AddCandidateGroup(rows, profession, "quest-rewards", grouped.quest,
        "quest-reward " .. singularTerm, "quest-reward " .. pluralTerm,
        RecipeCountText(profession, #grouped.quest)
            .. " • Earned from quests currently available to your character.",
        "Expand this list to see " .. pluralTerm .. " rewarded by quests you can currently accept.",
        nil, nil, function() return pluralTitle .. " available as quest rewards" end)

    AddCandidateGroup(rows, profession, "mob-drops", grouped.loot,
        "lootable " .. singularTerm, "lootable " .. pluralTerm,
        RecipeCountText(profession, #grouped.loot) .. " • Found as loot from a creature or chest.",
        "Expand this list to see each " .. singularTerm .. " and its recorded loot source.",
        nil, tonumber(profession.skillLineID) == 186 and RECIPE_ICON or nil,
        function() return pluralTitle .. " available as loot" end)

    AddCandidateGroup(rows, profession, "other-sources", grouped.other,
        "attainable " .. singularTerm, "attainable " .. pluralTerm,
        "Available from another recorded source.",
        "Expand this list to see the recorded source for each " .. singularTerm .. ".")
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, _, addonName)
    if addonName == "QuestieDB" then
        sourceIndexState, recipeItemsBySpell, areaNameCache, areaMapIDCache, dungeonAreaSetCache = nil, nil, {}, {}, nil
        vendorLocationCache = {}
        if ns.RequestRefresh then ns.RequestRefresh("professions", "QuestieDB loaded") end
    end
end)
