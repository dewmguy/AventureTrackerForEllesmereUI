-- Blacksmithing turn-ins on Forever. QuestieDB supplies quest IDs, item
-- objectives and descriptions, but its quantity field is often zero. These
-- are turn-in quantities, not crafting costs. The live log takes precedence.
-- Sources and version notes are in docs/BLACKSMITHING_QUESTS.md.
local _, ns = ...

-- quest ID, fallback title, minimum skill, { item ID, quantity, ... }.
-- Rows are ordered for allocating shared stock within the same priority.
ns.SmithingQuests = {
    { 95217, "The Quarry's Smith", 1, {2840,12, 267416,4}, faction="Alliance" },
    { 96874, "This Is Spinal Axe", 1, {275719,5, 3470,5}, faction="Horde" },
    { 1578, "Supplying the Front", 25, {2845,6, 2851,6}, faction="Alliance" },
    { 1618, "Gearing Redridge", 35, {2857,4, 6214,4}, faction="Alliance" },
    { 2751, "Barbaric Battlements", 140, {2868,2, 7957,2, 5635,2}, faction="Horde" },
    { 2752, "On Iron Pauldrons", 1, {7958,4, 7956,4}, faction="Horde" },
    { 2753, "Trampled Under Foot", 1, {3836,4, 3835,4, 3842,2}, faction="Horde" },
    { 2754, "Horns of Frenzy", 1, {3851,2, 3482,2, 3483,2}, faction="Horde" },

    { 2758, "The Origins of Smithing", 210, {6040,6}, faction="Alliance", alternate=80241 },
    { 2756, "The Old Ways", 210, {7963,4, 7922,4}, faction="Horde" },
    { 2761, "Smelt On, Smelt Off", 210, {3860,40, 3575,40}, teaches=7926 },
    { 2762, "The Great Silver Deceiver", 210, {3860,40, 6037,5}, teaches=7927 },
    { 2763, "The Art of the Imbue", 210, {3860,40, 3864,4}, teaches=7928 },
    { 2771, "A Good Head On Your Shoulders", 210, {7931,2, 7928,1}, teaches=7937 },
    { 2772, "The World At Your Feet", 210, {7933,2, 7926,1}, teaches=7936 },
    { 2773, "The Mithril Kid", 210, {7930,2, 7927,1}, teaches=7935 },

    { 5283, "The Art of the Armorsmith", 200, {7937,4, 7936,2, 7935,1},
        faction="Alliance", path="armor", alternate=85713 },
    { 5301, "The Art of the Armorsmith", 200, {7937,4, 7936,2, 7935,1},
        faction="Horde", path="armor", alternate=85712 },
    { 5284, "The Way of the Weaponsmith", 200, {3853,4, 3855,4, 7941,2, 7945,2},
        faction="Alliance", path="weapon", alternate=82662 },
    { 5302, "The Way of the Weaponsmith", 200, {3853,4, 3855,4, 7941,2, 7945,2},
        faction="Horde", path="weapon" },

    { 5305, "Sweet Serenity", 250, {13351,1}, branch=17040, alternate=8869 },
    { 5306, "Snakestone of the Shadow Huntress", 250, {13352,1}, branch=17041 },
    { 5307, "Corruption", 250, {13350,1}, branch=17039 },
    { 7653, "Imperial Plate Belt", 265, {12359,20} },
    { 7654, "Imperial Plate Boots", 265, {12359,40} },
    { 7655, "Imperial Plate Bracer", 265, {12359,20} },
    { 7656, "Imperial Plate Chest", 265, {12359,60} },
    { 7657, "Imperial Plate Helm", 265, {12359,50} },
    { 7658, "Imperial Plate Leggings", 265, {12359,60} },
    { 7659, "Imperial Plate Shoulders", 265, {12359,20} },
    { 5127, "The Demon Forge", 270, {12847,1, 12806,1} },
    { 5124, "Fiery Plate Gauntlets", 275, {12812,1, 12655,6, 7078,2, 7910,4} },
    { 7649, "Enchanted Thorium Platemail: Volume I", 300, {18769,1}, book="I" },
    { 7650, "Enchanted Thorium Platemail: Volume II", 300, {18770,1}, book="II" },
    { 7651, "Enchanted Thorium Platemail: Volume III", 300, {18771,1}, book="III" },
}

ns.SmithingQuestItems = {
    [267416] = "Toughened Boar Hide", [275719] = "Weathered Spine",
    [12812] = "Unfired Plate Gauntlets", [12847] = "Soul Stained Pike",
    [12806] = "Unforged Rune Covered Breastplate", [13351] = "Crimson Hammersmith's Apron",
    [13352] = "Vosh'gajin's Snakestone", [13350] = "Insignia of the Black Guard",
}

-- The completed book starts the quest. Only plan for its halves until
-- the player has assembled it. Accepting the quest can consume that book.
for _, quest in ipairs(ns.SmithingQuests) do
    if quest.book then
        local item = quest[4][1]
        local bottom = 18779 + 2 * (item - 18769)
        local suffix = "Advanced Armorsmithing: Volume " .. quest.book
        ns.SmithingQuestItems[item] = "Enchanted Thorium Platemail: Volume " .. quest.book
        ns.SmithingQuestItems[bottom] = "Bottom Half of " .. suffix
        ns.SmithingQuestItems[bottom+1] = "Top Half of " .. suffix
        quest.halves = { {itemID=bottom+1, quantity=1}, {itemID=bottom, quantity=1} }
    end
end
