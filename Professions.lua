-------------------------------------------------------------------------------
-- Adventure Tracker: profession planning and local-opportunity provider.
-------------------------------------------------------------------------------
local _, ns = ...

local CRAFTING_PROFESSIONS = {
    [164] = true, -- Blacksmithing
    [165] = true, -- Leatherworking
    [171] = true, -- Alchemy
    [197] = true, -- Tailoring
    [202] = true, -- Engineering
    [333] = true, -- Enchanting
    [185] = true, -- Cooking
    [129] = true, -- First Aid
}

local TRAINER_PROFESSIONS = {
    [164] = true, [165] = true, [171] = true, [197] = true,
    [202] = true, [333] = true, [185] = true, [129] = true,
    [182] = true, [186] = true, [393] = true, [356] = true,
    [794] = true,
}

local GATHERING_HINTS = {
    [182] = "Watch the minimap for herbs while you travel.",
    [186] = "Watch the minimap for ore veins while you travel.",
    [393] = "Local beasts may provide skinning opportunities.",
    [356] = "No reliable Fishing threshold is available for these waters.",
}

local GATHERING_KINDS = {
    [182] = "herb", -- Herbalism
    [186] = "ore",  -- Mining
    [393] = "skin", -- Skinning
    [356] = "fish", -- Fishing
}

local CITY_MAPS = {
    [1453] = true, -- Stormwind City
    [1454] = true, -- Orgrimmar
    [1455] = true, -- Ironforge
    [1456] = true, -- Thunder Bluff
    [1457] = true, -- Darnassus
    [1458] = true, -- Undercity
}

local CITY_NAMES = {
    ["Stormwind City"] = true,
    ["Orgrimmar"] = true,
    ["Ironforge"] = true,
    ["Thunder Bluff"] = true,
    ["Darnassus"] = true,
    ["Undercity"] = true,
    ["City of Dalaran"] = true,
}

-- A profession rank can become available before the previous rank is capped.
local RANK_GOALS = {
    [75] = { skill = 50, level = 10, name = "Journeyman", nextCap = 150 },
    [150] = { skill = 125, level = 20, name = "Expert", nextCap = 225 },
    [225] = { skill = 200, level = 35, name = "Artisan", nextCap = 300 },
}

local RANK_FACT_INDEX = { [75] = 1, [150] = 2, [225] = 3 }

-- Keyed by the current skill cap. Trainer titles describe the NPC's rank,
-- which can be higher than the rank offered to players.
-- https://www.wow-professions.com/forever/enchanting-trainers
-- https://www.icy-veins.com/wow-forever/enchanting-leveling-guide/
-- Outdoor coordinates from QuestieDB Forever. The dungeon pin is an entrance.
local ENCHANTING_TRAINERS = {
    [75] = {
        { faction = "Alliance", mapID = 1453, x = 52.9, y = 74.5, label = "Lucan Cordell • Stormwind City" },
        { faction = "Alliance", mapID = 1455, x = 59.8, y = 45.5, label = "Gimble Thistlefuzz • Ironforge" },
        { faction = "Alliance", mapID = 1457, x = 58.4, y = 13.1, label = "Taladan • Darnassus" },
        { faction = "Alliance", mapID = 1444, x = 31.6, y = 44.3, label = "Xylinnia Starshine • Feathermoon Stronghold, Feralas" },
        { faction = "Horde", mapID = 1454, x = 53.9, y = 38.7, label = "Godan • Orgrimmar" },
        { faction = "Horde", mapID = 1458, x = 62.5, y = 61.8, label = "Lavinia Crowe • Undercity" },
        { faction = "Horde", mapID = 1456, x = 44.9, y = 37.5, label = "Teg Dawnstrider • Thunder Bluff" },
    },
    [150] = {
        { faction = "Alliance", mapID = 1429, x = 64.9, y = 70.7, label = "Kitta Firewind • Tower of Azora, Elwynn Forest",
            directions = "Climb to the top floor of the Tower of Azora." },
        { faction = "Alliance", mapID = 1416, x = 16.8, y = 62.3, label = "Vanessa Sellers • Dalaran, Alterac Mountains" },
        { faction = "Alliance", mapID = 2548, x = 66.2, y = 83.4, label = "Melanie Sable • Farholde Keep, Riverglades" },
        { faction = "Horde", mapID = 1442, x = 49.2, y = 57.2, label = "Hgarth • Sun Rock Retreat, Stonetalon Mountains",
            directions = "Follow the steep path east of the largest tent to the cliff above the camp." },
    },
    [225] = {
        { mapID = 1418, x = 66.0, y = 43.0, label = "Uldaman rear entrance • Badlands",
            source = "Annora • Inside Uldaman, Badlands",
            directions = "Enter Uldaman through the rear entrance in the Badlands (66.0, 43.0). Clear the scorpions in Annora's room to find her." },
    },
}

-- Names and destinations are presentation data; skill, level and acquisition
-- type come from the permanent profession training catalogue.
local RANK_ACQUISITION = {
    [129] = { -- First Aid
        [150] = {
            itemName = "Expert First Aid - Under Wraps",
            source = {
                Alliance = "Deneb Walker in Stromgarde Keep, Arathi Highlands (27.0, 58.8)",
                Horde = "Balai Lok'Wein in Brackenwall Village, Dustwallow Marsh (36.4, 30.4)",
            },
            mapPin = {
                Alliance = { mapID = 1417, x = 27.0, y = 58.8, label = "Deneb Walker — Stromgarde Keep, Arathi Highlands" },
                Horde = { mapID = 1445, x = 36.4, y = 30.4, label = "Balai Lok'Wein — Brackenwall Village, Dustwallow Marsh" },
            },
        },
        [225] = {
            questName = "Triage",
            source = {
                Alliance = "Doctor Gustaf VanHowzen in Theramore, Dustwallow Marsh (67.6, 48.8)",
                Horde = "Doctor Gregory Victor in Hammerfall, Arathi Highlands (73.4, 36.8)",
            },
            mapPin = {
                Alliance = { mapID = 1445, x = 67.6, y = 48.8, label = "Doctor Gustaf VanHowzen — Theramore, Dustwallow Marsh" },
                Horde = { mapID = 1417, x = 73.4, y = 36.8, label = "Doctor Gregory Victor — Hammerfall, Arathi Highlands" },
            },
        },
    },
    [185] = { -- Cooking
        [150] = {
            itemName = "Expert Cookbook",
            source = {
                Alliance = "Shandrina in Ashenvale (49.6, 67.0)",
                Horde = "Wulan in Shadowprey Village, Desolace (26.2, 69.8)",
            },
            mapPin = {
                Alliance = { mapID = 1440, x = 49.6, y = 67.0, label = "Shandrina — Ashenvale" },
                Horde = { mapID = 1443, x = 26.2, y = 69.8, label = "Wulan — Shadowprey Village, Desolace" },
            },
        },
        [225] = {
            questName = "Clamlette Surprise",
            source = "Dirge Quikcleave in Gadgetzan, Tanaris (52.6, 28.0)",
            mapPin = { mapID = 1446, x = 52.6, y = 28.0, label = "Dirge Quikcleave — Gadgetzan, Tanaris" },
        },
    },
    [356] = { -- Fishing
        [150] = {
            itemName = "Expert Fishing - The Bass and You",
            source = "Old Man Heming in Booty Bay, Stranglethorn Vale (27.4, 77.0)",
            mapPin = { mapID = 1434, x = 27.4, y = 77.0, label = "Old Man Heming — Booty Bay, Stranglethorn Vale" },
        },
        [225] = {
            questName = "Nat Pagle, Angler Extreme",
            source = "Nat Pagle southwest of Theramore Isle, Dustwallow Marsh (58.6, 60.0)",
            mapPin = { mapID = 1445, x = 58.6, y = 60.0, label = "Nat Pagle — Dustwallow Marsh" },
        },
    },
}

local NODE_NAMES = {
    copper_vein = "Copper Veins", tin_vein = "Tin Veins",
    silver_vein = "Silver Veins", iron_deposit = "Iron Deposits",
    gold_vein = "Gold Veins", mithril_deposit = "Mithril Deposits",
    truesilver_deposit = "Truesilver Deposits",
    small_thorium_vein = "Small Thorium Veins",
    rich_thorium_vein = "Rich Thorium Veins",
}

-- Silver, Gold and Truesilver are useful milestones, but they are too sparse
-- to replace the common-node route. Keep the recommended target on the common
-- ore family while still telling the player when each new option unlocks.
local MINING_PROGRESS_STAGES = {
    { skill = 1, key = "copper_vein", name = "Copper Veins", itemID = 2770 },
    { skill = 65, key = "tin_vein", name = "Tin Veins", itemID = 2771 },
    { skill = 125, key = "iron_deposit", name = "Iron Deposits", itemID = 2772 },
    { skill = 175, key = "mithril_deposit", name = "Mithril Deposits", itemID = 3858 },
    { skill = 245, key = "small_thorium_vein", name = "Small Thorium Veins", itemID = 10620 },
    { skill = 275, key = "rich_thorium_vein", name = "Rich Thorium Veins", itemID = 10620 },
}

local MINING_PROGRESS_UNLOCKS = {
    { skill = 65, label = "Next up: learn to smelt Tin", spellID = 3304, itemID = 3576 },
    { skill = 75, label = "Next up: learn to smelt Silver", spellID = 2658, itemID = 2842 },
    { skill = 125, label = "Next up: learn to smelt Iron", spellID = 3307, itemID = 3575 },
    { skill = 155, label = "Next up: learn to smelt Gold", spellID = 3308, itemID = 3577 },
    { skill = 165, label = "Next up: learn to smelt Steel", spellID = 3569, itemID = 3859 },
    { skill = 175, label = "Next up: learn to smelt Mithril", spellID = 10097, itemID = 3860 },
    { skill = 230, label = "Next up: learn to smelt Truesilver", spellID = 10098, itemID = 6037 },
    { skill = 245, label = "Next up: mine Small Thorium Veins", node = true },
    { skill = 250, label = "Next up: learn to smelt Thorium", spellID = 16153, itemID = 12359 },
    { skill = 275, label = "Next up: mine Rich Thorium Veins", node = true },
}

-- Avoid routing a character into the opposing faction's opening territories
-- when equally useful mining zones are available elsewhere.
local OPPOSING_FACTION_MINING_ZONES = {
    Alliance = { [1411] = true, [1412] = true, [1420] = true, [1421] = true },
    Horde = { [1426] = true, [1429] = true, [1438] = true, [1439] = true },
}

local TRAINER_DESTINATIONS = {
    [164] = { Alliance = "a Blacksmithing trainer in Stormwind or Ironforge", Horde = "a Blacksmithing trainer in Orgrimmar" },
    [182] = { Alliance = "an Herbalism trainer in Stormwind or Ironforge", Horde = "an Herbalism trainer in Orgrimmar" },
    [186] = { Alliance = "a Mining trainer in Stormwind or Ironforge", Horde = "a Mining trainer in Orgrimmar" },
    [393] = { Alliance = "a Skinning trainer in Stormwind or Ironforge", Horde = "a Skinning trainer in Orgrimmar" },
}

local MINING_MATERIALS = {
    [2770] = { nodes = { "copper_vein" }, names = { "Copper Veins" }, action = "mine" },
    [2840] = { nodes = { "copper_vein" }, names = { "Copper Veins" }, action = "smelt" },
    [2771] = { nodes = { "tin_vein" }, names = { "Tin Veins" }, action = "mine" },
    [3576] = { nodes = { "tin_vein" }, names = { "Tin Veins" }, action = "smelt" },
    [2841] = { nodes = { "copper_vein", "tin_vein" }, names = { "Copper Veins", "Tin Veins" }, action = "smelt", requiresAll = true },
    [2775] = { nodes = { "silver_vein" }, names = { "Silver Veins" }, action = "mine" },
    [2842] = { nodes = { "silver_vein" }, names = { "Silver Veins" }, action = "smelt" },
    [2772] = { nodes = { "iron_deposit" }, names = { "Iron Deposits" }, action = "mine" },
    [3575] = { nodes = { "iron_deposit" }, names = { "Iron Deposits" }, action = "smelt" },
    [3859] = { nodes = { "iron_deposit" }, names = { "Iron Deposits" }, action = "smelt" },
    [2776] = { nodes = { "gold_vein" }, names = { "Gold Veins" }, action = "mine" },
    [3577] = { nodes = { "gold_vein" }, names = { "Gold Veins" }, action = "smelt" },
    [3858] = { nodes = { "mithril_deposit" }, names = { "Mithril Deposits" }, action = "mine" },
    [3860] = { nodes = { "mithril_deposit" }, names = { "Mithril Deposits" }, action = "smelt" },
    [7911] = { nodes = { "truesilver_deposit" }, names = { "Truesilver Deposits" }, action = "mine" },
    [6037] = { nodes = { "truesilver_deposit" }, names = { "Truesilver Deposits" }, action = "smelt" },
    [10620] = { nodes = { "small_thorium_vein", "rich_thorium_vein" }, names = { "Thorium Veins" }, action = "mine" },
    [12359] = { nodes = { "small_thorium_vein", "rich_thorium_vein" }, names = { "Thorium Veins" }, action = "smelt" },
    [2835] = { nodes = { "copper_vein" }, names = { "Copper Veins" }, action = "gather" },
    [2836] = { nodes = { "copper_vein", "tin_vein", "silver_vein" }, names = { "Copper, Tin or Silver Veins" }, action = "gather" },
    [2838] = { nodes = { "iron_deposit", "gold_vein" }, names = { "Iron Deposits or Gold Veins" }, action = "gather" },
    [7912] = { nodes = { "mithril_deposit", "truesilver_deposit" }, names = { "Mithril or Truesilver Deposits" }, action = "gather" },
    [12365] = { nodes = { "small_thorium_vein", "rich_thorium_vein" }, names = { "Thorium Veins" }, action = "gather" },
}

-- Craftable upgrade slots only. Cosmetic shirts remain in the recipe catalog.
local EQUIPMENT_SLOTS = {
    INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 },
    INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 },
    INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 },
    INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 }, INVTYPE_FINGER = { 11, 12 },
    INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 },
    INVTYPE_WEAPON = { 16 }, INVTYPE_2HWEAPON = { 16 },
    INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_WEAPONOFFHAND = { 17 },
    INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 },
    INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 },
}

local ARMOR_WEAR_SLOTS = {
    INVTYPE_HEAD = true, INVTYPE_SHOULDER = true, INVTYPE_CHEST = true,
    INVTYPE_ROBE = true, INVTYPE_WAIST = true, INVTYPE_LEGS = true,
    INVTYPE_FEET = true, INVTYPE_WRIST = true, INVTYPE_HAND = true,
}

local SLOT_LABELS = {
    INVTYPE_HEAD = "Head", INVTYPE_NECK = "Neck", INVTYPE_SHOULDER = "Shoulders",
    INVTYPE_CHEST = "Chest", INVTYPE_ROBE = "Chest",
    INVTYPE_WAIST = "Waist", INVTYPE_LEGS = "Legs", INVTYPE_FEET = "Feet",
    INVTYPE_WRIST = "Wrists", INVTYPE_HAND = "Hands", INVTYPE_FINGER = "Finger",
    INVTYPE_TRINKET = "Trinket", INVTYPE_CLOAK = "Back", INVTYPE_WEAPON = "Weapon",
    INVTYPE_2HWEAPON = "Two-Hand Weapon", INVTYPE_WEAPONMAINHAND = "Main Hand",
    INVTYPE_WEAPONOFFHAND = "Off Hand", INVTYPE_SHIELD = "Shield",
    INVTYPE_HOLDABLE = "Off Hand", INVTYPE_RANGED = "Ranged",
    INVTYPE_RANGEDRIGHT = "Ranged", INVTYPE_THROWN = "Ranged",
}

-- Versioned because early scans used GetBaseProfessionInfo().profession, which
-- is not the open profession's skill-line ID on Forever and could merge Cooking
-- recipes into Blacksmithing or First Aid caches.
local RECIPE_CACHE_VERSION = 3
local TRAINER_CACHE_VERSION = 2
local auditedRecipeCaches = {}

