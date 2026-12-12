-------------------------------------------------------------------------------
-- Adventure Tracker: curated Forever character milestones.
--
-- These are deliberately limited to permanent class systems and exceptional
-- class rewards. Ordinary trained spells remain the class-trainer provider's
-- responsibility, while ordinary class quests remain in Quest Progress.
-------------------------------------------------------------------------------
local _, ns = ...

ns.CharacterMilestones = {
    DRUID = {
        {
            key = "bear-form", level = 10, label = "Bear Form",
            spellIDs = { 5487, 9634 }, iconSpellID = 5487,
            summary = "class-form quest",
            steps = {
                { "Begin the Bear Form quest", "A Druid trainer sends you to Moonglade." },
                { "Finish the trial before moving on", "Bear Form unlocks your first tanking form and several later abilities." },
            },
        },
        {
            key = "aquatic-form", level = 16, label = "Aquatic Form",
            spellIDs = { 1066 }, iconSpellID = 1066,
            summary = "class-form quest with substantial travel",
            steps = {
                { "Begin the Aquatic Form quest", "A Druid trainer sends you to Moonglade." },
                { "Plan for a long trip", "The trial sends you to distant coastal locations before returning to Moonglade." },
            },
        },
    },
    HUNTER = {
        {
            key = "pet-training", level = 10, label = "Pet Taming",
            allSpellIDs = { 1515, 6991 }, iconSpellID = 1515,
            summary = "class quest for Tame Beast and Feed Pet",
            steps = {
                { "Begin The Hunter's Path", "A Hunter trainer directs you to your race's taming instructor." },
                { "Complete the follow-up after taming", "Training the Beast teaches Feed Pet and the rest of the core pet controls." },
            },
        },
    },
    MAGE = {
        {
            key = "mages-wand", level = 30, label = "Mage's Wand",
            completedQuestIDs = { 1952 }, iconItemID = 7514,
            summary = "class quest with a choice of three spell-damage wands",
            steps = {
                { "Begin at a Mage trainer", "The quest chain leads to Tabetha in Dustwallow Marsh." },
                { "Expect a Scarlet Monastery Library step", "You will also need help with level 38-39 elementals in Arathi Highlands." },
            },
        },
    },
    PALADIN = {
        {
            key = "redemption", level = 12, label = "Redemption",
            spellIDs = { 7328, 10322, 10324, 20772, 20773 }, iconSpellID = 7328,
            summary = "class quest for your resurrection spell",
            steps = {
                { "Begin A Lesson in Divinity", "A Paladin trainer starts the race-specific quest chain." },
                { "Keep the Symbol of Life", "The quest provides the item needed for its resurrection trial." },
            },
        },
        {
            key = "warhorse", level = 40, label = "Paladin Warhorse",
            spellIDs = { 13819, 1279399 }, mountSpellIDs = { 13819, 1279399 },
            completedQuestIDs = { 1661, 94971 }, iconSpellID = 13819,
            summary = "free class mount and Apprentice Riding",
            steps = {
                {
                    "Begin your Paladin Warhorse quest",
                    "Visit your Paladin trainer to begin your Paladin Warhorse quest.",
                    starterQuestIDByRace = { [1] = 1661, [3] = 4485, [5] = 97022 },
                    starterSentence = true,
                },
                { "No gold or materials are required", "Completing the quest grants the mount and Apprentice Riding." },
            },
        },
        {
            key = "charger", level = 60, label = "Paladin Charger", excludeRaces = { 5 },
            spellIDs = { 23214 }, mountSpellIDs = { 23214 },
            completedQuestIDs = { 7647 }, iconSpellID = 23214,
            summary = "epic class mount with material and dungeon preparation",
            steps = {
                { "Set aside 350 gold", "The quest chain has three required payments." },
                { "Gather the barding materials", "6 Arcanite Bars, 10 Arthas' Tears, 40 Runecloth and 5 Stratholme Holy Water." },
                { "Reach Friendly with the Argent Dawn", "You will need 20 Enriched Manna Biscuits for the horse feed." },
                { "Plan two dungeon groups", "The final stages visit Dire Maul West and Scholomance." },
            },
        },
        {
            key = "forsaken-charger", level = 60, label = "Forsaken Charger", races = { 5 },
            spellIDs = { 1296534 }, mountSpellIDs = { 1296534 },
            completedQuestIDs = { 97185 }, iconSpellID = 1296534,
            summary = "epic class mount with material and dungeon preparation",
            steps = {
                {
                    "Begin your Forsaken Charger quest",
                    "Visit your Paladin trainer to begin your Forsaken Charger quest.",
                    starterQuestID = 97174,
                    starterSentence = true,
                },
                { "Prepare the barding and scryer materials", "The chain requires Arcanite Barding plus an Azerothian Diamond and a Pristine Black Diamond." },
                { "Plan two dungeon groups", "The final stages visit Dire Maul West and Scholomance." },
            },
        },
    },
    PRIEST = {
        { key = "human-divine-grace", races = { 1 }, level = 10, label = "Divine Grace", spellIDs = { 1277370 }, iconSpellID = 1277370, summary = "Human Priest racial spell" },
        { key = "human-feedback", races = { 1 }, level = 20, label = "Feedback", spellIDs = { 13896 }, iconSpellID = 13896, summary = "Human Priest racial spell" },
        { key = "dwarf-desperate-prayer", races = { 3 }, level = 10, label = "Desperate Prayer", spellIDs = { 13908 }, iconSpellID = 13908, summary = "Dwarf Priest racial spell" },
        { key = "dwarf-chastise", races = { 3 }, level = 20, label = "Chastise", spellIDs = { 1277331 }, iconSpellID = 1277331, summary = "Dwarf Priest racial spell" },
        { key = "night-elf-starshards", races = { 4 }, level = 10, label = "Starshards", spellIDs = { 10797 }, iconSpellID = 10797, summary = "Night Elf Priest racial spell" },
        { key = "night-elf-elunes-grace", races = { 4 }, level = 20, label = "Elune's Grace", spellIDs = { 2651 }, iconSpellID = 2651, summary = "Night Elf Priest racial spell" },
        { key = "undead-touch-of-weakness", races = { 5 }, level = 10, label = "Touch of Weakness", spellIDs = { 2652 }, iconSpellID = 2652, summary = "Undead Priest racial spell" },
        { key = "undead-dark-sacrifice", races = { 5 }, level = 20, label = "Dark Sacrifice", spellIDs = { 1277324 }, iconSpellID = 1277324, summary = "Undead Priest racial spell" },
        { key = "gnome-confounding-flash", races = { 7 }, level = 10, label = "Confounding Flash", spellIDs = { 1277455 }, iconSpellID = 1277455, summary = "Gnome Priest racial spell" },
        { key = "gnome-contingency-plan", races = { 7 }, level = 20, label = "Contingency Plan", spellIDs = { 1277462 }, iconSpellID = 1277462, summary = "Gnome Priest racial spell" },
        { key = "troll-hex-of-weakness", races = { 8 }, level = 10, label = "Hex of Weakness", spellIDs = { 9035 }, iconSpellID = 9035, summary = "Troll Priest racial spell" },
        { key = "troll-shadowguard", races = { 8 }, level = 20, label = "Shadowguard", spellIDs = { 18137 }, iconSpellID = 18137, summary = "Troll Priest racial spell" },
    },
    ROGUE = {
        {
            key = "poisons", level = 20, label = "Poisons",
            spellIDs = { 2842 }, skillID = 40, skillLevel = 1, iconSpellID = 2842,
            summary = "class quest for the Poison skill",
            steps = {
                { "Begin at a Rogue trainer", "The trainer starts the faction-specific poison quest chain." },
                { "Bring your Thieves' Tools", "The quest tests Pick Pocket and lockpicking before teaching Poisons." },
            },
        },
    },
    SHAMAN = {
        { key = "earth-totem", level = 4, label = "Earth Totem", spellIDs = { 8071 }, itemIDs = { 5175 }, iconItemID = 5175, summary = "first elemental totem quest" },
        { key = "fire-totem", level = 10, label = "Fire Totem", spellIDs = { 3599 }, itemIDs = { 5176 }, iconItemID = 5176, summary = "elemental totem quest" },
        {
            key = "water-totem", level = 20, label = "Water Totem",
            spellIDs = { 5394 }, itemIDs = { 5177 }, iconItemID = 5177,
            summary = "long elemental totem quest with substantial travel",
            steps = {
                { "Train Ghost Wolf before setting out", "The Water Totem chain sends you across several zones." },
                { "Begin at a Shaman trainer", "The trainer directs you to your faction's elemental guide." },
            },
        },
        { key = "air-totem", level = 30, label = "Air Totem", itemIDs = { 5178 }, iconItemID = 5178, summary = "final elemental totem quest" },
    },
    WARLOCK = {
        { key = "voidwalker", level = 10, label = "Summon Voidwalker", spellIDs = { 697 }, iconSpellID = 697, summary = "class quest for your tanking demon" },
        { key = "succubus-incubus", level = 20, label = "Summon Succubus or Incubus", spellIDs = { 712, 366222 }, iconSpellID = 712, summary = "class quest for a control-focused demon" },
        { key = "felhunter", level = 30, label = "Summon Felhunter", spellIDs = { 691 }, iconSpellID = 691, summary = "class quest for an anti-caster demon" },
        {
            key = "felsteed", level = 40, label = "Warlock Felsteed",
            spellIDs = { 5784 }, mountSpellIDs = { 5784 },
            completedQuestIDs = { 4490 }, iconSpellID = 5784,
            summary = "free class mount and Apprentice Riding",
            steps = {
                {
                    "Begin your Warlock Felsteed quest",
                    "Visit your Warlock trainer to begin your Warlock Felsteed quest.",
                    starterQuestID = 4490,
                    starterQuestIDByRace = { [1] = 4488, [2] = 4489, [5] = 4489, [7] = 4487, [8] = 4489 },
                    starterSentence = true,
                },
                { "No materials are required", "Speaking with Strahad completes the short Felsteed quest." },
            },
        },
        {
            key = "infernal", level = 50, label = "Inferno",
            spellIDs = { 1122 }, iconSpellID = 1122,
            summary = "class quest for summoning an Infernal",
            steps = { { "Begin What Niby Commands", "A Warlock trainer directs you to Niby the Almighty in Felwood." } },
        },
        {
            key = "dreadsteed", level = 60, label = "Warlock Dreadsteed",
            spellIDs = { 23161 }, mountSpellIDs = { 23161 },
            completedQuestIDs = { 7631 }, iconSpellID = 23161,
            summary = "epic class mount with material and dungeon preparation",
            steps = {
                { "Save at least 150 gold", "Xorothian Stardust is required; reusable ritual items can add up to 250 gold." },
                { "Gather the crafted materials", "35 Black Dragonscales, 10 Elixirs of Shadow Power, 6 Large Brilliant Shards, 25 Dark Iron Ore and 3 Arcanite Bars." },
                { "Ask another Warlock about ritual items", "A Warlock who already owns the reusable items can save you their 250 gold cost." },
                { "Plan two dungeon groups", "The chain visits Scholomance and ends with the ritual in Dire Maul West." },
            },
        },
        { key = "doomguard", level = 60, label = "Ritual of Doom", spellIDs = { 18540 }, iconSpellID = 18540, summary = "class quest for summoning a Doomguard" },
    },
    WARRIOR = {
        { key = "defensive-stance", level = 10, label = "Defensive Stance", spellIDs = { 71 }, iconSpellID = 71, summary = "class quest for tanking stance and Taunt" },
        {
            key = "berserker-stance", level = 30, label = "Berserker Stance",
            spellIDs = { 2458 }, iconSpellID = 2458, summary = "class quest on Fray Island",
            steps = {
                { "Bring a healing potion", "The Affray ends with a fast-attacking level 33 opponent." },
                { "Travel to Fray Island", "It lies off the Barrens coast south of Ratchet." },
            },
        },
        {
            key = "whirlwind-weapon", level = 30, label = "Whirlwind Weapon",
            completedQuestIDs = { 1792 }, iconItemID = 6975, summary = "iconic class weapon quest",
            steps = {
                { "Gather 8 Liferoot and 30 Bloodscalp Tusks", "The tusks come from Bloodscalp trolls in Stranglethorn Vale." },
                { "Gather 8 of each elemental charm", "Burning, Cresting and Thundering Charms come from elementals in Arathi Highlands." },
                { "Bring help for Cyclonian", "The final summon is a level 40 elite." },
            },
        },
    },
}
