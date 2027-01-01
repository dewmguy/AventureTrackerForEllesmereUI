-- Direct enchants have no output item. Keep them out of product lookups.
-- Adapted from ProfessionBuddy's WoW Forever 1.60.1.71619 client data (MIT).
-- Commit b12800c183d492fb9f15d9f25f521d9dc8d0742a. See THIRD_PARTY_NOTICES.md.
local _, ns = ...
local data = {
    reagentNames = {
        [10998] = "Lesser Astral Essence",
        [11138] = "Small Glowing Shard",
        [12735] = "Frayed Abomination Stitching",
        [13180] = "Stratholme Holy Water",
    },
    rods = { 6218, 6339, 11130, 11145, 16207 }, -- strongest last
    rodRank = {},
    rodBySpell = {
        [14293] = 6218,
        [14807] = 6218,
        [14809] = 11130,
        [14810] = 11130,
        [17180] = 11145,
        [17181] = 11145,
        [25124] = 6218,
        [25125] = 6339,
        [25126] = 11130,
        [25127] = 11145,
        [25128] = 11145,
        [25129] = 16207,
        [25130] = 16207,
        [1245320] = 6218,
        [1245321] = 6218,
        [1248461] = 11130,
        [1248505] = 11145,
        [1248509] = 11145,
        [1248515] = 11145,
        [1248650] = 16207,
        [1248703] = 6339,
        [1248739] = 6339,
        [1248745] = 6339,
        [1248748] = 6339,
        [1248752] = 6339,
        [1248754] = 6339,
        [1248755] = 6339,
        [1248974] = 6339,
        [1249006] = 6339,
        [1249015] = 6339,
        [1249061] = 6339,
        [1249064] = 6339,
        [1249069] = 6339,
        [1249070] = 6339,
        [1249128] = 16207,
        [1249152] = 16207,
        [1249154] = 16207,
        [1263056] = 11130,
    },
    direct = {},
}
ns.EnchantingData = data
for tier, id in ipairs(data.rods) do data.rodRank[id] = tier end