local function ProfessionList()
    if not GetProfessions or not GetProfessionInfo then return {} end
    local ok, primary1, primary2, archaeology, fishing, cooking, firstAid = pcall(GetProfessions)
    if not ok then return {} end
    local books = {
        [1] = primary1, [2] = primary2, [3] = archaeology,
        [4] = fishing, [5] = cooking, [6] = firstAid,
    }
    local result = {}
    for i = 1, 6 do
        local index = books[i]
        if index then
            local valid, name, icon, rank, maxRank, _, _, skillLineID, rankBonus = pcall(GetProfessionInfo, index)
            if valid and name then
                result[#result + 1] = {
                    name = name,
                    icon = icon,
                    rank = tonumber(rank) or 0,
                    rankBonus = math.max(0, tonumber(rankBonus) or 0),
                    maxRank = tonumber(maxRank) or 0,
                    skillLineID = skillLineID,
                    isPrimary = i <= 2,
                }
            end
        end
    end
    table.sort(result, function(a, b)
        if a.isPrimary ~= b.isPrimary then return a.isPrimary end
        return a.name < b.name
    end)
    return result
end
ns.GetProfessionList = ProfessionList

local function PublicNumber(value)
    if _G.issecretvalue and _G.issecretvalue(value) then return nil end
    return tonumber(value)
end

local function FindProfession(skillLineID, name)
    local professions = ProfessionList()
    if name then
        for i = 1, #professions do
            if professions[i].name == name then return professions[i] end
        end
    end
    skillLineID = PublicNumber(skillLineID)
    if skillLineID then
        for i = 1, #professions do
            if PublicNumber(professions[i].skillLineID) == skillLineID then return professions[i] end
        end
    end
end

local function ItemName(itemID)
    if C_Item and C_Item.GetItemNameByID then
        local ok, name = pcall(C_Item.GetItemNameByID, itemID)
        if ok and name then return name end
    end
    if GetItemInfo then
        local ok, name = pcall(GetItemInfo, itemID)
        if ok and name then return name end
    end
    return "Item " .. tostring(itemID)
end

local function SpellName(spellID)
    if C_Spell and C_Spell.GetSpellName then
        local ok, name = pcall(C_Spell.GetSpellName, spellID)
        if ok and name then return name end
    end
    if GetSpellInfo then
        local ok, name = pcall(GetSpellInfo, spellID)
        if ok and name then return name end
    end
    if ns.RequestSpellData then ns.RequestSpellData(spellID, "professions") end
end

local function SpellIcon(spellID)
    if C_Spell and C_Spell.GetSpellTexture then
        local ok, icon = pcall(C_Spell.GetSpellTexture, spellID)
        if ok and icon then return icon end
    end
    if GetSpellTexture then
        local ok, icon = pcall(GetSpellTexture, spellID)
        if ok and icon then return icon end
    end
end

local function MiningItemIcon(entry, fallback)
    local itemID = entry and tonumber(entry.itemID)
    if itemID and C_Item and C_Item.GetItemIconByID then
        local ok, icon = pcall(C_Item.GetItemIconByID, itemID)
        if ok and icon then return icon end
    end
    if itemID and GetItemIcon then
        local ok, icon = pcall(GetItemIcon, itemID)
        if ok and icon then return icon end
    end
    -- Do not fall back to the unlearned spell texture: Forever may return its
    -- generic Warcraft icon instead of the produced bar's icon.
    return fallback
end

local function ItemID(value)
    if type(value) == "number" then return value end
    if type(value) ~= "string" then return nil end
    if C_Item and C_Item.GetItemInfoInstant then
        local ok, id = pcall(C_Item.GetItemInfoInstant, value)
        if ok and id then return id end
    end
    return tonumber(value:match("item:(%d+)"))
end

local function DifficultyRank(value)
    local difficulty = Enum and Enum.TradeskillRelativeDifficulty
    if difficulty then
        if value == difficulty.Optimal then return 4 end
        if value == difficulty.Medium then return 3 end
        if value == difficulty.Easy then return 2 end
        if value == difficulty.Trivial then return 1 end
    end
    if type(value) == "number" and value >= 0 and value <= 3 then return 4 - value end
    return 0
end

local function RecipeCache(skillLineID, professionName)
    local root = ns.DB().professionRecipeCache
    local character = type(root) == "table" and root[ns.CharacterKey()]
    if type(character) ~= "table" then return nil end
    local cacheKey = tostring(skillLineID)
    local cache = character[cacheKey]
    if type(cache) ~= "table" then return nil end
    if cache.cacheVersion ~= RECIPE_CACHE_VERSION
        or tonumber(cache.skillLineID) ~= tonumber(skillLineID)
        or (professionName and cache.professionName ~= professionName) then
        character[cacheKey] = nil
        return nil
    end
    return cache
end

function ns.GetProfessionRecipeCache(skillLineID, professionName)
    return RecipeCache(skillLineID, professionName)
end

local function SaveRecipeCache(profession, cache)
    local db, characterKey = ns.DB(), ns.CharacterKey()
    if type(db.professionRecipeCache) ~= "table" then db.professionRecipeCache = {} end
    local root = db.professionRecipeCache
    if type(root[characterKey]) ~= "table" then root[characterKey] = {} end
    cache.professionName = profession.name
    cache.skillLineID = profession.skillLineID
    cache.cacheVersion = RECIPE_CACHE_VERSION
    cache.rank = profession.rank
    root[characterKey][tostring(profession.skillLineID)] = cache
end

-- Only call this for a confirmed learned recipe. The catalogue can fill
-- gaps in a live result, but never proves ownership or overrides game data.
local function FillRecipeDetails(recipe, entry)
    if not entry then return end
    local product = tonumber(recipe.resultItemID)
    if product and product > 0 and product ~= entry.productID then return end
    recipe.resultItemID = entry.productID
    local names = ns.RecipeCatalogData.names or {}
    recipe.name = recipe.name or names[entry.productID]
    if not recipe.reagents or #recipe.reagents == 0 then
        recipe.reagents = {}
        for index, material in ipairs(entry.reagents) do
            recipe.reagents[index] = {
                itemID = material.itemID, quantity = material.quantity,
                name = names[material.itemID],
            }
        end
    end
end

local function RecordLearnedRecipe(profession, spellID, entry)
    local cache = RecipeCache(profession.skillLineID, profession.name)
    if not cache then
        cache = { recipes = {}, learnedCount = 0 }
        SaveRecipeCache(profession, cache)
    end
    if type(cache.recipes) ~= "table" then cache.recipes = {} end
    local key = tostring(spellID)
    if not cache.recipes[key] then
        cache.recipes[key] = { recipeID = spellID }
        cache.learnedCount = (cache.learnedCount or 0) + 1
    end
    FillRecipeDetails(cache.recipes[key], entry)
    -- Keep the next real profession scan authoritative for live schematics.
    cache.dirty = true
    return cache
end

local function RecipeProfessionIDs(spellID)
    if C_TradeSkillUI and C_TradeSkillUI.GetTradeSkillLineForRecipe then
        local ok, skillLine, _, rootSkillLine = pcall(C_TradeSkillUI.GetTradeSkillLineForRecipe, spellID)
        if ok then
            local skill, root = PublicNumber(skillLine), PublicNumber(rootSkillLine)
            return skill and skill > 0 and skill or nil, root and root > 0 and root or nil
        end
    end
end

local learnedRevisions = {}
function ns.MarkProfessionRecipeCachesDirty(spellID)
    spellID = PublicNumber(spellID)
    if not spellID or spellID <= 0 then return false end
    local reportedSkillLine, reportedRoot = RecipeProfessionIDs(spellID)
    for _, profession in ipairs(ProfessionList()) do
        local skill = tonumber(profession.skillLineID)
        local entry = ns.GetCatalogRecipeBySpell(skill, spellID)
        local direct = skill == 333 and ns.EnchantingData and ns.EnchantingData.direct[spellID]
        if skill and (skill == reportedSkillLine or skill == reportedRoot
            or ((entry or direct) and not reportedSkillLine and not reportedRoot)) then
            RecordLearnedRecipe(profession, spellID, entry)
            learnedRevisions[skill] = (learnedRevisions[skill] or 0) + 1
            return true
        end
    end
    return false
end

