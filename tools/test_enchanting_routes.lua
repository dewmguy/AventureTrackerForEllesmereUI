-- Run from the addon directory with Lua 5.1+ or Fengari.
-- Direct enchants are learned spells with reagents and no crafted item link.
local ns = { BudgetedSort=table.sort, YieldForBudget=function() end }
local db, settings, bags, learned, rank, opened
local names = {
    [7771]="Enchant Cloak - Minor Protection",
    [13378]="Enchant Shield - Minor Stamina",
    [7795]="Runed Silver Rod",
}
local costs = { [10940]=2, [10998]=1 }
local reagents = {
    [7771]={{10940,2}},
    [13378]={{10998,1},{10940,1}},
    [7795]={{6338,1},{10940,3},{10938,4},{1210,1}},
}
function CreateFrame() return { RegisterEvent=function() end, SetScript=function() end } end
function wipe(t) for key in pairs(t) do t[key]=nil end return t end
function GetProfessions() return 1 end
function GetProfessionInfo() return "Enchanting",1,rank,225,nil,nil,333 end
function GetItemCount(id) return bags[id] or 0 end
function UnitLevel() return 40 end
function UnitFactionGroup() return "Alliance" end
function IsSpellKnown() return false end -- learned state must come from the scan
function ns.DB() return db end
function ns.CharacterKey() return "Enchanter" end
function ns.Get(k) return settings[k] end
function ns.Set(k,v) settings[k]=v end
function ns.GetMarketPrice(id) return costs[id] or 50000 end
function ns.IsCombatRestricted() return false end
function ns.RegisterProvider() end
C_Spell = { GetSpellName=function(id) return names[id] end }
C_Item = {
    GetItemCount=GetItemCount,
    GetItemNameByID=function(id) return ns.RecipeCatalogData.names[id] end,
}
C_TradeSkillUI = {
    GetBaseProfessionInfo=function() return { professionName="Enchanting", professionID=333 } end,
    GetAllRecipeIDs=function() return {7771,13378,7795} end,
    GetRecipeInfo=function(id)
        return { learned=learned[id]==true, name=names[id], icon=135913,
            relativeDifficulty=rank>=200 and 3 or 0 }
    end,
    GetRecipeItemLink=function(id) if id==7795 then return "item:6339" end end,
    GetRecipeSchematic=function(id)
        local slots={}
        for i,pair in ipairs(reagents[id]) do
            slots[i]={ quantityRequired=pair[2], reagents={{itemID=pair[1]}} }
        end
        return { reagentSlotSchematics=slots }
    end,
    OpenRecipe=function(id) opened=id end,
}
for _,file in ipairs({"Data/RecipeCatalog","Data/ProfessionTraining","Data/Enchanting",
                      "RecipeCatalog","ProfessionRoutes","Professions"}) do
    assert(loadfile(file..".lua"))("Test",ns)
end

local function scan(skill,known,inventory)
    db,settings,rank,learned,bags = {},{},skill,known,inventory
    assert(ns.ScanProfessionRecipes(true))
    return ns.GetProfessionRecipeCache(333)
end
local function plan()
    local profession=ns.GetProfessionList()[1]
    local route,candidates=ns.GetProfessionRouteCandidate(profession,1453)
    local rows={}
    ns.BeginProfessionRouteBuild(false)
    ns.AddProfessionRouteRow(rows,profession,{profession},1453)
    ns.DiscardProfessionRouteBuild()
    return route,rows,candidates