-- Spell, yellow, grey, required rod, fallback name, then reagent ID/count pairs.
local function Enchant(spellID, yellowAt, greyAt, rod, name, ...)
    local reagents = {}
    for i = 1, select("#", ...), 2 do
        local itemID, quantity = select(i, ...)
        reagents[#reagents + 1] = { itemID = itemID, quantity = quantity }
    end
    data.direct[spellID] = {
        spellID = spellID, enchantName = name, yellowAt = yellowAt, greyAt = greyAt, reagents = reagents,
    }
    data.rodBySpell[spellID] = rod
end

Enchant(7420, 70, 110, 6218, "Enchant Chest - Inferior Stamina", 10940, 1)
Enchant(7418, 20, 25, 6218, "Enchant Bracer - Inferior Stamina", 247786, 1)
Enchant(7443, 80, 120, 6218, "Enchant Chest - Minor Intellect", 10938, 1)
Enchant(7426, 90, 130, 6218, "Enchant Chest - Minor Absorption", 10938, 1)
Enchant(7454, 95, 135, 6218, "Enchant Cloak - Minor Resistance", 10940, 1, 10938, 1)
Enchant(7457, 100, 140, 6218, "Enchant Bracer - Minor Stamina", 10940, 2)
Enchant(7748, 105, 145, 6218, "Enchant Chest - Lesser Stamina", 10940, 1, 10938, 1)
Enchant(7766, 105, 145, 6218, "Enchant Bracer - Minor Spirit", 10938, 1)
Enchant(7771, 110, 150, 6218, "Enchant Cloak - Minor Protection", 10940, 2)
Enchant(1248458, 110, 150, 6218, "Enchant Bracer - Minor Intellect", 10938, 1)
Enchant(7428, 80, 120, 6218, "Enchant Bracer - Minor Deflect", 10938, 1)
Enchant(7776, 115, 155, 6218, "Enchant Chest - Lesser Intellect", 10938, 2)
Enchant(7779, 115, 155, 6218, "Enchant Bracer - Minor Agility", 10940, 1, 10938, 2)
Enchant(7782, 115, 155, 6218, "Enchant Bracer - Minor Strength", 10940, 3)
Enchant(7786, 120, 160, 6218, "Enchant Weapon - Minor Beastslayer", 10940, 2, 10939, 1)
Enchant(7788, 120, 160, 6218, "Enchant Weapon - Minor Striking", 10940, 1, 10938, 1, 10978, 1)
Enchant(1248459, 120, 160, 6218, "Enchant Bracer - Minor Healing Power", 10938, 2)
Enchant(7745, 130, 170, 6218, "Enchant 2H Weapon - Minor Impact", 10940, 1, 10978, 1)
Enchant(7793, 130, 170, 6218, "Enchant 2H Weapon - Lesser Intellect", 10938, 4)
Enchant(13378, 130, 170, 6218, "Enchant Shield - Minor Stamina", 10998, 1, 10940, 1)
Enchant(13380, 135, 175, 6218, "Enchant 2H Weapon - Lesser Spirit", 10998, 1, 10940, 3)
Enchant(13419, 135, 175, 6339, "Enchant Cloak - Minor Agility", 10998, 1)
Enchant(13421, 140, 180, 6218, "Enchant Cloak - Lesser Protection", 10940, 3, 10978, 1)
Enchant(13464, 140, 180, 6339, "Enchant Shield - Lesser Protection", 10940, 1, 10978, 1)
Enchant(7857, 145, 185, 6339, "Enchant Chest - Stamina", 10940, 2, 10998, 1)
Enchant(7859, 145, 185, 6339, "Enchant Bracer - Lesser Spirit", 10998, 1)
Enchant(7861, 150, 190, 6339, "Enchant Cloak - Lesser Fire Resistance", 6371, 1, 10998, 1)
Enchant(7863, 150, 190, 6339, "Enchant Boots - Minor Stamina", 10940, 4)
Enchant(7867, 150, 190, 6339, "Enchant Boots - Minor Agility", 10940, 3, 10998, 1)
Enchant(13485, 155, 195, 6339, "Enchant Shield - Lesser Spirit", 10998, 1, 10940, 2)
Enchant(13501, 155, 195, 6339, "Enchant Bracer - Lesser Stamina", 11083, 1)
Enchant(13522, 160, 200, 6339, "Enchant Cloak - Lesser Shadow Resistance", 10998, 1, 6048, 1)
Enchant(13503, 165, 205, 6339, "Enchant Weapon - Lesser Striking", 11083, 1, 11084, 1)
Enchant(13536, 165, 205, 6339, "Enchant Bracer - Lesser Strength", 11083, 1)
Enchant(13538, 165, 205, 6339, "Enchant Chest - Lesser Absorption", 10940, 1, 10998, 1, 11084, 1)
Enchant(1248460, 165, 205, 6339, "Enchant Bracer - Lesser Agility", 11134, 1)
Enchant(1248757, 140, 180, 6339, "Enchant Weapon - Insight", 10940, 10, 11084, 4, 11082, 4, 249391, 4, 249399, 4)
Enchant(1248760, 140, 180, 6339, "Enchant Weapon - Recovery", 11083, 6, 11084, 4, 11082, 6, 249391, 4, 2775, 4)
Enchant(1248805, 140, 180, 6339, "Enchant Weapon - Revelation", 11083, 8, 11084, 6, 11082, 2, 249409, 2, 249410, 4)
Enchant(13529, 170, 210, 6339, "Enchant 2H Weapon - Lesser Impact", 11083, 1, 11084, 1)
Enchant(13607, 170, 210, 6339, "Enchant Chest - Intellect", 11082, 1)
Enchant(13612, 170, 210, 6339, "Enchant Gloves - Mining", 11083, 1, 2772, 1)
Enchant(13617, 170, 210, 6339, "Enchant Gloves - Herbalism", 11083, 1, 3356, 1)
Enchant(13620, 170, 210, 6339, "Enchant Gloves - Fishing", 11083, 1, 6370, 1)
Enchant(13622, 175, 215, 6339, "Enchant Bracer - Lesser Intellect", 11082, 1)
Enchant(13626, 175, 215, 6339, "Enchant Chest - Minor Stats", 10998, 1, 11083, 1, 11084, 1)
Enchant(13631, 175, 215, 11130, "Enchant Shield - Lesser Stamina", 11134, 1)
Enchant(13635, 175, 215, 11130, "Enchant Cloak - Defense", 11138, 1, 11083, 1)
Enchant(13637, 180, 220, 11130, "Enchant Boots - Lesser Agility", 11083, 1)
Enchant(13640, 180, 220, 11130, "Enchant Chest - Greater Stamina", 11083, 2)
Enchant(13642, 185, 225, 11130, "Enchant Bracer - Spirit", 11134, 1)
Enchant(13644, 190, 230, 11130, "Enchant Boots - Lesser Stamina", 11083, 2)
Enchant(13646, 190, 230, 11130, "Enchant Bracer - Lesser Deflection", 11134, 1, 11083, 1)
Enchant(13648, 190, 230, 11130, "Enchant Bracer - Stamina", 11083, 3)
Enchant(13653, 195, 235, 11130, "Enchant Weapon - Lesser Beastslayer", 5637, 1, 11138, 1)
Enchant(13655, 195, 235, 11130, "Enchant Weapon - Lesser Elemental Slayer", 7067, 1, 11138, 1)
Enchant(13657, 195, 235, 11130, "Enchant Cloak - Fire Resistance", 11134, 1, 7068, 1)
Enchant(13659, 200, 240, 11130, "Enchant Shield - Spirit", 11134, 1, 11137, 1)
Enchant(13661, 200, 240, 11130, "Enchant Bracer - Strength", 11137, 1)
Enchant(13663, 205, 245, 11130, "Enchant Chest - Greater Intellect", 11134, 1)
Enchant(13687, 210, 250, 11130, "Enchant Boots - Lesser Spirit", 11134, 2)
Enchant(21931, 210, 250, 11130, "Enchant Weapon - Winter's Might", 11135, 1, 11137, 1, 11139, 1, 3819, 1)
Enchant(1248497, 225, 265, 11130, "Enchant Bracer - Agility", 11137, 1)
Enchant(13689, 215, 255, 11130, "Enchant Shield - Lesser Block", 11135, 1, 11137, 1, 11139, 1)
Enchant(13693, 215, 255, 11130, "Enchant Weapon - Striking", 11135, 1, 11139, 1)
Enchant(13695, 220, 260, 11130, "Enchant 2H Weapon - Impact", 11137, 2, 11139, 1)
Enchant(13698, 220, 260, 11130, "Enchant Gloves - Skinning", 11137, 1, 7392, 1)
Enchant(13700, 220, 260, 11130, "Enchant Chest - Lesser Stats", 11135, 1, 11137, 1, 11139, 1)
Enchant(13746, 225, 265, 11145, "Enchant Cloak - Greater Defense", 11137, 1)
Enchant(13794, 225, 265, 11145, "Enchant Cloak - Resistance", 11174, 1)
Enchant(1248498, 225, 265, 11145, "Enchant Bracer - Lesser Healing Power", 11134, 2)
Enchant(13815, 230, 270, 11145, "Enchant Gloves - Agility", 11137, 1)
Enchant(13817, 230, 270, 11145, "Enchant Shield - Stamina", 11137, 2)
Enchant(13822, 230, 270, 11145, "Enchant Bracer - Intellect", 11174, 1)
Enchant(1248510, 230, 270, 11145, "Enchant 2H Weapon - Lesser Agility", 11137, 2, 11139, 1, 11174, 1)
Enchant(1249019, 225, 265, 11145, "Enchant Necklace - Strength", 11175, 4, 11178, 2, 11176, 10, 249410, 4, 249425, 4)
Enchant(1249057, 225, 265, 11145, "Enchant Necklace - Spell Power", 11175, 5, 11178, 2, 11176, 8, 249409, 2, 249430, 2)
Enchant(1249058, 225, 265, 11145, "Enchant Necklace - Healing Power", 11175, 3, 11178, 2, 11176, 4, 249391, 4, 249424, 4)
Enchant(1249059, 225, 265, 11145, "Enchant Necklace - Agility", 11175, 2, 11178, 2, 11176, 6, 249410, 4, 249430, 2)
Enchant(1249060, 225, 265, 11145, "Enchant Necklace - Deflection", 11175, 8, 11178, 2, 11176, 2, 249409, 2, 249430, 2)
Enchant(13836, 235, 275, 11145, "Enchant Boots - Stamina", 11137, 2)
Enchant(13841, 235, 275, 11145, "Enchant Gloves - Advanced Mining", 11137, 2, 6037, 1)
Enchant(13846, 240, 280, 11145, "Enchant Bracer - Greater Spirit", 11174, 1, 11137, 1)
Enchant(13858, 240, 280, 11145, "Enchant Chest - Superior Stamina", 11137, 3)
Enchant(1248511, 240, 280, 11145, "Enchant 2H Weapon - Lesser Strength", 11137, 1, 11139, 1, 11174, 2)
Enchant(1249071, 225, 265, 6339, "Enchant Chest - Absorption", 11176, 10, 11175, 4, 11178, 2)
Enchant(13868, 245, 285, 11145, "Enchant Gloves - Advanced Herbalism", 11137, 2, 8838, 1)
Enchant(13882, 245, 285, 11145, "Enchant Cloak - Lesser Agility", 11174, 1)
Enchant(13887, 245, 285, 11145, "Enchant Gloves - Strength", 11174, 1, 11137, 2)
Enchant(13890, 245, 285, 11145, "Enchant Boots - Minor Speed", 11177, 1, 7909, 1, 11174, 1)
Enchant(13905, 250, 290, 11145, "Enchant Shield - Greater Spirit", 11174, 2, 11176, 1)
Enchant(13915, 250, 290, 11145, "Enchant Weapon - Demonslaying", 11177, 1, 11176, 1, 9224, 1)
Enchant(13917, 250, 290, 11145, "Enchant Chest - Superior Intellect", 11175, 1)
Enchant(13931, 255, 295, 11145, "Enchant Bracer - Deflection", 11174, 2, 11176, 1)
Enchant(13933, 255, 295, 11145, "Enchant Shield - Frost Resistance", 11178, 1, 3829, 1)
Enchant(13935, 255, 295, 11145, "Enchant Boots - Agility", 11175, 1)
Enchant(13937, 260, 300, 11145, "Enchant 2H Weapon - Greater Impact", 11178, 1, 11176, 1)
Enchant(13939, 260, 300, 11145, "Enchant Bracer - Greater Strength", 11176, 1, 11174, 2)
Enchant(1248500, 260, 300, 11145, "Enchant Bracer - Greater Agility", 11176, 3, 11174, 1)
Enchant(13941, 265, 305, 11145, "Enchant Chest - Stats", 11178, 1, 11176, 1, 11175, 1)
Enchant(13943, 265, 305, 11145, "Enchant Weapon - Greater Striking", 11178, 1, 11175, 1)
Enchant(13945, 265, 305, 11145, "Enchant Bracer - Greater Stamina", 11176, 3)
Enchant(13947, 270, 310, 11145, "Enchant Gloves - Riding Skill", 11178, 1, 11176, 2)
Enchant(13948, 270, 310, 11145, "Enchant Gloves - Minor Haste", 11178, 1, 8153, 1)
Enchant(1248528, 270, 310, 11145, "Enchant Gloves - Advanced Skinning", 11176, 2, 15407, 1)
Enchant(20008, 275, 315, 11145, "Enchant Bracer - Greater Intellect", 16202, 2)
Enchant(20020, 280, 320, 11145, "Enchant Boots - Greater Stamina", 11176, 6)
Enchant(13898, 285, 325, 11145, "Enchant Weapon - Fiery Weapon", 11177, 2, 7078, 1)
Enchant(20014, 285, 325, 11145, "Enchant Cloak - Greater Resistance", 16202, 1, 7077, 1, 7075, 1, 7079, 1, 7081, 1, 7972, 1)
Enchant(20017, 285, 325, 11145, "Enchant Shield - Greater Stamina", 11176, 6)
Enchant(20009, 290, 330, 11145, "Enchant Bracer - Superior Spirit", 16202, 2, 11176, 7)
Enchant(20012, 290, 330, 11145, "Enchant Gloves - Greater Agility", 16202, 2, 16204, 2)
Enchant(20024, 295, 335, 11145, "Enchant Boots - Spirit", 16203, 2, 16202, 1)
Enchant(20026, 295, 335, 11145, "Enchant Chest - Major Stamina", 16204, 6, 14343, 1)
Enchant(20016, 300, 340, 11145, "Enchant Shield - Superior Spirit", 16203, 2, 16204, 4)
Enchant(1328948, 280, 300, 11145, "Enchant Boots - Speed", 11178, 2, 11176, 8, 11175, 2, 12361, 1)
Enchant(20015, 305, 345, 11145, "Enchant Cloak - Superior Defense", 16204, 8)
Enchant(20029, 305, 345, 11145, "Enchant Weapon - Icy Chill", 14343, 4, 7080, 1, 7082, 1, 13467, 1)
Enchant(20028, 310, 350, 11145, "Enchant Chest - Major Intellect", 16203, 3, 14343, 1)
Enchant(23799, 310, 350, 16207, "Enchant Weapon - Strength", 14344, 6, 16203, 6, 16204, 4, 7076, 2)
Enchant(23800, 310, 350, 16207, "Enchant Weapon - Agility", 14344, 6, 16203, 6, 16204, 4, 7082, 2)
Enchant(23801, 310, 350, 16207, "Enchant Bracer - Mana Regeneration", 16204, 16, 16203, 4, 7080, 2)
Enchant(27837, 310, 350, 16207, "Enchant 2H Weapon - Agility", 14344, 10, 16203, 6, 16204, 14, 7082, 4)
Enchant(1248668, 295, 300, 16207, "Enchant 2H Weapon - Strength", 14344, 8, 16203, 10, 16204, 8, 12363, 4)
Enchant(20010, 315, 355, 11145, "Enchant Bracer - Superior Strength", 16204, 6, 16203, 6)
Enchant(20013, 315, 355, 11145, "Enchant Gloves - Greater Strength", 16203, 4, 16204, 4)
Enchant(20023, 315, 355, 11145, "Enchant Boots - Greater Agility", 16203, 8)
Enchant(20030, 315, 355, 16207, "Enchant 2H Weapon - Superior Impact", 14344, 4, 16204, 10)
Enchant(20033, 315, 355, 16207, "Enchant Weapon - Unholy Weapon", 14344, 4, 12808, 4)
Enchant(1248599, 315, 355, 11145, "Enchant Bracer - Superior Agility", 16204, 3, 16203, 3, 14344, 1)
Enchant(1294054, 295, 300, 16207, "Enchant Gloves - Lotus Claw", 248822, 1, 14343, 2, 16204, 12, 16202, 4)
Enchant(20011, 320, 360, 11145, "Enchant Bracer - Superior Stamina", 16204, 15)
Enchant(20025, 320, 360, 16207, "Enchant Chest - Greater Stats", 14344, 4, 16204, 15, 16203, 10)
Enchant(20031, 320, 360, 16207, "Enchant Weapon - Superior Striking", 14344, 2, 16203, 10)
Enchant(20032, 320, 360, 16207, "Enchant Weapon - Lifestealing", 14344, 6, 12808, 6, 12803, 6)
Enchant(20034, 320, 360, 16207, "Enchant Weapon - Crusader", 14344, 4, 12811, 2)
Enchant(20035, 320, 360, 16207, "Enchant 2H Weapon - Major Spirit", 16203, 12, 14344, 2)
Enchant(20036, 320, 360, 16207, "Enchant 2H Weapon - Major Intellect", 16203, 12, 14344, 2)
Enchant(22749, 320, 360, 16207, "Enchant Weapon - Spell Power", 14344, 4, 16203, 12, 7078, 4, 7080, 4, 7082, 4, 13926, 2)
Enchant(22750, 320, 360, 16207, "Enchant Weapon - Healing Power", 14344, 4, 16203, 8, 12803, 6, 7080, 6, 12811, 1)
Enchant(23802, 320, 360, 16207, "Enchant Bracer - Healing Power", 14344, 2, 16204, 20, 16203, 4, 12803, 6)
Enchant(23803, 320, 360, 16207, "Enchant Weapon - Mighty Spirit", 14344, 10, 16203, 8, 16204, 15)
Enchant(23804, 320, 360, 16207, "Enchant Weapon - Mighty Intellect", 14344, 15, 16203, 12, 16204, 20)
Enchant(25072, 320, 360, 16207, "Enchant Gloves - Threat", 20725, 4, 14344, 6, 18512, 8)
Enchant(25073, 320, 360, 16207, "Enchant Gloves - Shadow Power", 20725, 3, 14344, 10, 12808, 6)
Enchant(25074, 320, 360, 16207, "Enchant Gloves - Frost Power", 20725, 3, 14344, 10, 7080, 4)
Enchant(25078, 320, 360, 16207, "Enchant Gloves - Fire Power", 20725, 2, 14344, 10, 7078, 4)
Enchant(25079, 320, 360, 16207, "Enchant Gloves - Healing Power", 20725, 3, 14344, 8, 12811, 1)
Enchant(25080, 320, 360, 16207, "Enchant Gloves - Superior Agility", 20725, 3, 14344, 8, 7082, 4)
Enchant(25081, 320, 360, 16207, "Enchant Cloak - Greater Fire Resistance", 20725, 3, 14344, 8, 7078, 4)
Enchant(25082, 320, 360, 16207, "Enchant Cloak - Greater Nature Resistance", 20725, 2, 14344, 8, 12803, 4)
Enchant(25083, 320, 360, 16207, "Enchant Cloak - Stealth", 20725, 3, 14344, 8, 13468, 2)
Enchant(25084, 320, 360, 16207, "Enchant Cloak - Subtlety", 20725, 4, 14344, 6, 11754, 2)
Enchant(25086, 320, 360, 16207, "Enchant Cloak - Dodge", 20725, 3, 14344, 8, 12809, 8)
Enchant(1213622, 320, 360, 16207, "Enchant Gloves - Holy Power", 20725, 2, 14344, 5, 13180, 2, 12735, 1)
Enchant(1213626, 320, 360, 16207, "Enchant Gloves - Arcane Power", 20725, 2, 14344, 5, 12753, 1)
Enchant(1219577, 320, 360, 16207, "Enchant Off-Hand - Superior Intellect", 20725, 2, 16204, 18, 7082, 2)
Enchant(1219578, 320, 360, 16207, "Enchant Off-Hand - Excellent Spirit", 20725, 2, 16204, 18, 7080, 2)
Enchant(1219579, 320, 360, 16207, "Enchant Off-Hand - Wisdom", 14344, 6, 16204, 18, 7082, 1, 7080, 1)
Enchant(1219580, 320, 360, 16207, "Enchant 2H Weapon - Spellblasting", 20725, 3, 16204, 24, 12938, 1, 8831, 6)
Enchant(1219581, 320, 360, 16207, "Enchant Shield - Excellent Stamina", 14344, 6, 16204, 18, 7076, 2)
Enchant(1219587, 320, 360, 16207, "Enchant Cloak - Agility", 16203, 3, 16204, 9, 7078, 1)
Enchant(1220623, 320, 360, 16207, "Enchant Shield - Critical Strike", 14344, 5, 16204, 15, 12938, 1)
Enchant(1220624, 320, 360, 16207, "Enchant Bracer - Greater Spellpower", 16203, 3, 16204, 9, 12808, 12, 8831, 2)
Enchant(1248607, 320, 360, 16207, "Enchant 2H Weapon - Mighty Spell Power", 248819, 2, 16203, 6, 7076, 4, 12808, 4, 20725, 2, 248820, 2)
Enchant(1248636, 320, 360, 16207, "Enchant 2H Weapon - Mighty Healing Power", 248819, 4, 16203, 6, 249726, 4, 249274, 4, 20725, 4, 248820, 4)
Enchant(1248640, 320, 360, 16207, "Enchant Gloves - Superior Strength", 20725, 4, 16203, 8, 7076, 2)
Enchant(1248645, 320, 360, 16207, "Enchant Gloves - Natural Power", 20725, 2, 14344, 5, 248822, 4)
Enchant(1248661, 320, 360, 11145, "Enchant Bracer - Superior Intellect", 16203, 10)
Enchant(1248665, 320, 360, 11145, "Enchant Bracer - Superior Deflection", 14344, 3)