local function FormatMoney(amount)
    amount = math.max(0, math.floor(tonumber(amount) or 0))
    if amount == 0 then return "Free" end
    local gold = math.floor(amount / 10000)
    local silver = math.floor((amount % 10000) / 100)
    local copper = amount % 100
    local parts = {}
    if gold > 0 then parts[#parts + 1] = string.format("%dg", gold) end
    if silver > 0 or gold > 0 then parts[#parts + 1] = string.format("%ds", silver) end
    if copper > 0 or #parts == 0 then parts[#parts + 1] = string.format("%dc", copper) end
    return table.concat(parts, " ")
end

local function ProfessionTrainerCache(skillLineID)
    local root = ns.DB().professionTrainerCache
    local character = type(root) == "table" and root[ns.CharacterKey()]
    return type(character) == "table" and character[tostring(skillLineID)] or nil
end

function ns.GetSmithingTrainerCache()
    local cache = ProfessionTrainerCache(164)
    if type(cache) == "table" and cache.cacheVersion == TRAINER_CACHE_VERSION then return cache end
end

local NormalizeProfessionName

-- Trainer APIs return the price this character actually pays, including any
-- faction discount.  The permanent catalogue deliberately stores the neutral
-- base price, so use a cached exact price when possible and otherwise apply a
-- discount observed from another service at the same profession trainer.
function ns.GetProfessionTrainerPrice(skillLineID, recipeName, baseCost)
    baseCost = math.max(0, math.floor(tonumber(baseCost) or 0))
    if baseCost == 0 then return 0, "base" end

    local cache = ProfessionTrainerCache(skillLineID)
    local cachedServices = type(cache) == "table" and cache.services or nil
    if type(cachedServices) ~= "table" or #cachedServices == 0 then return nil end

    local liveByName = {}
    for _, service in ipairs(cachedServices) do
        local key = NormalizeProfessionName(service.name)
        if key then liveByName[key] = service end
    end

    local wanted = NormalizeProfessionName(recipeName)
    local exact = wanted and liveByName[wanted]
    if exact and tonumber(exact.cost) and tonumber(exact.cost) > 0 then
        return math.floor(tonumber(exact.cost) + 0.5), "live"
    end

    local ratios = {}
    for _, fact in ipairs(ns.GetPermanentProfessionTraining
        and ns.GetPermanentProfessionTraining(skillLineID) or {}) do
        local catalogueCost = tonumber(fact.cost) or 0
        if catalogueCost > 0 then
            local name = SpellName(fact.spellID)
            if not name and (tonumber(fact.productID) or 0) > 0 then
                name = ItemName(fact.productID)
            end
            local live = name and liveByName[NormalizeProfessionName(name)]
            local liveCost = live and tonumber(live.cost)
            if liveCost and liveCost > 0 then
                local ratio = liveCost / catalogueCost
                if ratio >= 0.5 and ratio <= 1.05 then
                    ratios[#ratios + 1] = ratio
                end
            end
        end
    end
    if #ratios == 0 then return nil end

    table.sort(ratios)
    local middle = math.floor((#ratios + 1) / 2)
    local ratio = ratios[middle]
    if #ratios % 2 == 0 then
        ratio = (ratio + ratios[middle + 1]) / 2
    end
    return math.max(1, math.floor(baseCost * ratio + 0.5)), "inferred"
end

local function ProfessionTrainerExpanded(skillLineID)
    local root = ns.DB().professionTrainerExpandedByCharacter
    local character = type(root) == "table" and root[ns.CharacterKey()]
    return type(character) == "table" and character[tostring(skillLineID)] == true
end

local function ToggleProfessionTrainer(skillLineID)
    local db = ns.DB()
    if type(db.professionTrainerExpandedByCharacter) ~= "table" then
        db.professionTrainerExpandedByCharacter = {}
    end
    local characterKey = ns.CharacterKey()
    if type(db.professionTrainerExpandedByCharacter[characterKey]) ~= "table" then
        db.professionTrainerExpandedByCharacter[characterKey] = {}
    end
    local character = db.professionTrainerExpandedByCharacter[characterKey]
    local cacheKey = tostring(skillLineID)
    character[cacheKey] = not ProfessionTrainerExpanded(skillLineID)
    if ns.RequestPresentationRefresh then
        ns.RequestPresentationRefresh("profession trainer expansion")
    elseif ns.RequestRefresh then
        ns.RequestRefresh(false, "profession trainer expansion")
    end
end

local function CraftedGearExpansionKey(skillLineID)
    return tostring(ns.CharacterKey()) .. ":" .. tostring(skillLineID) .. ":crafted-gear-upgrades"
end

local function CraftedGearExpanded(skillLineID)
    local source = ns.Get("professionRecipeCatalogExpandedByCharacter")
    return type(source) == "table" and source[CraftedGearExpansionKey(skillLineID)] == true
end

local function ToggleCraftedGear(skillLineID)
    local source = ns.Get("professionRecipeCatalogExpandedByCharacter")
    local copy = {}
    if type(source) == "table" then
        for key, value in pairs(source) do copy[key] = value end
    end
    local key = CraftedGearExpansionKey(skillLineID)
    copy[key] = not (copy[key] == true)
    ns.Set("professionRecipeCatalogExpandedByCharacter", copy, true)
    if ns.RequestPresentationRefresh then
        ns.RequestPresentationRefresh("crafted gear expansion")
    elseif ns.RequestRefresh then
        ns.RequestRefresh(false, "crafted gear expansion")
    end
end

local function CraftedGearMaterialsExpansionKey(skillLineID, itemID)
    return string.format("%s:%s:crafted-gear-materials:%s",
        tostring(ns.CharacterKey()), tostring(skillLineID), tostring(itemID))
end

local function CraftedGearMaterialsExpanded(skillLineID, itemID)
    local source = ns.Get("professionRecipeCatalogExpandedByCharacter")
    return type(source) == "table"
        and source[CraftedGearMaterialsExpansionKey(skillLineID, itemID)] == true
end

local function ToggleCraftedGearMaterials(skillLineID, itemID)
    local source = ns.Get("professionRecipeCatalogExpandedByCharacter")
    local copy = {}
    if type(source) == "table" then
        for key, value in pairs(source) do copy[key] = value end
    end
    local key = CraftedGearMaterialsExpansionKey(skillLineID, itemID)
    copy[key] = not (copy[key] == true)
    ns.Set("professionRecipeCatalogExpandedByCharacter", copy, true)
    if ns.RequestPresentationRefresh then
        ns.RequestPresentationRefresh("crafted gear materials")
    elseif ns.RequestRefresh then
        ns.RequestRefresh(false, "crafted gear materials")
    end
end

local function CookingFoodExpansionKey()
    return tostring(ns.CharacterKey()) .. ":185:best-well-fed-food"
end

local function CookingFoodExpanded()
    local source = ns.Get("professionRecipeCatalogExpandedByCharacter")
    return type(source) == "table" and source[CookingFoodExpansionKey()] == true
end

local function ToggleCookingFood()
    local source = ns.Get("professionRecipeCatalogExpandedByCharacter")
    local copy = {}
    if type(source) == "table" then
        for key, value in pairs(source) do copy[key] = value end
    end
    local key = CookingFoodExpansionKey()
    copy[key] = not (copy[key] == true)
    ns.Set("professionRecipeCatalogExpandedByCharacter", copy, true)
    if ns.RequestPresentationRefresh then
        ns.RequestPresentationRefresh("best cooking food expansion")
    elseif ns.RequestRefresh then
        ns.RequestRefresh(false, "best cooking food expansion")
    end
end

local function MiningProgressExpansionKey()
    return tostring(ns.CharacterKey()) .. ":186:mining-progression-zones"
end

local function MiningProgressExpanded()
    local source = ns.Get("professionRecipeCatalogExpandedByCharacter")
    return type(source) == "table" and source[MiningProgressExpansionKey()] == true
end

local function ToggleMiningProgress()
    local source = ns.Get("professionRecipeCatalogExpandedByCharacter")
    local copy = {}
    if type(source) == "table" then
        for key, value in pairs(source) do copy[key] = value end
    end
    local key = MiningProgressExpansionKey()
    copy[key] = not (copy[key] == true)
    ns.Set("professionRecipeCatalogExpandedByCharacter", copy, true)
    if ns.RequestPresentationRefresh then
        ns.RequestPresentationRefresh("mining progression expansion")
    elseif ns.RequestRefresh then
        ns.RequestRefresh(false, "mining progression expansion")
    end
end

local function LocalMiningExpansionKey(mapID)
    return string.format("%s:186:mining-deposits:%s",
        tostring(ns.CharacterKey()), tostring(mapID or 0))
end

local function LocalMiningExpanded(mapID)
    local source = ns.Get("professionRecipeCatalogExpandedByCharacter")
    return type(source) == "table" and source[LocalMiningExpansionKey(mapID)] == true
end

local function ToggleLocalMining(mapID)
    local source = ns.Get("professionRecipeCatalogExpandedByCharacter")
    local copy = {}
    if type(source) == "table" then
        for key, value in pairs(source) do copy[key] = value end
    end
    local key = LocalMiningExpansionKey(mapID)
    copy[key] = not (copy[key] == true)
    ns.Set("professionRecipeCatalogExpandedByCharacter", copy, true)
    if ns.RequestPresentationRefresh then
        ns.RequestPresentationRefresh("local mining expansion")
    elseif ns.RequestRefresh then
        ns.RequestRefresh(false, "local mining expansion")
    end
end

local function ObservedFishingExpansionKey(mapID, itemID)
    local key = string.format("%s:356:observed-catches:%s",
        tostring(ns.CharacterKey()), tostring(mapID or 0))
    return itemID and (key .. ":" .. tostring(itemID)) or key
end

local function ObservedFishingExpanded(mapID, itemID)
    local source = ns.Get("professionRecipeCatalogExpandedByCharacter")
    return type(source) == "table" and source[ObservedFishingExpansionKey(mapID, itemID)] == true
end

local function ToggleObservedFishing(mapID, itemID)
    local source = ns.Get("professionRecipeCatalogExpandedByCharacter")
    local copy = {}
    if type(source) == "table" then
        for key, value in pairs(source) do copy[key] = value end
    end
    local key = ObservedFishingExpansionKey(mapID, itemID)
    copy[key] = not (copy[key] == true)
    ns.Set("professionRecipeCatalogExpandedByCharacter", copy, true)
    if ns.RequestPresentationRefresh then
        ns.RequestPresentationRefresh("observed fishing expansion")
    elseif ns.RequestRefresh then
        ns.RequestRefresh(false, "observed fishing expansion")
    end
end

local function CleanTrainerTooltipText(value)
    if type(value) ~= "string" or (_G.issecretvalue and _G.issecretvalue(value)) then return "" end
    return value:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", "")
end

local function TrainerTooltipText(index, serviceName)
    local parts, seen = {}, {}
    local function Add(value)
        local text = CleanTrainerTooltipText(value)
        if text ~= "" and text ~= serviceName and not seen[text] then
            parts[#parts + 1] = text
            seen[text] = true
        end
    end
    if C_TooltipInfo and C_TooltipInfo.GetTrainerService then
        local ok, tooltip = pcall(C_TooltipInfo.GetTrainerService, index)
        if ok and type(tooltip) == "table" and not (_G.issecretvalue and _G.issecretvalue(tooltip)) then
            for _, line in ipairs(tooltip.lines or {}) do
                if type(line) == "table" and not (_G.issecretvalue and _G.issecretvalue(line)) then
                    Add(line.leftText)
                    Add(line.rightText)
                end
                if ns.YieldForBudget then ns.YieldForBudget() end
            end
        end
    end
    if #parts == 0 and type(GetTrainerServiceDescription) == "function" then
        local ok, description = pcall(GetTrainerServiceDescription, index)
        description = ok and CleanTrainerTooltipText(description) or ""
        if description ~= "" then parts[1] = description end
    end
    return #parts > 0 and table.concat(parts, "\n") or nil
end

NormalizeProfessionName = function(value)
    if type(value) ~= "string" or (_G.issecretvalue and _G.issecretvalue(value)) then return nil end
    return value:lower():gsub("^%s+", ""):gsub("%s+$", "")
end

local function MatchProfession(professions, value)
    local wanted = NormalizeProfessionName(value)
    if not wanted then return nil end
    for i = 1, #professions do
        local profession = professions[i]
        local name = NormalizeProfessionName(profession.name)
        if name and (wanted == name or wanted:find(name, 1, true)) then return profession end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
end

local function TrainerServiceProfession(index, serviceName, professions)
    if type(GetTrainerServiceSkillReq) == "function" then
        local ok, skillName, rank = pcall(GetTrainerServiceSkillReq, index)
        if ok then
            local profession = MatchProfession(professions, skillName)
            if profession then return profession, tonumber(rank) or 0 end
        end
    end
    if type(GetTrainerServiceSkillLine) == "function" then
        local ok, skillName = pcall(GetTrainerServiceSkillLine, index)
        if ok then
            local profession = MatchProfession(professions, skillName)
            if profession then return profession, 0 end
        end
    end
    return MatchProfession(professions, serviceName), 0
end

local function TrainerService(index, includeTooltip)
    if type(GetTrainerServiceInfo) ~= "function" then return nil end
    local ok, name, second, third = pcall(GetTrainerServiceInfo, index)
    if not ok or type(name) ~= "string" or (_G.issecretvalue and _G.issecretvalue(name)) then return nil end

    local serviceType, subText, icon
    if second == "available" or second == "unavailable" or second == "used" or second == "header" then
        serviceType, icon = second, third
    else
        subText, serviceType = second, third
        if type(GetTrainerServiceIcon) == "function" then
            local iconOK, value = pcall(GetTrainerServiceIcon, index)
            if iconOK and not (_G.issecretvalue and _G.issecretvalue(value)) then icon = value end
        end
    end
    if type(subText) ~= "string" or (_G.issecretvalue and _G.issecretvalue(subText)) then subText = nil end
    if type(icon) ~= "number" and type(icon) ~= "string" then icon = nil end

    local cost, isProfession = 0, false
    if type(GetTrainerServiceCost) == "function" then
        local costOK, value, professionService = pcall(GetTrainerServiceCost, index)
        if costOK then
            if not (_G.issecretvalue and _G.issecretvalue(value)) then cost = math.max(0, tonumber(value) or 0) end
            isProfession = professionService == true
        end
    end
    local service = {
        name = name,
        subText = subText,
        serviceType = serviceType,
        icon = icon,
        cost = cost,
        isProfession = isProfession,
        trainerIndex = index,
    }
    if includeTooltip then service.tooltipText = TrainerTooltipText(index, service.name) end
    return service
end

local PROFESSION_RANK_NAMES = { "apprentice", "journeyman", "expert", "artisan", "master" }
local function IsProfessionRankService(service, profession, stepIndex)
    if service.isProfession or service.trainerIndex == stepIndex then return true end
    local serviceName = NormalizeProfessionName(service.name) or ""
    local professionName = NormalizeProfessionName(profession.name) or ""
    if professionName == "" or not serviceName:find(professionName, 1, true) then return false end
    for i = 1, #PROFESSION_RANK_NAMES do
        if serviceName:find(PROFESSION_RANK_NAMES[i], 1, true) then return true end
    end
    return false
end

function ns.ScanProfessionTrainer()
    if not ns.Get("showProfessionTrainerRecipes") or ns.IsCombatRestricted() then return false end
    if type(IsTradeskillTrainer) ~= "function" or type(GetNumTrainerServices) ~= "function" then return false end
    local tradeOK, isTrade = pcall(IsTradeskillTrainer)
    if not tradeOK or not isTrade then return false end
    if type(GetTrainerServiceTypeFilter) == "function" then
        local filterOK, showingAvailable = pcall(GetTrainerServiceTypeFilter, "available")
        if filterOK and showingAvailable == false then return false end
    end

    local countOK, count = pcall(GetNumTrainerServices)
    if not countOK then return false end
    count = math.max(0, math.floor(tonumber(count) or 0))
    local stepIndex
    if type(GetTrainerServiceStepIndex) == "function" then
        local stepOK, value = pcall(GetTrainerServiceStepIndex)
        if stepOK then stepIndex = tonumber(value) end
    end

    local professions = ProfessionList()
    local buckets = {}
    for index = 1, count do
        local service = TrainerService(index, false)
        if service then
            local profession, requiredSkill = TrainerServiceProfession(index, service.name, professions)
            if profession and TRAINER_PROFESSIONS[profession.skillLineID] then
                local cacheKey = tostring(profession.skillLineID)
                local bucket = buckets[cacheKey]
                if not bucket then
                    bucket = { profession = profession, services = {}, total = 0 }
                    buckets[cacheKey] = bucket
                end
                if (service.serviceType == "available" or service.serviceType == "unavailable")
                    and not IsProfessionRankService(service, profession, stepIndex) then
                    service.requiredSkill = requiredSkill
                    service.icon = service.icon or profession.icon
                    bucket.services[#bucket.services + 1] = service
                    bucket.total = bucket.total + service.cost
                end
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    if not next(buckets) then return false end

    local trainerName = UnitName and UnitName("npc")
    if type(trainerName) ~= "string" or (_G.issecretvalue and _G.issecretvalue(trainerName)) then
        trainerName = "Profession trainer"
    end
    local db = ns.DB()
    if type(db.professionTrainerCache) ~= "table" then db.professionTrainerCache = {} end
    local characterKey = ns.CharacterKey()
    if type(db.professionTrainerCache[characterKey]) ~= "table" then db.professionTrainerCache[characterKey] = {} end
    local character = db.professionTrainerCache[characterKey]
    local changed = false
    for cacheKey, bucket in pairs(buckets) do
        ns.BudgetedSort(bucket.services, function(a, b)
            if a.requiredSkill ~= b.requiredSkill then return a.requiredSkill < b.requiredSkill end
            if a.name ~= b.name then return a.name < b.name end
            return (a.cost or 0) < (b.cost or 0)
        end)
        local signatureParts = {}
        for _, service in ipairs(bucket.services) do
            signatureParts[#signatureParts + 1] = table.concat({
                service.name or "", service.subText or "", service.requiredSkill or 0,
                service.cost or 0, service.serviceType or "",
            }, "\031")
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
        local signature = table.concat(signatureParts, "\030")
        local previous = character[cacheKey]
        if not (type(previous) == "table" and previous.cacheVersion == TRAINER_CACHE_VERSION
            and previous.signature == signature and previous.rank == bucket.profession.rank) then
            for _, service in ipairs(bucket.services) do
                service.tooltipText = TrainerTooltipText(service.trainerIndex, service.name)
                if ns.YieldForBudget then ns.YieldForBudget() end
            end
            character[cacheKey] = {
                cacheVersion = TRAINER_CACHE_VERSION,
                signature = signature,
                professionName = bucket.profession.name,
                rank = bucket.profession.rank,
                trainerName = trainerName,
                services = bucket.services,
                total = bucket.total,
                scannedAt = time and time() or 0,
            }
            changed = true
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return changed
end

local function ShowLiveTrainerTooltip(owner, service)
    if not (owner and service and service.trainerIndex and GameTooltip and GameTooltip.SetTrainerService) then return false end
    if type(IsTradeskillTrainer) ~= "function" or type(GetNumTrainerServices) ~= "function"
        or type(GetTrainerServiceInfo) ~= "function" then return false end
    local tradeOK, isTrade = pcall(IsTradeskillTrainer)
    if not tradeOK or not isTrade then return false end
    local countOK, count = pcall(GetNumTrainerServices)
    if not countOK or service.trainerIndex > (tonumber(count) or 0) then return false end
    local infoOK, currentName = pcall(GetTrainerServiceInfo, service.trainerIndex)
    if not infoOK or currentName ~= service.name then return false end
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT", 35)
    local tooltipOK = pcall(GameTooltip.SetTrainerService, GameTooltip, service.trainerIndex)
    if not tooltipOK then return false end
    GameTooltip:Show()
    return true
end

local function RecipeBelongsToProfession(recipeID, skillLineID)
    local recipeSkillLine, rootSkillLine = RecipeProfessionIDs(recipeID)
    if not recipeSkillLine and not rootSkillLine then return true end
    skillLineID = PublicNumber(skillLineID)
    return recipeSkillLine == skillLineID or rootSkillLine == skillLineID
end

local function OpenPlayerProfession()
    if ns.IsCombatRestricted() or not (C_TradeSkillUI and C_TradeSkillUI.GetBaseProfessionInfo
        and (C_TradeSkillUI.GetAllRecipeIDs or C_TradeSkillUI.GetFilteredRecipeIDs) and C_TradeSkillUI.GetRecipeInfo
        and C_TradeSkillUI.GetRecipeSchematic) then return false end
    if C_TradeSkillUI.IsTradeSkillReady then
        local ok, ready = pcall(C_TradeSkillUI.IsTradeSkillReady)
        if not ok or not ready then return false end
    end
    for _, name in ipairs({ "IsNPCCrafting", "IsTradeSkillLinked", "IsTradeSkillGuild" }) do
        if C_TradeSkillUI[name] then
            local ok, value = pcall(C_TradeSkillUI[name])
            if not ok or value then return false end
        end
    end

    local ok, base = pcall(C_TradeSkillUI.GetBaseProfessionInfo)
    if not ok or type(base) ~= "table" then return false end
    local professionName = base.parentProfessionName or base.professionName
    local reportedProfessionID = PublicNumber(base.professionID)
    local skillLineID = reportedProfessionID or PublicNumber(base.parentProfessionID or base.profession)
    local profession = FindProfession(nil, professionName) or FindProfession(skillLineID, nil)
    if not profession then return false end
    if reportedProfessionID and PublicNumber(profession.skillLineID) ~= reportedProfessionID then return false end
    return profession
end

function ns.ScanProfessionRecipes(auditExisting)
    local profession = OpenPlayerProfession()
    if not profession then return false end
    local skillLineID = profession.skillLineID
    local revision = learnedRevisions[skillLineID]
    local function StillCurrent()
        local current = OpenPlayerProfession()
        return current and current.skillLineID == skillLineID and revision == learnedRevisions[skillLineID]
    end

    local existing = RecipeCache(skillLineID, profession.name)
    local auditKey = tostring(ns.CharacterKey()) .. ":" .. tostring(skillLineID)
    local previousAudit = auditedRecipeCaches[auditKey]
    local shouldAudit = previousAudit == "retry" or (auditExisting == true and previousAudit ~= true)
    if existing and existing.dirty ~= true and not shouldAudit then
        -- The recipe snapshot is already durable SavedVariables data. Opening
        -- the same profession is not evidence that its learned recipes changed.
        existing.rank = profession.rank
        return false
    end

    local recipeIDs = {}
    local gotIDs, returned
    if C_TradeSkillUI.GetAllRecipeIDs then
        gotIDs, returned = pcall(C_TradeSkillUI.GetAllRecipeIDs)
    else
        gotIDs, returned = pcall(C_TradeSkillUI.GetFilteredRecipeIDs, recipeIDs)
    end
    if not gotIDs then return false end
    if type(returned) == "table" then recipeIDs = returned end
    if #recipeIDs == 0 then return false end

    -- If an entry is still loading, allow one retry on a list update, then
    -- wait for the next opening. Never poll or loop on an unavailable ID.
    local incomplete = false
    local function ReadInfo(recipeID)
        local ok, info = pcall(C_TradeSkillUI.GetRecipeInfo, recipeID)
        if ok and type(info) == "table" then return info end
        incomplete = true
    end
    local function FinishAudit()
        if not incomplete then
            auditedRecipeCaches[auditKey] = true
        elseif previousAudit == "retry" then
            auditedRecipeCaches[auditKey] = nil
        else
            auditedRecipeCaches[auditKey] = "retry"
        end
    end

    if existing and existing.dirty ~= true and shouldAudit then
        -- Persistent snapshots avoid repeating the expensive schematic scan on
        -- every profession-window event. Once per login, compare only the
        -- authoritative learned flags, including recipes with missing results.
        local needsScan = false
        for i = 1, #recipeIDs do
            local recipeID = recipeIDs[i]
            local info = ReadInfo(recipeID)
            local saved = existing.recipes and existing.recipes[tostring(recipeID)]
            if info and (info.learned or saved) and RecipeBelongsToProfession(recipeID, skillLineID) then
                local missingProduct = saved and not saved.resultItemID and ns.GetCatalogRecipeBySpell(skillLineID, recipeID)
                if (info.learned and (not saved or missingProduct)) or (info.learned == false and saved) then
                    needsScan = true
                    break
                end
            end
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
        if not StillCurrent() then return false end
        if not needsScan then
            FinishAudit()
            existing.rank = profession.rank
            return false
        end
    end

    -- Every scan is a full snapshot of the open profession. Never merge it with
    -- an older cache, since stale recipes may belong to a different profession.
    local cache = { recipes = {} }

    local learnedCount = 0
    for i = 1, #recipeIDs do
        local recipeID = recipeIDs[i]
        local info = ReadInfo(recipeID)
        if (not info or info.learned == nil)
            and existing and existing.recipes and existing.recipes[tostring(recipeID)] then
            incomplete = true
            FinishAudit()
            return false
        end
        if info and info.learned then
            if RecipeBelongsToProfession(recipeID, skillLineID) then
                local schematicOK, schematic = pcall(C_TradeSkillUI.GetRecipeSchematic, recipeID, false)
                -- A learned flag can arrive before the schematic or item link.
                if not schematicOK or type(schematic) ~= "table" then schematic = {} end
                local reagents = {}
                local slots = schematic.reagentSlotSchematics or {}
                for j = 1, #slots do
                    local slot = slots[j]
                    local first = slot.reagents and slot.reagents[1]
                    local basicType = Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Basic
                    local modifyingType = Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Modifying
                    local regular = (not basicType) or slot.reagentType == basicType
                        or (slot.reagentType == modifyingType and slot.required)
                    local reagentID = regular and first and tonumber(first.itemID)
                    local quantity = tonumber(slot.quantityRequired) or 0
                    if reagentID and quantity > 0 then
                        reagents[#reagents + 1] = {
                            itemID = reagentID,
                            name = ItemName(reagentID),
                            quantity = quantity,
                        }
                    end
                    if ns.YieldForBudget then ns.YieldForBudget() end
                end

                local resultLink
                if C_TradeSkillUI.GetRecipeItemLink then
                    local resultOK, value = pcall(C_TradeSkillUI.GetRecipeItemLink, recipeID)
                    if resultOK then resultLink = value end
                end
                local resultItemID = ItemID(resultLink) or PublicNumber(schematic.outputItemID)
                local resultIcon
                if resultItemID and C_Item and C_Item.GetItemInfoInstant then
                    local instantOK, _, _, _, _, icon = pcall(C_Item.GetItemInfoInstant, resultItemID)
                    if instantOK then resultIcon = icon end
                end
                local recipe = {
                    recipeID = recipeID,
                    name = info.name or (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(recipeID)) or ("Recipe " .. tostring(recipeID)),
                    icon = info.icon or info.iconID or resultIcon or profession.icon,
                    difficulty = DifficultyRank(info.relativeDifficulty),
                    numSkillUps = tonumber(info.numSkillUps) or 1,
                    reagents = reagents,
                    resultItemID = resultItemID,
                }
                if not resultItemID or resultItemID <= 0 or #reagents == 0 then
                    FillRecipeDetails(recipe, ns.GetCatalogRecipeBySpell(skillLineID, recipeID))
                end
                cache.recipes[tostring(recipeID)] = recipe
                learnedCount = learnedCount + 1
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end

    -- A scan can yield while the panel closes, switches professions or a
    -- new lesson arrives. Do not overwrite newer knowledge with an old scan.
    if not StillCurrent() then return false end
    cache.scannedAt = time and time() or 0
    cache.learnedCount = learnedCount
    SaveRecipeCache(profession, cache)
    FinishAudit()
    return learnedCount > 0 or existing ~= nil
end

local function GatheringEntries(mapID, kind)
    if kind ~= "herb" and kind ~= "ore" and kind ~= "fish" then return nil end
    local catalog = ns.GatheringCatalog
    local zoneData = catalog and catalog.zones and mapID and catalog.zones[mapID]
    local entries = zoneData and zoneData[kind]
    if type(entries) ~= "table" or #entries == 0 then return nil end
    return entries
end

local function GatheringSummary(mapID, kind)
    local entries = GatheringEntries(mapID, kind)
    if not entries then return nil end
    local parts = {}
    local shown = math.min(3, #entries)
    for i = 1, shown do
        local node = entries[i]
        parts[#parts + 1] = string.format("%s (%d)", node.name, node.count)
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    local more = #entries - shown
    local suffix = more > 0 and string.format(" +%d more", more) or ""
    return table.concat(parts, ", ") .. suffix .. " • known locations, most to least."
end

local miningZoneNameCache = {}

local function MiningZoneName(mapID)
    mapID = tonumber(mapID)
    if not mapID then return nil end
    if miningZoneNameCache[mapID] then return miningZoneNameCache[mapID] end
    local name
    if C_Map and C_Map.GetMapInfo then
        local ok, info = pcall(C_Map.GetMapInfo, mapID)
        if ok and type(info) == "table" and type(info.name) == "string" and info.name ~= "" then
            name = info.name
        end
    end
    -- Do not cache a miss during early login; map data may become available
    -- before the next provider generation.
    if name then miningZoneNameCache[mapID] = name end
    return name
end

local function MiningProgressStage(rank)
    local selected = MINING_PROGRESS_STAGES[1]
    for index = 1, #MINING_PROGRESS_STAGES do
        local stage = MINING_PROGRESS_STAGES[index]
        if rank < stage.skill then break end
        selected = stage
    end
    return selected
end

local function NextMiningUnlock(rank)
    for index = 1, #MINING_PROGRESS_UNLOCKS do
        local unlock = MINING_PROGRESS_UNLOCKS[index]
        if unlock.skill > rank then return unlock end
    end
end

local function MiningZonesForNode(nodeKey)
    local results = {}
    local catalog = ns.GatheringCatalog
    local zones = catalog and catalog.zones
    if type(zones) ~= "table" then return results end
    local faction = UnitFactionGroup and UnitFactionGroup("player") or nil
    local excluded = OPPOSING_FACTION_MINING_ZONES[faction] or {}
    for mapID, zoneData in pairs(zones) do
        mapID = tonumber(mapID)
        if mapID and not CITY_MAPS[mapID] and not excluded[mapID] then
            local ore = type(zoneData) == "table" and zoneData.ore or nil
            for index = 1, #(type(ore) == "table" and ore or {}) do
                local node = ore[index]
                if node.key == nodeKey and (tonumber(node.count) or 0) > 0 then
                    local name = MiningZoneName(mapID)
                    if name then
                        results[#results + 1] = {
                            mapID = mapID,
                            name = name,
                            count = tonumber(node.count) or 0,
                        }
                    end
                    break
                end
                if ns.YieldForBudget then ns.YieldForBudget() end
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    ns.BudgetedSort(results, function(a, b)
        if a.count ~= b.count then return a.count > b.count end
        return a.name < b.name
    end)
    return results
end

local function AddMiningProgression(rows, profession, mapID)
    if not ns.Get("showProfessionProgress") then return end
    local rank = tonumber(profession.rank) or 0
    local maxRank = tonumber(profession.maxRank) or 0
    -- The rank-plan row is the useful action at a hard cap. Resume mining
    -- guidance after the player learns the next profession rank.
    if maxRank > 0 and rank >= maxRank then return end

    local stage = MiningProgressStage(rank)
    local zones = stage and MiningZonesForNode(stage.key) or {}
    if not stage or #zones == 0 then return end

    local nextUnlock = NextMiningUnlock(rank)
    local topZone = zones[1]
    local currentZone
    for index = 1, #zones do
        if zones[index].mapID == tonumber(mapID) then
            currentZone = zones[index]
            break
        end
    end

    local detail = string.format("%s: %d known locations", topZone.name, topZone.count)

    local tooltip = string.format("Mine %s to improve Mining.", stage.name)
    if currentZone then
        tooltip = tooltip .. string.format("\n%s has %d known %s location%s.",
            currentZone.name, currentZone.count, stage.name:gsub("s$", ""),
            currentZone.count == 1 and "" or "s")
    end

    local function ExpandedNow() return MiningProgressExpanded() end
    rows[#rows + 1] = {
        key = "mining-progression",
        label = function()
            return string.format("%s Mine %s to improve skill",
                ExpandedNow() and "−" or "+", stage.name)
        end,
        detail = detail,
        tooltip = tooltip,
        clickHint = function()
            return ExpandedNow() and "Click to collapse recommended mining zones."
                or "Click to show recommended mining zones."
        end,
        onClick = ToggleMiningProgress,
        disclosure = true,
        expanded = ExpandedNow,
        state = currentZone and "ready" or "info",
        icon = MiningItemIcon(stage, profession.icon),
    }

    local nodeName = stage.name:gsub("s$", "")
    for index = 1, math.min(5, #zones) do
        local zone = zones[index]
        rows[#rows + 1] = {
            key = string.format("mining-progression-zone-%d", zone.mapID),
            label = zone.name,
            detail = string.format("%d known %s location%s", zone.count,
                nodeName, zone.count == 1 and "" or "s"),
            tooltip = string.format("%s has %d recorded %s location%s. These are known node positions, not guaranteed live spawns.",
                zone.name, zone.count, nodeName, zone.count == 1 and "" or "s"),
            state = zone.mapID == tonumber(mapID) and "ready" or "info",
            icon = profession.icon,
            indentLevel = 1,
            visible = ExpandedNow,
        }
    end

    if nextUnlock and (maxRank <= 0 or nextUnlock.skill <= maxRank) then
        local remaining = nextUnlock.skill - rank
        rows[#rows + 1] = {
            key = string.format("mining-next-unlock-%d", nextUnlock.skill),
            label = nextUnlock.label,
            detail = string.format("Requires %d Mining • %d skill point%s away.",
                nextUnlock.skill, remaining, remaining == 1 and "" or "s"),
            tooltip = nextUnlock.node and string.format("Available at %d Mining.", nextUnlock.skill) or nil,
            spellID = nextUnlock.spellID,
            state = remaining <= 10 and "warning" or "info",
            icon = MiningItemIcon(nextUnlock, profession.icon),
        }
    end
end

local function ItemTooltip(itemID, clickHint)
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

local function AddContainerContents(rows, row, mapID, item, name, displayName, fallbackIcon)
    local contents = item.contents
    if not (contents and contents.items and next(contents.items)) then return end
    local function ExpandedNow() return ObservedFishingExpanded(mapID, item.itemID) end
    local function Visible() return ObservedFishingExpanded(mapID) and ExpandedNow() end
    row.disclosure = true
    row.expanded = ExpandedNow
    row.label = function() return (ExpandedNow() and "− " or "+ ") .. name end
    row.onClick = function() ToggleObservedFishing(mapID, item.itemID) end
    row.clickHint = function() return ExpandedNow() and "Click to hide contents." or "Click to show contents." end
    local found = {}
    for _, loot in pairs(contents.items) do found[#found + 1] = loot end
    ns.BudgetedSort(found, function(a, b)
        if a.windows ~= b.windows then return a.windows > b.windows end
        return tostring(a.name or a.itemID) < tostring(b.name or b.itemID)
    end)
    for _, loot in ipairs(found) do
        rows[#rows + 1] = {
            key = row.key .. "-contents-" .. tostring(loot.itemID),
            label = string.format("%dx %s", loot.count, displayName(loot)),
            detail = contents.windows == 1 and ("Found in " .. name)
                or string.format("Found in %d of %d containers", loot.windows, contents.windows),
            icon = MiningItemIcon(loot, fallbackIcon),
            tooltipFunc = ItemTooltip(loot.itemID),
            state = "info",
            indentLevel = 2,
            visible = Visible,
        }
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
end

local function ObservedGatheringSummary(mapID, kind, zoneName, fallbackIcon)
    if not ns.Get("showObservedGathering") or not ns.GetObservedGathering then return nil end
    local bucketKind = kind == "fish" and "fishing" or kind == "skin" and "skinning" or nil
    if not bucketKind then return nil end
    local bucket = ns.GetObservedGathering(mapID, bucketKind)
    if not bucket or type(bucket.items) ~= "table" or (tonumber(bucket.windows) or 0) <= 0 then return nil end
    local windows = tonumber(bucket.windows)
    local zoneLabel = type(zoneName) == "string" and zoneName ~= "" and zoneName or "this zone"
    local function ObservationCount(item)
        if bucketKind == "fishing" then return ns.ObservedCatchCount(item, windows) end
        return tonumber(item.count) or 0
    end
    local items = {}
    for _, item in pairs(bucket.items) do
        if type(item) == "table" and tonumber(item.itemID) then items[#items + 1] = item end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    ns.BudgetedSort(items, function(a, b)
        local aCount, bCount = ObservationCount(a), ObservationCount(b)
        if aCount ~= bCount then return aCount > bCount end
        return tostring(a.name or a.itemID) < tostring(b.name or b.itemID)
    end)
    if #items == 0 then return nil end
    local function DisplayName(item)
        local name = ItemName(item.itemID)
        if name:match("^Item %d+$") and item.name then name = item.name end
        return name
    end
    local parts = {}
    for index = 1, math.min(3, #items) do
        local item = items[index]
        parts[#parts + 1] = string.format("%s ×%d", DisplayName(item), ObservationCount(item))
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    if #items > 3 then parts[#parts + 1] = string.format("+%d more", #items - 3) end
    local sampleLabel = bucketKind == "fishing"
        and (windows == 1 and "catch" or "catches")
        or (windows == 1 and "skinning window" or "skinning windows")
    local itemSummary = table.concat(parts, ", ")
    local detail = bucketKind == "fishing"
        and string.format("%d local %s recorded.", windows, sampleLabel)
        or string.format("%s • %d local %s recorded.", itemSummary, windows, sampleLabel)
    local tooltip
    local childRows
    if bucketKind == "fishing" then
        local catchLines = {}
        local function ExpandedNow() return ObservedFishingExpanded(mapID) end
        childRows = {}
        for index = 1, #items do
            local item = items[index]
            local observedWindows = ObservationCount(item)
            local name = DisplayName(item)
            local percentage = observedWindows / windows * 100
            catchLines[#catchLines + 1] = string.format("%dx %s • %.1f%%",
                observedWindows, name, percentage)
            local row = {
                key = string.format("observed-356-%s-%s", tostring(mapID or 0), tostring(item.itemID)),
                label = name,
                detail = string.format("%d caught • %.1f%% of catches",
                    observedWindows, percentage),
                rightClickHint = "Right-click to remove one incorrect catch.",
                onRightClick = not item.contents and function()
                    ns.ConfirmRemoveObservedCatch(mapID, item, name, zoneLabel)
                end or nil,
                state = "info",
                icon = MiningItemIcon(item, fallbackIcon),
                indentLevel = 1,
                visible = ExpandedNow,
            }
            childRows[#childRows + 1] = row
            AddContainerContents(childRows, row, mapID, item, name, DisplayName, fallbackIcon)
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
        local unassigned = bucket.unassignedLoot
        if unassigned then
            childRows[#childRows + 1] = {
                key = "observed-356-unassigned-" .. tostring(mapID),
                label = "Container loot",
                detail = DisplayName(unassigned) .. " • Choose a source",
                tooltip = "Select the container you opened, or mark this as a direct catch.",
                icon = MiningItemIcon(unassigned, fallbackIcon),
                visible = ExpandedNow,
                indentLevel = 1,
                state = "info",
                onClick = function(owner) ns.AssignFishingLoot(owner, mapID, unassigned) end,
                clickHint = "Click to choose a source.",
            }
        end
        tooltip = table.concat(catchLines, "\n")
    else
        tooltip = string.format("Account-wide observations recorded by Adventure Tracker in this zone. Sample: %d %s. This history stays local and is never uploaded.",
            windows, sampleLabel)
    end
    local summary = {
        label = bucketKind == "fishing" and function()
            return string.format("%s Observed catches in %s",
                ObservedFishingExpanded(mapID) and "−" or "+", zoneLabel)
        end or "Observed skinning materials",
        detail = detail,
        tooltip = tooltip,
    }
    if bucketKind == "fishing" then
        local function ExpandedNow() return ObservedFishingExpanded(mapID) end
        summary.onClick = function() ToggleObservedFishing(mapID) end
        summary.clickHint = function()
            return ExpandedNow() and "Click to hide observed catches."
                or "Click to show observed catches."
        end
        summary.disclosure = true
        summary.expanded = ExpandedNow
    end
    return summary, childRows
end

local function FishingOpportunityRow(profession, zoneName, summary)
    if not ns.GetFishingSkillRecommendation then return nil end
    local target, source, minimum, minimumSource, recommendedWater = ns.GetFishingSkillRecommendation(zoneName)
    local current = (tonumber(profession.rank) or 0) + (tonumber(profession.rankBonus) or 0)
    local zoneLabel = type(zoneName) == "string" and zoneName ~= "" and zoneName or "this zone"
    if not target then
        return {
            key = "local-356",
            label = recommendedWater and ("Try fishing at " .. recommendedWater)
                or (summary and "Fish found; suitability unknown" or "Fishing suitability unknown"),
            detail = string.format("Fishing conditions are unknown in %s.", zoneLabel),
            state = "unknown",
            icon = profession.icon,
        }
    end
    local gap = math.max(0, target - current)
    local label, state, detail, tooltip
    if minimum and current < minimum then
        label = recommendedWater and ("Build skill before fishing at " .. recommendedWater)
            or "Fishing is too low here"
        state = "missing"
        local minimumGap = minimum - current
        detail = string.format("About %d more effective Fishing is needed to catch anything here.", minimumGap)
        tooltip = string.format("A lure or Fishing equipment can supply the %d effective skill needed here.", minimumGap)
    elseif gap > 0 then
        label = recommendedWater and ("Try fishing at " .. recommendedWater)
            or "Fishing is possible here"
        state = "warning"
        detail = string.format("Fish can get away • Gain %d effective Fishing or use a lure.", gap)
        tooltip = string.format("A lure or Fishing equipment can close the %d-point gap and stop fish from escaping.", gap)
    else
        label = recommendedWater and ("Fish at " .. recommendedWater) or ("Fishing in " .. zoneLabel)
        state = "ready"
        detail = "You'll catch everything you fish here."
    end
    return {
        key = "local-356",
        label = label,
        detail = detail,
        tooltip = tooltip,
        state = state,
        icon = profession.icon,
    }
end

local function AddLocalOpportunity(rows, profession, mapID, zoneName, includeObserved)
    if not ns.Get("showProfessionZoneHints") or not GATHERING_HINTS[profession.skillLineID] then return end
    local kind = GATHERING_KINDS[profession.skillLineID]
    local summary = profession.skillLineID ~= 186 and GatheringSummary(mapID, kind) or nil
    local row
    local childRows
    if profession.skillLineID == 356 then
        row = FishingOpportunityRow(profession, zoneName, summary)
    elseif profession.skillLineID == 186 then
        -- City node records are usually incidental or unreachable, and a
        -- generic reminder to watch the minimap does not help a miner.
        local sourceDeposits = GatheringEntries(mapID, "ore")
        if CITY_MAPS[tonumber(mapID)] or CITY_NAMES[zoneName] or not sourceDeposits then return end
        local deposits = {}
        for index = 1, #sourceDeposits do deposits[index] = sourceDeposits[index] end
        ns.BudgetedSort(deposits, function(a, b)
            local aCount, bCount = tonumber(a.count) or 0, tonumber(b.count) or 0
            if aCount ~= bCount then return aCount > bCount end
            return tostring(a.name or a.key) < tostring(b.name or b.key)
        end)
        local displayZone = zoneName or MiningZoneName(mapID) or "this zone"
        local function ExpandedNow() return LocalMiningExpanded(mapID) end
        row = {
            key = "local-186",
            label = function()
                return string.format("%s Mining Deposits in %s",
                    ExpandedNow() and "−" or "+", displayZone)
            end,
            detail = string.format("%d deposit type%s recorded.",
                #deposits, #deposits == 1 and "" or "s"),
            tooltip = "Expand to see local deposits ordered from most to least common.",
            clickHint = function()
                return ExpandedNow() and "Click to collapse local Mining deposits."
                    or "Click to show local Mining deposits."
            end,
            onClick = function() ToggleLocalMining(mapID) end,
            disclosure = true,
            expanded = ExpandedNow,
            state = "info",
            icon = profession.icon,
        }
        childRows = {}
        for index = 1, #deposits do
            local deposit = deposits[index]
            local rarity
            if #deposits == 1 then
                rarity = "Only deposit"
            elseif index == 1 then
                rarity = "Most common"
            elseif index == #deposits then
                rarity = "Rarest"
            elseif index <= math.ceil(#deposits / 2) then
                rarity = "Common"
            else
                rarity = "Less common"
            end
            childRows[#childRows + 1] = {
                key = string.format("local-186-%s", tostring(deposit.key or index)),
                label = deposit.name,
                detail = string.format("%s • %d known location%s", rarity,
                    tonumber(deposit.count) or 0, tonumber(deposit.count) == 1 and "" or "s"),
                tooltip = string.format("Relative rarity is based on recorded deposit locations in %s.", displayZone),
                state = "info",
                icon = profession.icon,
                indentLevel = 1,
                visible = ExpandedNow,
            }
        end
    else
        row = {
            key = "local-" .. tostring(profession.skillLineID),
            label = summary and "Available here" or "Local opportunities",
            detail = summary or GATHERING_HINTS[profession.skillLineID],
            state = "info",
            icon = profession.icon,
        }
    end
    if row then rows[#rows + 1] = row end
    for index = 1, #(childRows or {}) do rows[#rows + 1] = childRows[index] end
    if includeObserved then
        local observed, observedRows = ObservedGatheringSummary(mapID, kind, zoneName, profession.icon)
        if observed then
            observed.key = "observed-" .. tostring(profession.skillLineID)
            observed.state = "info"
            observed.icon = profession.icon
            rows[#rows + 1] = observed
            for index = 1, #(observedRows or {}) do rows[#rows + 1] = observedRows[index] end
        end
    end
end

local function OpenProfession(name)
    if InCombatLockdown and InCombatLockdown() then return end
    local profession = FindProfession(nil, name)
    if profession and C_TradeSkillUI and C_TradeSkillUI.OpenTradeSkill then
        pcall(C_TradeSkillUI.OpenTradeSkill, profession.skillLineID)
    end
end

-- Forever can leave a profession open without a selected subcategory.
-- Match the active profession before choosing a child, never a different
-- profession's tab. Let Blizzard select the recipe in its own list.
local function PrepareRecipeLine(api, skill, recipeID)
    if not (api.GetProfessionChildSkillLineID and api.SetProfessionChildSkillLineID
        and api.GetBaseProfessionInfo and api.GetProfessionInfoByRecipeID) then return end
    local current = api.GetBaseProfessionInfo()
    if not current or current.professionID ~= skill or api.GetProfessionChildSkillLineID() ~= 0 then return end
    local info = api.GetProfessionInfoByRecipeID(recipeID)
    if info and info.parentProfessionID == skill and (tonumber(info.professionID) or 0) > 0 then
        api.SetProfessionChildSkillLineID(info.professionID)
    end
end

local function OpenCraftRecipe(skill, recipeID)
    if ns.IsCombatRestricted() then return end
    local api = C_TradeSkillUI
    if not api then return end
    if api.OpenRecipe then
        if not ProfessionsFrame and ProfessionsFrame_LoadUI then pcall(ProfessionsFrame_LoadUI) end
        pcall(PrepareRecipeLine, api, skill, recipeID)
        local ok, opened = pcall(api.OpenRecipe, recipeID)
        if ok and opened ~= false then return end
    end
    if api.OpenTradeSkill then pcall(api.OpenTradeSkill, skill) end
end

local RECIPE_SHORTCUT_HINT = "Click the icon or right-click to open the recipe."
function ns.AddCraftRecipeShortcut(row, skill, recipeID)
    recipeID = tonumber(recipeID)
    if not (skill and recipeID and recipeID > 0) then return end
    local function Open() OpenCraftRecipe(skill, recipeID) end
    row.onIconClick, row.onRightClick = Open, Open
    row.rightClickHint = RECIPE_SHORTCUT_HINT
end

local function RankFact(profession)
    local wanted = RANK_FACT_INDEX[profession.maxRank]
    if not wanted then return nil end
    local found = 0
    for _, fact in ipairs(ns.GetPermanentProfessionTraining
        and ns.GetPermanentProfessionTraining(profession.skillLineID) or {}) do
        if fact.rank then
            found = found + 1
            if found == wanted then return fact end
        end
    end
end

local function RankGoal(profession)
    local base = RANK_GOALS[profession.maxRank]
    if not base then return nil end
    local fact = RankFact(profession)
    local guidance = RANK_ACQUISITION[profession.skillLineID]
    guidance = guidance and guidance[profession.maxRank]
    return {
        skill = fact and fact.learnAt or base.skill,
        level = fact and fact.level or base.level,
        name = base.name,
        nextCap = base.nextCap,
        acquisition = fact and fact.source or "trainer",
        itemID = fact and fact.teachingItemID or 0,
        guidance = guidance,
    }
end

local function EnchantingTrainer(cap, mapID)
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    local selected
    for _, trainer in ipairs(ENCHANTING_TRAINERS[cap] or {}) do
        if not trainer.faction or trainer.faction == faction then
            if trainer.mapID == mapID then return trainer end
            selected = selected or trainer
        end
    end
    return selected
end

local function RankSource(profession, goal, mapID)
    local guidance = goal and goal.guidance
    if guidance and guidance.source then
        if type(guidance.source) == "table" then
            local faction = UnitFactionGroup and UnitFactionGroup("player") or "Alliance"
            return guidance.source[faction] or guidance.source.Alliance or guidance.source.Horde
        end
        return guidance.source
    end
    if profession.skillLineID == 333 then return "an Enchanting trainer" end
    if profession.skillLineID == 164 and profession.maxRank == 225 then
        return "Brikk Keencraft in Booty Bay"
    elseif profession.skillLineID == 164 and profession.maxRank == 150
        and UnitFactionGroup and UnitFactionGroup("player") == "Alliance" and mapID == 1431 then
        return "Clarise Gnarltree in Darkshire"
    end
    local faction = UnitFactionGroup and UnitFactionGroup("player") or "Alliance"
    local destinations = TRAINER_DESTINATIONS[profession.skillLineID]
    return destinations and destinations[faction]
        or ("a " .. profession.name .. " trainer in a capital city")
end

local function RankMapPin(goal)
    local mapPin = goal and goal.guidance and goal.guidance.mapPin
    if type(mapPin) ~= "table" then return nil end
    if mapPin.mapID then return mapPin end
    local faction = UnitFactionGroup and UnitFactionGroup("player") or "Alliance"
    return mapPin[faction] or mapPin.Alliance or mapPin.Horde
end

local function RankMapPinAction(goal)
    local point = RankMapPin(goal)
    if not point then return nil, nil end
    local hint = ns.Get("questPlaceMapPinsDirectly")
        and "Click to pin and open this location, and print its chat link."
        or "Click to send this location's map-pin link to chat."
    return function()
        ns.ActivateMapPin(point.mapID, point.x, point.y, point.label,
            ns.Get("questPlaceMapPinsDirectly"))
    end, hint
end

local function RankItemCount(itemID, includeBank)
    if not itemID or itemID <= 0 then return 0 end
    local api = C_Item and C_Item.GetItemCount or _G.GetItemCount
    if type(api) ~= "function" then return 0 end
    local ok, count = pcall(api, itemID, includeBank == true)
    return ok and math.max(0, tonumber(count) or 0) or 0
end

local function RankItemIcon(itemID, fallback)
    if itemID and itemID > 0 and C_Item and C_Item.GetItemIconByID then
        local ok, icon = pcall(C_Item.GetItemIconByID, itemID)
        if ok and icon then return icon end
    end
    return fallback
end

local function TrainingRequirement(profession, skill, level)
    local points = skill - profession.rank
    local parts = { string.format("Requires %d %s", skill, profession.name) }
    if points > 0 then
        parts[#parts + 1] = string.format("%d skill point%s away", points, points == 1 and "" or "s")
    end
    if level and level > (UnitLevel("player") or 0) then
        parts[#parts + 1] = "Level " .. level
    end
    return table.concat(parts, " • ")
end

local function BookLocation(itemID)
    if RankItemCount(itemID) > 0 then return "In your bags", "Use " end
    if RankItemCount(itemID, true) > 0 then return "In your bank", "Retrieve " end
    return nil, "Buy "
end

-- ProfessionList creates a fresh profession for each build. Reuse its snapshot
-- across rank guidance, manuals and the quick and detailed trainer lists.
local function LessonKnown(profession, spellID)
    if not profession.learnedSpells then
        profession.learnedSpells = ns.GetLearnedProfessionSpells(profession)
    end
    return profession.learnedSpells[spellID] or ns.IsProfessionRecipeKnown(spellID)
end

-- These two manuals are sold alongside the Expert book. Show the rest of
-- the shopping list before the player makes the trip, even beyond this cap.
local FIRST_AID_MANUALS = { 7929, 10840 }
local TRIAGE_LESSONS = { 10841, 18629, 18630 }

local function FirstAidShoppingHint(profession, itemID)
    local facts = ns.GetProfessionTrainingBySpell(129)
    local other = {}
    for _, spellID in ipairs(FIRST_AID_MANUALS) do
        local fact = facts[spellID]
        if fact and fact.teachingItemID ~= itemID and not BookLocation(fact.teachingItemID)
            and not LessonKnown(profession, spellID) then
            local name = ns.RecipeCatalogData.names[fact.productID] or SpellName(spellID)
            if name then other[#other + 1] = string.format("%s (%d)", name, fact.learnAt) end
        end
    end
    if #other > 0 then return "Also sold here: " .. table.concat(other, " and ") end
end

local function AddBookRow(rows, profession, goal, key, ready)
    local itemID = goal.itemID
    local name = goal.itemName or goal.guidance.itemName or ItemName(itemID)
    local location, verb = BookLocation(itemID)
    local action, hint, extra
    if not location then
        action, hint = RankMapPinAction(goal)
        if profession.skillLineID == 129 and ns.Get("showUpcomingProfessionTraining")
            and (goal.acquisition == "vendor" or goal.showOtherManual) then
            extra = FirstAidShoppingHint(profession, itemID)
        end
    end
    local source = location or RankSource(profession, goal)
    local detail, sourceText = source, extra
    if not ready then detail, sourceText = TrainingRequirement(profession, goal.skill, goal.level), source end
    rows[#rows + 1] = {
        key = key,
        label = ready and (verb .. name) or name,
        detail = detail,
        sourceText = sourceText,
        state = ready and "missing" or (goal.skill - profession.rank <= 10 and "warning" or "info"),
        icon = RankItemIcon(itemID, profession.icon),
        tooltipFunc = ItemTooltip(itemID, extra and (extra .. "\n" .. (hint or "")) or hint),
        onClick = action,
        clickHint = hint,
    }
end

local function RankAction(profession, goal, source, ready)
    local guidance = goal.guidance or {}
    if goal.acquisition and goal.acquisition:find("quest", 1, true) then
        local questName = guidance.questName or (goal.name .. " " .. profession.name .. " quest")
        local label = ready and string.format("Complete %s for %s %s", questName, goal.name, profession.name)
            or string.format("%s available in %%d point%%s", questName)
        local detail = string.format("Starts with %s • raises the cap to %d.", source, goal.nextCap)
        return label, detail, nil, profession.icon, guidance.tooltip
    end
    local trainerLabel = ready and string.format("Train %s %s", goal.name, profession.name)
        or string.format("Learn %s %s in %%d point%%s", goal.name, profession.name)
    if guidance.mapPin then
        return trainerLabel, source, nil, profession.icon, guidance.tooltip
    end
    return trainerLabel,
        string.format("Available now from %s • raises the cap to %d.", source, goal.nextCap),
        function() OpenProfession(profession.name) end, profession.icon, guidance.tooltip
end

local function AddRankPlan(rows, profession, mapID)
    local goal = RankGoal(profession)
    local playerLevel = UnitLevel("player") or 0
    local ready = goal and profession.rank >= goal.skill and playerLevel >= goal.level
    if ready and profession.skillLineID == 333 then
        local trainer = EnchantingTrainer(profession.maxRank, mapID)
        if trainer then
            local location = trainer.source or string.format("%s (%.1f, %.1f)", trainer.label, trainer.x, trainer.y)
            local directions = trainer.directions and ("\n" .. trainer.directions) or ""
            goal.guidance = {
                source = location, mapPin = trainer,
                tooltip = string.format("%s%s\nRaises your Enchanting cap to %d.", location, directions, goal.nextCap),
            }
        end
    end
    local source = goal and RankSource(profession, goal, mapID)
    if goal and goal.acquisition == "vendor" and goal.itemID > 0 and goal.guidance then
        if ns.Get(ready and "showProfessionCaps" or "showProfessionProgress") then
            local key = (ready and "rank-ready-" or "rank-goal-") .. tostring(profession.skillLineID)
            AddBookRow(rows, profession, goal, key, ready)
        end
    elseif ready then
        if ns.Get("showProfessionCaps") then
            local label, detail, onClick, icon, tooltip = RankAction(profession, goal, source, true)
            local mapPinClick, mapPinHint = RankMapPinAction(goal)
            rows[#rows + 1] = {
                key = "rank-ready-" .. tostring(profession.skillLineID),
                label = label,
                detail = detail,
                tooltip = tooltip,
                state = "missing",
                icon = icon,
                onClick = onClick or mapPinClick,
                clickHint = not onClick and mapPinHint or nil,
            }
        end
    elseif goal and ns.Get("showProfessionProgress") then
        local remaining = math.max(0, goal.skill - profession.rank)
        local levelNeeded = math.max(0, goal.level - playerLevel)
        local label, _, onClick, icon, tooltip = RankAction(profession, goal, source, false)
        local mapPinClick, mapPinHint = RankMapPinAction(goal)
        if remaining > 0 then
            label = string.format(label, remaining, remaining == 1 and "" or "s")
        else
            label = string.format("Reach level %d for %s %s", goal.level, goal.name, profession.name)
        end
        rows[#rows + 1] = {
            key = "rank-goal-" .. tostring(profession.skillLineID),
            label = label,
            detail = levelNeeded > 0 and remaining > 0
                and string.format("Requires level %d and %d skill.", goal.level, goal.skill)
                or levelNeeded > 0 and string.format("Requires level %d.", goal.level)
                or string.format("Requires %d skill.", goal.skill),
            state = (remaining <= 10 or remaining == 0) and "warning" or "info",
            icon = icon,
            tooltip = tooltip or (goal.acquisition ~= "trainer" and source or nil),
            onClick = onClick or mapPinClick,
            clickHint = not onClick and mapPinHint or nil,
        }
    elseif not goal and ns.Get("showCompletedProfessions") then
        rows[#rows + 1] = {
            key = "rank-complete-" .. tostring(profession.skillLineID),
            label = string.format("%s %d/%d", profession.name, profession.rank, profession.maxRank),
            detail = "Final profession rank reached.",
            state = "ready",
            icon = profession.icon,
        }
    end
end

local function GetItemCount(itemID)
    if C_Item and C_Item.GetItemCount then
        local ok, count = pcall(C_Item.GetItemCount, itemID)
        if ok and type(count) == "number" then return count end
    end
    if _G.GetItemCount then
        local ok, count = pcall(_G.GetItemCount, itemID)
        if ok and type(count) == "number" then return count end
    end
    return 0
end

local function HumanList(values)
    if #values == 0 then return "" end
    if #values == 1 then return values[1] end
    if #values == 2 then return values[1] .. " and " .. values[2] end
    return table.concat(values, ", ", 1, #values - 1) .. ", and " .. values[#values]
end

local function ZoneOreKeys(mapID)
    local keys = {}
    local catalog = ns.GatheringCatalog
    local entries = catalog and catalog.zones and mapID and catalog.zones[mapID]
    entries = entries and entries.ore
    if type(entries) == "table" then
        for i = 1, #entries do
            keys[entries[i].key] = true
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
    end
    return keys
end

function ns.GetMiningMaterialPlan(itemID, mapID, need)
    local source = MINING_MATERIALS[tonumber(itemID)]
    if not source then return nil end
    local zoneKeys = ZoneOreKeys(mapID)
    local available, names = 0, {}
    for index = 1, #source.nodes do
        local key = source.nodes[index]
        if zoneKeys[key] then
            available = available + 1
            names[#names + 1] = NODE_NAMES[key] or source.names[index]
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    local localSource = source.requiresAll and available == #source.nodes or not source.requiresAll and available > 0
    if not localSource then names = source.names end
    local material = ItemName(itemID)
    local nodes = HumanList(names)
    local label
    if source.action == "mine" then
        label = string.format("Mine %dx %s from %s", need, material, nodes)
    elseif source.action == "smelt" then
        label = string.format("Farm %s for %dx %s", nodes, need, material)
    else
        label = string.format("Farm %s for %dx %s", nodes, need, material)
    end
    return {
        label = label,
        detail = source.action == "smelt" and (label .. ", then smelt it.") or label,
        kind = "profession",
        localSource = localSource,
        names = nodes,
    }
end

function ns.GetMiningMaterialSource(itemID)
    return MINING_MATERIALS[tonumber(itemID)]
end

local function MaterialFacts(recipe, hasMining, mapID)
    local total, missing = 0, 0
    local materialLines, missingNames, otherNeeds = {}, {}, {}
    local nodeNames, nodeSeen, preparation = {}, {}, {}
    local localNodes, miningNodes = 0, 0
    local marketCost, pricedMissing, unpricedMissing = 0, 0, 0
    local priceProvider, priceBasis
    local zoneKeys = ZoneOreKeys(mapID)

    for i = 1, #(recipe.reagents or {}) do
        local reagent = recipe.reagents[i]
        local reagentName = ItemName(reagent.itemID)
        if reagentName:match("^Item %d+$") then reagentName = reagent.name end
        local owned = GetItemCount(reagent.itemID)
        local need = math.max(0, reagent.quantity - owned)
        total = total + reagent.quantity
        missing = missing + need
        materialLines[#materialLines + 1] = string.format("%dx %s (have %d)", reagent.quantity, reagentName, owned)
        if need > 0 then
            missingNames[#missingNames + 1] = string.format("%dx %s", need, reagentName)
            if ns.GetMarketPrice then
                local unitPrice, provider, basis = ns.GetMarketPrice(reagent.itemID)
                if unitPrice then
                    marketCost = marketCost + unitPrice * need
                    pricedMissing = pricedMissing + 1
                    priceProvider = priceProvider or provider
                    priceBasis = priceBasis or basis
                else
                    unpricedMissing = unpricedMissing + 1
                end
            end
        end

        local source = hasMining and MINING_MATERIALS[reagent.itemID]
        if source then
            local sourceLocal = false
            local availableNodes = 0
            local sourceNodeNames = {}
            for j = 1, #source.nodes do
                if zoneKeys[source.nodes[j]] then
                    availableNodes = availableNodes + 1
                    local name = NODE_NAMES[source.nodes[j]] or source.names[1]
                    if name then sourceNodeNames[#sourceNodeNames + 1] = name end
                end
                if ns.YieldForBudget then ns.YieldForBudget() end
            end
            sourceLocal = (source.requiresAll and availableNodes == #source.nodes)
                or (not source.requiresAll and availableNodes > 0)
            if source.requiresAll then
                miningNodes = miningNodes + 1
                if sourceLocal then localNodes = localNodes + 1 end
            else
                miningNodes = miningNodes + #source.nodes
                localNodes = localNodes + availableNodes
            end
            if sourceLocal then
                for j = 1, #sourceNodeNames do
                    local name = sourceNodeNames[j]
                    if not nodeSeen[name] then
                        nodeSeen[name] = true
                        nodeNames[#nodeNames + 1] = name
                    end
                    if ns.YieldForBudget then ns.YieldForBudget() end
                end
            end
            if need > 0 and sourceLocal then
                local verb = source.action == "smelt" and "smelt" or "gather"
                preparation[#preparation + 1] = string.format("%s %dx %s", verb, need, reagentName)
            elseif sourceLocal and #preparation == 0 then
                preparation[#preparation + 1] = "stock up on " .. reagentName
            end
            if need > 0 and not sourceLocal then otherNeeds[#otherNeeds + 1] = string.format("%dx %s", need, reagentName) end
        elseif need > 0 then
            otherNeeds[#otherNeeds + 1] = string.format("%dx %s", need, reagentName)
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end

    local craftable = missing == 0
    local difficultyNames = { [4] = "orange", [3] = "yellow", [2] = "green", [1] = "gray" }
    local difficulty = difficultyNames[recipe.difficulty] or "eligible"
    local detail
    if craftable then
        detail = string.format("Craft now for a %s skill-up", difficulty)
        if #nodeNames > 0 then detail = detail .. "; farm " .. HumanList(nodeNames) .. " for the next one" end
        detail = detail .. "."
    elseif #nodeNames > 0 then
        detail = "Farm " .. HumanList(nodeNames)
        if #preparation > 0 then detail = detail .. "; " .. HumanList(preparation) end
        if #otherNeeds > 0 then detail = detail .. "; also get " .. HumanList(otherNeeds) end
        detail = detail .. "; then craft " .. recipe.name .. "."
    else
        detail = "Gather " .. HumanList(missingNames) .. "; then craft " .. recipe.name .. "."
    end

    local difficultyTitle = difficulty:sub(1, 1):upper() .. difficulty:sub(2)
    local tooltip = string.format("%s skill-up recipe. Materials: %s.", difficultyTitle, table.concat(materialLines, "; "))
    if #nodeNames > 0 then tooltip = tooltip .. " Mining synergy: farm " .. HumanList(nodeNames) .. "." end
    if pricedMissing > 0 and ns.FormatMarketPrice then
        tooltip = tooltip .. string.format(" Estimated missing-material cost: %s via %s%s.",
            ns.FormatMarketPrice(marketCost), priceProvider or "installed price addon",
            priceBasis and (" " .. priceBasis) or "")
        if unpricedMissing > 0 then
            tooltip = tooltip .. string.format(" %d missing reagent%s had no price.",
                unpricedMissing, unpricedMissing == 1 and "" or "s")
        end
    end
    local localScore = miningNodes > 0 and (localNodes / miningNodes) or 0
    return {
        craftable = craftable,
        missing = missing,
        total = total,
        detail = detail,
        tooltip = tooltip,
        localScore = localScore,
        marketCost = pricedMissing > 0 and marketCost or nil,
        marketCoverage = pricedMissing,
        marketProvider = priceProvider,
    }
end

local function HasProfession(professions, skillLineID)
    for i = 1, #professions do
        if professions[i].skillLineID == skillLineID then return true end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return false
end

local function BestSkillUpRecipe(profession, professions, mapID)
    local cache = RecipeCache(profession.skillLineID, profession.name)
    if not cache or type(cache.recipes) ~= "table" then return nil end
    if cache.rank ~= profession.rank then return nil end
    local hasMining = HasProfession(professions, 186)
    local best, bestFacts, bestScore
    for _, recipe in pairs(cache.recipes) do
        if type(recipe) == "table" and (recipe.difficulty or 0) >= 2 and type(recipe.reagents) == "table" and #recipe.reagents > 0
            and not (profession.skillLineID == 333 and ns.EnchantingData and ns.EnchantingData.rodRank[recipe.resultItemID]) then
            local facts = MaterialFacts(recipe, hasMining, mapID)
            local costPenalty = facts.marketCost and math.min(2500, facts.marketCost / 1000) or 0
            local score = (facts.craftable and 100000 or 0)
                + (recipe.difficulty or 0) * 10000 + facts.localScore * 1000
                - facts.missing * 10 - facts.total - costPenalty
            if not bestScore or score > bestScore then
                best, bestFacts, bestScore = recipe, facts, score
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return best, bestFacts
end

local function ItemInfo(itemID, requestMissing)
    local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if not getInfo then return nil end
    local ok, name, link, quality, itemLevel, requiredLevel, _, _, _, equipLoc, icon, _, classID, subClassID = pcall(getInfo, itemID)
    if not ok or not name then
        if requestMissing ~= false and ns.RequestItemData then ns.RequestItemData(itemID, "professions") end
        return nil
    end
    return {
        name = name, link = link, itemLevel = tonumber(itemLevel) or 0,
        requiredLevel = tonumber(requiredLevel) or 0, equipLoc = equipLoc,
        icon = icon, quality = tonumber(quality) or 1,
        classID = classID, subClassID = subClassID,
    }
end

local function ItemIsEquipped(itemID, equipLoc)
    itemID = tonumber(itemID)
    local slots = itemID and EQUIPMENT_SLOTS[equipLoc]
    if not slots then return false end
    for index = 1, #slots do
        local equippedID = GetInventoryItemID and GetInventoryItemID("player", slots[index])
        if equippedID and not (_G.issecretvalue and _G.issecretvalue(equippedID))
            and tonumber(equippedID) == itemID then
            return true
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return false
end

local function SpecAllows(equipLoc)
    if not (GetSpecialization and GetSpecializationInfo) then return true end
    local specialization = GetSpecialization()
    if not specialization then return true end
    local ok, specID = pcall(GetSpecializationInfo, specialization)
    if not ok then return true end
    if specID == 70 or specID == 71 then
        return equipLoc ~= "INVTYPE_SHIELD" and equipLoc ~= "INVTYPE_WEAPONOFFHAND"
            and equipLoc ~= "INVTYPE_WEAPON" and equipLoc ~= "INVTYPE_WEAPONMAINHAND"
    elseif specID == 65 or specID == 66 or specID == 73 then
        return equipLoc ~= "INVTYPE_2HWEAPON"
    end
    return true
end

local function PreferredArmorSubclass()
    local _, classToken = UnitClass("player")
    local level = UnitLevel("player") or 0
    if classToken == "WARRIOR" or classToken == "PALADIN" then
        return level >= 40 and 4 or 3 -- Plate, otherwise Mail.
    elseif classToken == "HUNTER" or classToken == "SHAMAN" then
        return level >= 40 and 3 or 2 -- Mail, otherwise Leather.
    elseif classToken == "DRUID" or classToken == "ROGUE" then
        return 2 -- Leather.
    elseif classToken == "MAGE" or classToken == "PRIEST" or classToken == "WARLOCK" then
        return 1 -- Cloth.
    end
end

local function ArmorClassMatches(item)
    if tonumber(item.classID) ~= 4 or not ARMOR_WEAR_SLOTS[item.equipLoc] then return true end
    local preferred = PreferredArmorSubclass()
    return not preferred or tonumber(item.subClassID) == preferred
end

local function IsUsableEquippable(itemID, item)
    if not item.equipLoc or item.equipLoc == "" or not EQUIPMENT_SLOTS[item.equipLoc] then return false end
    if not SpecAllows(item.equipLoc) then return false end
    if not ArmorClassMatches(item) then return false end
    if item.requiredLevel > (UnitLevel("player") or 0) then return false end
    if IsUsableItem then
        local ok, usable = pcall(IsUsableItem, itemID)
        if ok and not usable then return false end
    end
    return true
end

-- Quality changes the stat budget of two items at the same displayed item
-- level. Treat each quality tier as roughly five equivalent item levels, then
-- require a small lead before presenting a craft as a recommendation.
local QUALITY_ITEM_LEVEL_BONUS = {
    [0] = -10, [1] = -5, [2] = 0, [3] = 5,
    [4] = 10, [5] = 15, [6] = 15, [7] = 15,
}

local function AdjustedItemLevel(item)
    if not item then return nil end
    local itemLevel = tonumber(item.itemLevel) or 0
    local quality = tonumber(item.quality) or 1
    return itemLevel + (QUALITY_ITEM_LEVEL_BONUS[quality] or 0)
end

local function ProfessionRecipeTerms(profession)
    if tonumber(profession and profession.skillLineID) == 164 then
        return "plan", "plans", "Plans"
    end
    return "recipe", "recipes", "Recipes"
end

local function EquippedComparison(item)
    local slots = EQUIPMENT_SLOTS[item.equipLoc]
    if not slots then return nil end
    local weakest
    for index = 1, #slots do
        local slot = slots[index]
        local link = GetInventoryItemLink and GetInventoryItemLink("player", slot)
        if not link then return { empty = true, slot = slot, adjustedLevel = 0 } end
        local equipped = ItemInfo(link, false)
        local adjustedLevel = AdjustedItemLevel(equipped)
        if equipped and adjustedLevel and (not weakest or adjustedLevel < weakest.adjustedLevel) then
            weakest = { item = equipped, slot = slot, adjustedLevel = adjustedLevel }
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return weakest
end

local function IsRecommendedUpgrade(item, equipped)
    if not equipped then return false end
    local candidateLevel = AdjustedItemLevel(item)
    if not candidateLevel then return false end
    if equipped.empty then return candidateLevel > 0 end
    if not equipped.item or not equipped.adjustedLevel then return false end
    return candidateLevel >= equipped.adjustedLevel + 2
end

-- Reconcile an older snapshot once per character and profession. Rebuilds
-- caused by equipment, bags or arriving item data reuse the repaired cache.
local checkedGearCaches = {}
local function GearRecipeCache(profession)
    local skill = profession.skillLineID
    local key = tostring(ns.CharacterKey()) .. ":" .. tostring(skill)
    local cache = RecipeCache(skill, profession.name)
    if checkedGearCaches[key] == (cache or false) then return cache end
    for _, entry in ipairs(ns.GetRecipeCatalogForProfession(skill)) do
        local recipe = cache and cache.recipes and cache.recipes[tostring(entry.spellID)]
        if recipe then
            if not recipe.resultItemID then cache.dirty = true end
            FillRecipeDetails(recipe, entry)
        elseif ns.IsProfessionRecipeKnown and ns.IsProfessionRecipeKnown(entry.spellID) then
            cache = RecordLearnedRecipe(profession, entry.spellID, entry)
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    checkedGearCaches[key] = cache or false
    return cache
end

local function BetterCraftForSlot(item, itemID, score, best)
    if not best then return true end
    if score ~= best.score then return score > best.score end
    if item.quality ~= best.item.quality then return item.quality > best.item.quality end
    if item.name ~= best.item.name then return item.name < best.item.name end
    return itemID < best.itemID
end

local function ConsiderCraftableGear(profession, bestBySlot)
    local cache = GearRecipeCache(profession)
    if not cache or type(cache.recipes) ~= "table" then return end
    local seen = {}
    for _, recipe in pairs(cache.recipes) do
        local itemID = tonumber(recipe.resultItemID)
        if itemID and not seen[itemID] then
            seen[itemID] = true
            local equipLoc
            if C_Item and C_Item.GetItemInfoInstant then
                local ok, _, _, _, value = pcall(C_Item.GetItemInfoInstant, itemID)
                if ok then equipLoc = value end
            end
            if equipLoc and EQUIPMENT_SLOTS[equipLoc] then
                local item = ItemInfo(itemID)
                if item and IsUsableEquippable(itemID, item) and not ItemIsEquipped(itemID, item.equipLoc) then
                    -- The first slot identifies the group, including both
                    -- ring slots, both trinket slots and shared armor slots.
                    local slot = EQUIPMENT_SLOTS[item.equipLoc][1]
                    local score = AdjustedItemLevel(item)
                    if BetterCraftForSlot(item, itemID, score, bestBySlot[slot]) then
                        bestBySlot[slot] = {
                            recipe = recipe, item = item, itemID = itemID,
                            skillLineID = profession.skillLineID, score = score,
                        }
                    end
                end
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
end

local function GearUpgradesByProfession(professions)
    local bestBySlot, bySkill = {}, {}
    for _, profession in ipairs(professions) do
        if CRAFTING_PROFESSIONS[profession.skillLineID] then
            ConsiderCraftableGear(profession, bestBySlot)
        end
    end
    -- Every candidate for a slot faces the same equipped item and threshold.
    -- Read that item once, after ranking, even when the slot is empty.
    for _, best in pairs(bestBySlot) do
        local equipped = EquippedComparison(best.item)
        if IsRecommendedUpgrade(best.item, equipped) then
            best.gain = equipped.empty and math.huge or best.score - equipped.adjustedLevel
            local skill = best.skillLineID
            bySkill[skill] = bySkill[skill] or {}
            table.insert(bySkill[skill], best)
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    return bySkill
end

local function AddRecipePlan(rows, profession, professions, mapID, reuseSelected)
    if ns.AddProfessionRouteRow then
        return ns.AddProfessionRouteRow(rows, profession, professions, mapID,
            ns.GetZoneName and ns.GetZoneName(), reuseSelected)
    end
    local recipe, facts = BestSkillUpRecipe(profession, professions, mapID)
    if recipe then
        rows[#rows + 1] = {
            key = "skillup-recipe-" .. tostring(profession.skillLineID),
            label = "Next skill-up: " .. recipe.name,
            detail = facts.detail,
            tooltip = facts.tooltip,
            state = facts.craftable and "ready" or "info",
            icon = recipe.icon or profession.icon,
            onClick = function() OpenProfession(profession.name) end,
        }
        return true
    end
    return false
end

local function AddBestCookingFoodRow(rows, profession)
    if tonumber(profession.skillLineID) ~= 185 or not ns.GetBestCraftedCombatFood then return false end
    local food = ns.GetBestCraftedCombatFood("professions")
    if not food then return false end

    local materials, materialByItem = {}, {}
    for _, reagent in ipairs(food.reagents or {}) do
        local itemID = tonumber(reagent.itemID)
        local quantity = math.max(1, tonumber(reagent.quantity) or 1)
        if itemID then
            local material = materialByItem[itemID]
            if material then
                material.required = material.required + quantity
            else
                material = {
                    itemID = itemID,
                    name = reagent.name or ItemName(itemID),
                    required = quantity,
                }
                materialByItem[itemID] = material
                materials[#materials + 1] = material
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end

    local function ExpandedNow() return CookingFoodExpanded() end
    local function MaterialsReady()
        if #materials == 0 then return false end
        for index = 1, #materials do
            if GetItemCount(materials[index].itemID) < materials[index].required then return false end
        end
        return true
    end
    local role = food.role or (ns.GetCombatFoodRole and ns.GetCombatFoodRole()) or ns.GetRole()
    local roleLabel = ns.ROLE_LABELS[role] or role or "current role"
    rows[#rows + 1] = {
        key = "best-cooking-food-" .. tostring(food.itemID),
        label = function()
            return string.format("%s Best Well Fed food: %s", ExpandedNow() and "−" or "+", food.name)
        end,
        detail = string.format("%s • Recommended for %s • %d ingredient%s",
            food.effect, roleLabel, #materials, #materials == 1 and "" or "s"),
        tooltipFunc = ItemTooltip(food.itemID, food.recipeID and RECIPE_SHORTCUT_HINT
            or "Click to show or hide the required ingredients."),
        state = function() return MaterialsReady() and "ready" or "warning" end,
        icon = food.icon or profession.icon,
        onClick = function() ToggleCookingFood() end,
        clickHint = function()
            return ExpandedNow() and "Click to hide the required ingredients."
                or "Click to show the required ingredients."
        end,
        disclosure = true,
        expanded = ExpandedNow,
    }
    ns.AddCraftRecipeShortcut(rows[#rows], profession.skillLineID, food.recipeID)
    for index = 1, #materials do
        local material = materials[index]
        rows[#rows + 1] = {
            key = string.format("best-cooking-food-material-%s-%s",
                tostring(food.itemID), tostring(material.itemID)),
            label = string.format("%dx %s", material.required, material.name),
            detail = function()
                local have = GetItemCount(material.itemID)
                local need = math.max(0, material.required - have)
                return need > 0 and string.format("%d in bags • %d more needed", have, need)
                    or string.format("%d in bags • ready", have)
            end,
            tooltipFunc = ItemTooltip(material.itemID),
            state = function()
                return GetItemCount(material.itemID) >= material.required and "ready" or "warning"
            end,
            icon = RankItemIcon(material.itemID, profession.icon),
            indentLevel = 1,
            visible = ExpandedNow,
        }
    end
    return true
end

local function UpgradeMaterialsReady(materials)
    if not materials or #materials == 0 then return nil end
    for _, material in ipairs(materials) do
        if GetItemCount(material.itemID) < (tonumber(material.quantity) or 0) then return false end
    end
    return true
end

local function UpgradeSummary(upgrades)
    local slots, seen = {}, {}
    for _, upgrade in ipairs(upgrades) do
        local slot = SLOT_LABELS[upgrade.item.equipLoc]
        if slot and not seen[slot] then
            seen[slot] = true
            slots[#slots + 1] = slot
        end
    end
    local count = string.format("%d item%s", #upgrades, #upgrades == 1 and "" or "s")
    if #slots == 0 then return count end
    local preview = table.concat(slots, ", ", 1, math.min(3, #slots))
    if #slots > 3 then preview = preview .. " +" .. (#slots - 3) .. " more" end
    return count .. " • " .. preview
end

local function AddCraftedGearUpgradeRows(rows, profession, upgrades)
    if not upgrades then return false end
    table.sort(upgrades, function(a, b)
        if a.gain ~= b.gain then return a.gain > b.gain end
        local aSlot, bSlot = SLOT_LABELS[a.item.equipLoc] or "", SLOT_LABELS[b.item.equipLoc] or ""
        if aSlot ~= bSlot then return aSlot < bSlot end
        return a.item.name < b.item.name
    end)
    local skillLineID = profession.skillLineID
    local function ExpandedNow() return CraftedGearExpanded(skillLineID) end
    rows[#rows + 1] = {
        key = "crafted-gear-upgrades-" .. tostring(skillLineID),
        label = function()
            return string.format("%s Recommended craftable upgrades", ExpandedNow() and "−" or "+")
        end,
        detail = UpgradeSummary(upgrades),
        tooltip = function()
            local lines = {}
            for index = 1, math.min(3, #upgrades) do
                local upgrade = upgrades[index]
                local ready = UpgradeMaterialsReady(upgrade.recipe.reagents)
                local line = upgrade.item.name
                if ready ~= nil then
                    line = line .. (ready and " • |cff71e689Materials ready|r" or " • Missing materials")
                end
                lines[#lines + 1] = line
            end
            if #upgrades > 3 then lines[#lines + 1] = "+" .. (#upgrades - 3) .. " more" end
            return table.concat(lines, "\n")
        end,
        clickHint = function()
            return ExpandedNow() and "Click to hide items." or "Click to show items."
        end,
        onClick = function() ToggleCraftedGear(skillLineID) end,
        disclosure = true,
        expanded = ExpandedNow,
        state = "ready",
        icon = profession.icon,
    }
    for index = 1, #upgrades do
        local upgrade = upgrades[index]
        local item = upgrade.item
        local materials = upgrade.recipe.reagents or {}
        local hasMaterials = #materials > 0
        local function MaterialsExpandedNow()
            return hasMaterials and CraftedGearMaterialsExpanded(skillLineID, upgrade.itemID)
        end
        rows[#rows + 1] = {
            key = string.format("crafted-gear-upgrade-%s-%s", tostring(skillLineID), tostring(upgrade.itemID)),
            label = function()
                if not hasMaterials then return item.name end
                return string.format("%s %s", MaterialsExpandedNow() and "−" or "+", item.name)
            end,
            rightText = function()
                return ns.GetProfessionProductMetadata
                    and ns.GetProfessionProductMetadata(upgrade.itemID, "headline") or ""
            end,
            itemQuality = function()
                return ns.GetProfessionProductQuality
                    and ns.GetProfessionProductQuality(upgrade.itemID) or nil
            end,
            detail = function()
                return ns.GetProfessionProductMetadata
                    and ns.GetProfessionProductMetadata(upgrade.itemID, "classification") or ""
            end,
            tooltipFunc = ItemTooltip(upgrade.itemID, upgrade.recipe.recipeID and RECIPE_SHORTCUT_HINT),
            state = function()
                if not hasMaterials then return "info" end
                return UpgradeMaterialsReady(materials) and "ready" or "warning"
            end,
            icon = item.icon or upgrade.recipe.icon or profession.icon,
            indentLevel = 1,
            visible = ExpandedNow,
            onClick = hasMaterials and function()
                ToggleCraftedGearMaterials(skillLineID, upgrade.itemID)
            end or nil,
            clickHint = hasMaterials and function()
                return MaterialsExpandedNow() and "Click to collapse required materials."
                    or "Click to expand required materials."
            end or nil,
            disclosure = hasMaterials,
            expanded = MaterialsExpandedNow,
        }
        ns.AddCraftRecipeShortcut(rows[#rows], skillLineID, upgrade.recipe.recipeID)
        for materialIndex = 1, #materials do
            local material = materials[materialIndex]
            local required = tonumber(material.quantity) or 0
            rows[#rows + 1] = {
                key = string.format("crafted-gear-upgrade-material-%s-%s-%s",
                    tostring(skillLineID), tostring(upgrade.itemID), tostring(material.itemID)),
                label = string.format("%dx %s", required, material.name or ItemName(material.itemID)),
                detail = function()
                    local have = GetItemCount(material.itemID)
                    local need = math.max(0, required - have)
                    return need > 0 and string.format("%d in bags • %d more needed", have, need)
                        or string.format("%d in bags • ready", have)
                end,
                tooltipFunc = ItemTooltip(material.itemID),
                state = function()
                    return GetItemCount(material.itemID) >= required and "ready" or "warning"
                end,
                icon = RankItemIcon(material.itemID, profession.icon),
                indentLevel = 2,
                visible = function() return ExpandedNow() and MaterialsExpandedNow() end,
            }
        end
    end
    return true
end

local function LessonName(fact)
    local name = SpellName(fact.spellID)
    if not name and fact.productID > 0 then
        local names = ns.RecipeCatalogData and ns.RecipeCatalogData.names
        name = names and names[fact.productID] or ItemName(fact.productID)
    end
    return name or "New recipe"
end

local function LessonIcon(fact, profession)
    return RankItemIcon(fact.productID) or SpellIcon(fact.spellID) or profession.icon
end

-- One pass over the profession's training data, one learned-recipe snapshot.
-- Live trainer requirements can put a later entry ahead of an earlier one.
local function PermanentTrainerServices(profession, showAvailable, preview)
    local services, upcoming, nextSkill = {}, {}, nil
    local liveByName = {}
    local liveCache = showAvailable and ProfessionTrainerCache(profession.skillLineID)
    for _, live in ipairs(type(liveCache) == "table" and liveCache.services or {}) do
        local key = NormalizeProfessionName(live.name)
        if key then liveByName[key] = live end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    local playerLevel = UnitLevel and UnitLevel("player") or 0
    for _, fact in ipairs(ns.GetPermanentProfessionTraining(profession.skillLineID)) do
        if not fact.rank and not fact.auto and fact.source:find("trainer", 1, true) then
            local skill = fact.learnAt
            if showAvailable and skill <= profession.rank and fact.level <= playerLevel
                and not LessonKnown(profession, fact.spellID) then
                local name = LessonName(fact)
                local live = liveByName[NormalizeProfessionName(name)]
                services[#services + 1] = {
                    spellID = fact.spellID,
                    productID = fact.productID,
                    name = name,
                    icon = live and live.icon or LessonIcon(fact, profession),
                    cost = live and live.cost or fact.cost,
                    requiredSkill = skill,
                }
            elseif preview and skill > profession.rank and skill <= profession.maxRank
                and (not nextSkill or skill <= nextSkill) and not LessonKnown(profession, fact.spellID) then
                if skill ~= nextSkill then upcoming, nextSkill = {}, skill end
                upcoming[#upcoming + 1] = fact
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    ns.BudgetedSort(services, function(a, b)
        if a.requiredSkill ~= b.requiredSkill then return a.requiredSkill < b.requiredSkill end
        return a.name < b.name
    end)
    return services, upcoming
end

local function AddNextTrainerLesson(rows, profession, lessons)
    local first = lessons[1]
    if not first then return end
    local key = "next-trainer-" .. profession.skillLineID
    local function Expanded() return ProfessionTrainerExpanded(key) end
    local firstName = LessonName(first)
    local label = "Next at the trainer: " .. firstName
    local row = {
        key = key,
        label = label,
        detail = TrainingRequirement(profession, first.learnAt, first.level),
        state = first.learnAt - profession.rank <= 10 and "warning" or "info",
        icon = LessonIcon(first, profession),
        spellID = first.spellID,
        tooltip = "",
    }
    rows[#rows + 1] = row
    if #lessons == 1 then return end

    row.label = function() return (Expanded() and "− " or "+ ") .. label .. " +" .. (#lessons - 1) .. " more" end
    row.disclosure, row.expanded = true, Expanded
    row.onClick = function() ToggleProfessionTrainer(key) end
    row.clickHint = function() return Expanded() and "Click to collapse." or "Click to see all lessons." end
    row.spellID = nil
    local names = {}
    for index, fact in ipairs(lessons) do
        local name = index == 1 and firstName or LessonName(fact)
        names[#names + 1] = name
        rows[#rows + 1] = {
            key = key .. "-" .. fact.spellID,
            label = name,
            detail = TrainingRequirement(profession, fact.learnAt, fact.level),
            spellID = fact.spellID,
            tooltip = "",
            state = "info",
            icon = LessonIcon(fact, profession),
            indentLevel = 1,
            visible = Expanded,
        }
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    row.tooltip = table.concat(names, "\n")
end

-- The same faction vendor sells both manuals. After Triage, the doctor
-- teaches the last three bandages directly, outside the city trainer list.
-- https://www.wowhead.com/forever/guide/professions/first-aid/overview
local function AddFirstAidLessons(rows, profession, limit)
    local facts = ns.GetProfessionTrainingBySpell(129)
    if profession.maxRank == 225 then
        for _, spellID in ipairs(FIRST_AID_MANUALS) do
            local fact = facts[spellID]
            if fact and not LessonKnown(profession, spellID) then
                AddBookRow(rows, profession, {
                    guidance = RANK_ACQUISITION[129][150],
                    showOtherManual = limit == 1 and spellID == FIRST_AID_MANUALS[1],
                    itemID = fact.teachingItemID,
                    itemName = "Manual: " .. LessonName(fact),
                    skill = fact.learnAt,
                    level = fact.level,
                }, "first-aid-manual-" .. spellID, profession.rank >= fact.learnAt)
                limit = limit - 1
                if limit == 0 then return end
            end
        end
    elseif profession.maxRank >= 300 then
        local available, upcoming
        for _, spellID in ipairs(TRIAGE_LESSONS) do
            local fact = facts[spellID]
            if fact and not LessonKnown(profession, spellID) then
                if fact.learnAt > profession.rank then
                    upcoming = fact
                    break
                end
                available = fact
            end
        end
        local doctor = { guidance = RANK_ACQUISITION[129][225] }
        local action, hint = RankMapPinAction(doctor)
        local function AddLesson(fact, ready)
            if not fact then return end
            rows[#rows + 1] = {
                key = "first-aid-doctor-" .. fact.spellID,
                label = (ready and "Learn " or "Next up: ") .. LessonName(fact),
                detail = ready and RankSource(profession, doctor) or TrainingRequirement(profession, fact.learnAt),
                sourceText = not ready and RankSource(profession, doctor) or nil,
                state = ready and "warning" or "info",
                spellID = fact.spellID,
                tooltip = "",
                icon = LessonIcon(fact, profession),
                onClick = action,
                clickHint = hint,
            }
        end
        AddLesson(available, true)
        AddLesson(upcoming, false)
    end
end

local function AddTrainerRecipeRows(rows, profession, previewRows)
    local showAvailable = ns.Get("showProfessionTrainerRecipes")
    local preview = ns.Get("showUpcomingProfessionTraining") and profession.skillLineID ~= 186
    if not showAvailable and not preview then return end
    local services, upcoming = PermanentTrainerServices(profession, showAvailable, preview)
    if preview then
        AddNextTrainerLesson(previewRows, profession, upcoming)
        if profession.skillLineID == 129 then
            AddFirstAidLessons(previewRows, profession, #upcoming > 0 and 1 or 2)
        end
    end
    if #services == 0 then return end

    local total = 0
    for index = 1, #services do
        total = total + (tonumber(services[index].cost) or 0)
        if ns.YieldForBudget then ns.YieldForBudget() end
    end

    local skillLineID = profession.skillLineID
    local singular, plural, pluralTitle = ProfessionRecipeTerms(profession)
    local function ExpandedNow() return ProfessionTrainerExpanded(skillLineID) end
    rows[#rows + 1] = {
        key = "trainer-recipes-total-" .. tostring(profession.skillLineID),
        label = function()
            return string.format("%s %s available at the trainer", ExpandedNow() and "−" or "+", pluralTitle)
        end,
        detail = string.format("%d %s • Total training cost: %s",
            #services, #services == 1 and singular or plural, FormatMoney(total)),
        tooltip = function()
            return string.format("Permanent WoW Forever trainer catalog at %d %s skill. Learn every listed %s for %s. %s",
                profession.rank, profession.name, singular, FormatMoney(total), ExpandedNow()
                    and ("Collapse the individual " .. plural .. " list.")
                    or ("Expand the individual " .. plural .. " list."))
        end,
        clickHint = function()
            return ExpandedNow() and ("Click to collapse trainer " .. plural .. ".")
                or ("Click to expand trainer " .. plural .. ".")
        end,
        onClick = function() ToggleProfessionTrainer(profession.skillLineID) end,
        disclosure = true,
        expanded = ExpandedNow,
        state = "warning",
        icon = profession.icon,
    }

    for index = 1, #services do
        local service = services[index]
        local label = service.name or "Unknown recipe"
        local price = FormatMoney(service.cost)
        if service.subText and service.subText ~= "" then label = string.format("%s (%s)", label, service.subText) end
        rows[#rows + 1] = {
            key = string.format("trainer-recipe-%s-%d", tostring(profession.skillLineID), index),
            label = label,
            rightText = function()
                return ns.GetProfessionProductMetadata
                    and ns.GetProfessionProductMetadata(service.productID, "headline") or ""
            end,
            itemQuality = function()
                return ns.GetProfessionProductQuality
                    and ns.GetProfessionProductQuality(service.productID) or nil
            end,
            detail = function()
                local classification = ns.GetProfessionProductMetadata
                    and ns.GetProfessionProductMetadata(service.productID, "classification") or ""
                local detail = classification ~= "" and (classification .. " • " .. price) or price
                local requiredSkill = tonumber(service.requiredSkill) or 0
                if requiredSkill > (tonumber(profession.rank) or 0) then
                    return string.format("Requires %d • %s", requiredSkill, detail)
                end
                return detail
            end,
            -- SetSpellByID already renders the complete live recipe tooltip.
            -- Appending the captured trainer text would duplicate the recipe,
            -- reagents and crafted-item block underneath it.
            tooltip = "",
            spellID = service.spellID,
            state = "warning",
            icon = service.icon or profession.icon,
            indentLevel = 1,
            visible = ExpandedNow,
        }
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
end

local stableProfessionRows = {}
local stableGearUpgrades

local function AppendRows(target, source)
    for index = 1, #(source or {}) do
        target[#target + 1] = source[index]
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
end

local function BuildStableProfessionRows(profession, professions, mapID, zoneName)
    local beforeRoute, foodRows, gearRows, afterRoute = {}, {}, {}, {}
    if CRAFTING_PROFESSIONS[profession.skillLineID] then
        AddRankPlan(beforeRoute, profession, mapID)
        if ns.Get("showProfessionGear") then
            stableGearUpgrades = stableGearUpgrades or GearUpgradesByProfession(professions)
            AddCraftedGearUpgradeRows(gearRows, profession, stableGearUpgrades[profession.skillLineID])
        end
    elseif GATHERING_KINDS[profession.skillLineID] then
        AddRankPlan(beforeRoute, profession, mapID)
        if profession.skillLineID == 186 then
            AddMiningProgression(beforeRoute, profession, mapID)
        end
    end

    if profession.skillLineID == 185 then AddBestCookingFoodRow(foodRows, profession) end

    local previewRows = {}
    if TRAINER_PROFESSIONS[profession.skillLineID] then AddTrainerRecipeRows(afterRoute, profession, previewRows) end
    if ns.AddRecipeCatalogRows then ns.AddRecipeCatalogRows(afterRoute, profession, professions, mapID) end
    AddLocalOpportunity(afterRoute, profession, mapID, zoneName, true)
    return { beforeRoute = beforeRoute, previewRows = previewRows, foodRows = foodRows, gearRows = gearRows, afterRoute = afterRoute }
end

local function BuildProfessionRows(profession, professions, mapID, zoneName, inventoryOnly)
    local cacheKey = tostring(profession.skillLineID)
    local stable = stableProfessionRows[cacheKey]
    if not stable or stable.rank ~= profession.rank or stable.cap ~= profession.maxRank then
        stable = BuildStableProfessionRows(profession, professions, mapID, zoneName)
        stable.rank, stable.cap = profession.rank, profession.maxRank
        stableProfessionRows[cacheKey] = stable
    end
    local rows = {}
    AppendRows(rows, stable.beforeRoute)
    if CRAFTING_PROFESSIONS[profession.skillLineID] and ns.Get("showProfessionSynergy") then
        AddRecipePlan(rows, profession, professions, mapID, inventoryOnly)
    elseif GATHERING_KINDS[profession.skillLineID] and ns.Get("showProfessionSynergy")
        and ns.AddProfessionGatheringRouteRows then
        ns.AddProfessionGatheringRouteRows(rows, profession, professions, mapID)
    end
    AppendRows(rows, stable.previewRows)
    AppendRows(rows, stable.foodRows)
    if profession.skillLineID == 164 and ns.Get("showSmithingQuestSupplies") and ns.AddSmithingQuestRows then
        ns.AddSmithingQuestRows(rows, profession, mapID)
    elseif profession.skillLineID == 186 and ns.AddSmithingOreRows then
        ns.AddSmithingOreRows(rows)
    end
    -- Gear upgrades are a separate equipment recommendation and never replace
    -- or alter the single authoritative profession-levelling route above.
    AppendRows(rows, stable.gearRows)
    AppendRows(rows, stable.afterRoute)
    return rows
end

local function BuildQuickProfessionRows(profession, mapID, zoneName)
    local rows = {}
    if CRAFTING_PROFESSIONS[profession.skillLineID] or GATHERING_KINDS[profession.skillLineID] then
        AddRankPlan(rows, profession, mapID)
    end
    if profession.skillLineID == 186 then AddMiningProgression(rows, profession, mapID) end
    if TRAINER_PROFESSIONS[profession.skillLineID] then AddTrainerRecipeRows(rows, profession, rows) end
    AddLocalOpportunity(rows, profession, mapID, zoneName, false)
    return rows
end

local function Build(invalidationReason, publishProgress, hasPreviousResult)
    local inventoryOnly = invalidationReason == "BAG_UPDATE_DELAYED" or invalidationReason == "smithing quest progress"
    if ns.BeginSmithingQuestBuild then ns.BeginSmithingQuestBuild(invalidationReason == "BAG_UPDATE_DELAYED") end
    if ns.BeginProfessionRouteBuild then ns.BeginProfessionRouteBuild(inventoryOnly) end
    if not inventoryOnly then
        stableProfessionRows = {}
        stableGearUpgrades = nil
        if ns.ResetProfessionRouteSelections then ns.ResetProfessionRouteSelections() end
    end
    if not ns.Get("showProfessions") then
        if ns.FinalizeProfessionRouteBuild then ns.FinalizeProfessionRouteBuild() end
        return {}
    end
    local professions = ProfessionList()
    local zoneName, mapID = ns.GetZoneName()
    if not hasPreviousResult and type(publishProgress) == "function" and #professions > 0 then
        local quickSections = {}
        for index = 1, #professions do
            local profession = professions[index]
            if CRAFTING_PROFESSIONS[profession.skillLineID] or GATHERING_KINDS[profession.skillLineID]
                or TRAINER_PROFESSIONS[profession.skillLineID] then
                local rows = BuildQuickProfessionRows(profession, mapID, zoneName)
                if #rows > 0 then
                    quickSections[#quickSections + 1] = {
                        id = "profession-" .. tostring(profession.skillLineID),
                        title = string.format("%s %d/%d", profession.name, profession.rank, profession.maxRank),
                        rows = rows,
                    }
                end
            end
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
        if #quickSections > 0 then
            publishProgress(quickSections)
            if ns.YieldForBudget then ns.YieldForBudget(true) end
        end
    end
    local sections = {}
    local smithingGoals
    if ns.Get("showSmithingQuestSupplies") and ns.PrepareSmithingQuests then
        local smith, mining
        for _, profession in ipairs(professions) do
            if profession.skillLineID == 164 then smith = profession end
            if profession.skillLineID == 186 then mining = true end
        end
        if smith then smithingGoals = ns.PrepareSmithingQuests(smith, mapID, mining) end
    end
    if ns.Get("showProfessionSynergy") and ns.PrepareProfessionRouteCandidate then
        -- Select every crafting route first so its paired gathering section can
        -- use the same plan regardless of profession display order.
        for index = 1, #professions do
            local profession = professions[index]
            if CRAFTING_PROFESSIONS[profession.skillLineID] then
                local goals = profession.skillLineID == 164 and smithingGoals
                ns.PrepareProfessionRouteCandidate(profession, mapID, inventoryOnly, goals)
            end
            if ns.YieldForBudget then ns.YieldForBudget() end
        end
    end
    for i = 1, #professions do
        local profession = professions[i]
        if CRAFTING_PROFESSIONS[profession.skillLineID] or GATHERING_KINDS[profession.skillLineID]
            or TRAINER_PROFESSIONS[profession.skillLineID] then
            local rows = BuildProfessionRows(profession, professions, mapID, zoneName, inventoryOnly)
            if #rows > 0 then
                sections[#sections + 1] = {
                    id = "profession-" .. tostring(profession.skillLineID),
                    title = string.format("%s %d/%d", profession.name, profession.rank, profession.maxRank),
                    rows = rows,
                }
            end
        end
        if ns.YieldForBudget then ns.YieldForBudget() end
    end
    if ns.FinalizeProfessionRouteBuild then ns.FinalizeProfessionRouteBuild() end
    return sections
end

ns.RegisterProvider("professions", 30, Build)

function ns.OnProfessionProviderCommitted()
    if ns.CommitSmithingQuestBuild then ns.CommitSmithingQuestBuild() end
    if ns.CommitProfessionRouteBuild then ns.CommitProfessionRouteBuild() end
end

function ns.OnProfessionProviderDiscarded()
    if ns.DiscardProfessionRouteBuild then ns.DiscardProfessionRouteBuild() end
end