end
local function checkEnchant(spell)
    local route,rows=plan()
    assert(route and route.learned and route.entry.spellID==spell,
        "expected "..names[spell]..", got "..tostring(route and route.entry.spellID))
    local header=rows[1]
    assert(header.spellID==spell and header.label():find(names[spell],1,true))
    assert(not header.label():find(names[spell].."s",1,true),"pluralized enchant name")
    assert(route.expectedCrafts>0 and #rows==1+#reagents[spell])
    local byKey={}
    for _,row in ipairs(rows) do byKey[row.key]=row end
    header.onClick()
    for _,pair in ipairs(reagents[spell]) do
        local material=assert(byKey["profession-route-material-333-"..pair[1]])
        assert(material.visible() and material.label:match("^~?(%d+)x ")==tostring(route.expectedCrafts*pair[2]))
    end
    opened=nil
    header.onIconClick()
    assert(opened==spell)
    opened=nil
    header.onRightClick()
    assert(opened==spell)
end

local cache=scan(75,{[7771]=true},{[6218]=1,[10940]=200})
local cloak=assert(cache.recipes["7771"])
assert(not cloak.resultItemID and cloak.reagents[1].quantity==2)
assert(not cache.recipes["13378"])
checkEnchant(7771)
print("PASS direct enchant scan, material totals, spell name and recipe shortcuts")

-- Even enough materials for twenty rods should not make them a leveling plan.
scan(110,{[13378]=true,[7795]=true},
    {[6339]=1,[10940]=200,[10998]=200,[6338]=20,[10938]=80,[1210]=20})
checkEnchant(13378)
local shield,shieldRows=plan()
assert(shield.target==130 and shield.expectedCrafts==20)
assert(shieldRows[1].label():find("20x Enchant Shield - Minor Stamina to reach 130",1,true))
assert(shieldRows[2].label=="20x Lesser Astral Essence" and shieldRows[3].label=="20x Strange Dust")
bags[6339]=nil
local route,toolRows=plan()
assert(route and route.entry.spellID==13378 and route.missingRod)
assert(#toolRows==4 and toolRows[1].state=="warning")
assert(toolRows[2].label=="Runed Copper Rod" and toolRows[2].detail:find("Bring one",1,true))
assert(toolRows[3].label=="20x Lesser Astral Essence")

-- A rod does not get consumed. One higher tier tool satisfies the entire batch.
local profession=ns.GetProfessionList()[1]
ns.BeginProfessionRouteBuild(false)
ns.PrepareProfessionRouteCandidate(profession,1453,false)
ns.FinalizeProfessionRouteBuild()
ns.CommitProfessionRouteBuild()
local missing=ns.GetCommittedProfessionRouteInventorySignature()
bags[11130]=1
assert(missing~=ns.GetProfessionRouteInventorySignature())
ns.BeginProfessionRouteBuild(true)
local updated={}
ns.AddProfessionRouteRow(updated,profession,{profession},1453,nil,true)
assert(#updated==3 and updated[1].state=="ready")
ns.DiscardProfessionRouteBuild()
print("PASS cheap shield enchant outranks a stocked rod, no bulk rods with a missing tool")

-- Both available, learned and orange. Two Lesser Magic Essences compete
-- against one Lesser Astral Essence, plus one Strange Dust on either path.
assert(ns.MarkProfessionRecipeCachesDirty(7779))
costs[10938],costs[10998]=10,25
assert(plan().entry.spellID==7779)
costs[10998]=15
assert(plan().entry.spellID==13378)
costs[10938],costs[10998]=nil,1
print("PASS a change in reagent prices switches the recommended enchant")

-- Direct enchants have no product item. Apply the same bonus to their casts.
scan(140,{[13378]=true},{[6339]=1,[10940]=200,[10998]=200})
function ns.GetWorkingOvertimeRank() return 5 end
local _,_,boosted=plan()
local foundShield=false
for _,candidate in ipairs(boosted) do
    if candidate.entry.spellID==13378 then
        assert(candidate.tier==4 and math.abs(candidate.chance-0.90)<0.0001)
        foundShield=true
    end
end
assert(foundShield)
ns.GetWorkingOvertimeRank=nil
print("PASS Working Overtime raises direct enchant chances without changing recipe color")

-- An available trainer service does not prove that the spell is learned.
cache=scan(110,{[7795]=true},{[6339]=1,[10940]=200,[10998]=200})
assert(not cache.recipes["13378"])
local choice,rows,candidates=plan()
for _,candidate in ipairs(candidates or {}) do
    assert(not candidate.learned or candidate.entry.spellID==7795,"unlearned enchant treated as known")
end
assert(choice and not choice.learned and rows[1].label():find("Learn ",1,true))
assert(not rows[1].onIconClick and not rows[1].onRightClick)
assert(ns.MarkProfessionRecipeCachesDirty(13378))
checkEnchant(13378)
scan(200,{[7771]=true,[13378]=true},{[6339]=1,[10940]=200,[10998]=200})
choice,rows,candidates=plan()
for _,candidate in ipairs(candidates or {}) do
    assert(candidate.entry.spellID~=7771 and candidate.entry.spellID~=13378,"gray enchant selected")
end
assert(not choice or (choice.entry.spellID~=7771 and choice.entry.spellID~=13378))
print("PASS unlearned spells cannot be applied and gray enchants disappear")

-- A live schematic wins over the fallback and its stale color does not
-- control planning after a skill change.
cache=scan(75,{[7771]=true},{[6218]=1,[10940]=200})
cache.recipes["7771"].reagents[1].quantity=1
choice,rows=plan()
assert(choice.entry.spellID==7771 and rows[2].label==choice.expectedCrafts.."x Strange Dust")
assert(ns.EnchantingData.direct[7771].reagents[1].quantity==2)
rank=150
choice,rows,candidates=plan()
for _,candidate in ipairs(candidates) do assert(candidate.entry.spellID~=7771) end
print("PASS character-specific reagent costs and skill changes without reopening Enchanting")

local facts=ns.GetProfessionTrainingBySpell(333)
local total=0
for id,entry in pairs(ns.EnchantingData.direct) do
    assert(facts[id] and facts[id].productID==0 and not facts[id].rank)
    assert(entry.greyAt>entry.yellowAt and entry.yellowAt>0 and #entry.reagents>0)
    assert(ns.EnchantingData.rodRank[ns.EnchantingData.rodBySpell[id]])
    for _,part in ipairs(entry.reagents) do assert(part.itemID>0 and part.quantity>0) end
    total=total+1
end
assert(total==170)
for _,skill in ipairs({1,100,150,200,290}) do
    scan(skill,{[7795]=true},{[6339]=1})
    local p={name="Enchanting",skillLineID=333,rank=skill,maxRank=300}
    for _,id in ipairs({7421,7795,13628,13702,20051}) do ns.MarkProfessionRecipeCachesDirty(id) end
    local _,options=ns.GetProfessionRouteCandidate(p,1453)
    for _,option in ipairs(options or {}) do
        assert(not ns.EnchantingData.rodRank[option.entry.productID],"reusable tool in leveling choices")
    end
end
print("PASS all 170 direct enchants match Forever training records and all five rod tiers are excluded")
