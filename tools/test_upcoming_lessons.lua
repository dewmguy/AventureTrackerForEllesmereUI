-- Run from the addon directory with Lua 5.1+ or Fengari.
local ns = {BudgetedSort=table.sort, YieldForBudget=function() end}
local settings = {
    showProfessions=true, showProfessionProgress=true, showProfessionCaps=true,
    showProfessionTrainerRecipes=true, showUpcomingProfessionTraining=true,
    questPlaceMapPinsDirectly=true,
}
local bags, bank, known, db = {}, {}, {}, {}
local who, faction, level = "A", "Alliance", 40
local skill, rank, cap, build, pin, tooltipItem
GameTooltip = {
    SetOwner=function() end, SetItemByID=function(_,id) tooltipItem=id end,
    AddLine=function() end, Show=function() end,
}
local names = {[129]="First Aid", [164]="Blacksmithing", [185]="Cooking", [186]="Mining", [356]="Fishing"}
function wipe(t) for key in pairs(t) do t[key]=nil end return t end
function CreateFrame() return {RegisterEvent=function() end, SetScript=function() end} end
function GetProfessions() return 1 end
function GetProfessionInfo() return names[skill],1,rank,cap,nil,nil,skill end
function UnitLevel() return level end
function UnitFactionGroup() return faction end
function IsSpellKnown(id) return known[id] end
function GetItemCount(id, all) return (bags[id] or 0) + (all and bank[id] or 0) end
function ns.DB() return db end
function ns.Get(k) return settings[k] end
function ns.Set(k,v) settings[k]=v end
function ns.CharacterKey() return who end
local currentMap=1453
function ns.GetZoneName() return "Stormwind City",currentMap end
function ns.RegisterProvider(id, _, f) if id=="professions" then build=f end end
function ns.ActivateMapPin(...) pin={...} end
local repaints=0
function ns.RequestPresentationRefresh() repaints=repaints+1 end
for _,file in ipairs({"Data/RecipeCatalog","Data/RecipeSourceIndex","Data/ProfessionTraining",
                      "RecipeCatalog","ProfessionRoutes","Professions"}) do
    assert(loadfile(file..".lua"))("Test",ns)
end

local function index(sections)
    local result={}
    for _,row in ipairs(sections[1] and sections[1].rows or {}) do
        assert(not result[row.key],row.key)
        result[row.key]=row
    end
    return result
end
local function run(id, points, maximum, reason)
    skill,rank,cap=id,points,maximum
    local quick
    local sections=build(reason or "SKILL_LINES_CHANGED",function(rows) quick=index(rows) end,reason~=nil)
    ns.OnProfessionProviderCommitted()
    return index(sections),quick
end
local function has(text,part) return text and text:find(part,1,true) end
local function checkPin(row,map,x,y)
    pin=nil
    row.onClick()
    assert(pin[1]==map and pin[2]==x and pin[3]==y and pin[5]==settings.questPlaceMapPinsDirectly)
end

-- The next threshold never contributes to the current trainer bill.
local nextFA="next-trainer-129"
local rows,quick=run(129,104,150)
assert(rows[nextFA].label=="Next at the trainer: Healing Potion")
assert(quick[nextFA].detail==rows[nextFA].detail and has(rows[nextFA].detail,"6 skill points away"))
assert(has(rows[nextFA].detail,"110 First Aid") and rows[nextFA].spellID==1244433)
local bill=rows["trainer-recipes-total-129"].detail
-- Only the header shows the full bill. Child prices share the detail line
-- with the classification, including when item data arrives after the row.
local lesson=assert(rows["trainer-recipe-129-1"])
local price=lesson.detail()
assert(not lesson.sourceText and (price=="Free" or price:match("^%d[%dgsc ]*$")))
local metadata=ns.GetProfessionProductMetadata
ns.GetProfessionProductMetadata=function(_,part)
    return part=="classification" and "Hands • Cloth" or "ilvl 25"
end
assert(lesson.detail()=="Hands • Cloth • "..price and lesson.rightText()=="ilvl 25")
ns.GetProfessionProductMetadata=metadata
assert(lesson.detail()==price and has(bill,"Total training cost:"))
print("PASS two-line trainer entries with and without item details")
settings.showUpcomingProfessionTraining=false
rows=run(129,104,150)
assert(rows["trainer-recipes-total-129"].detail==bill and not rows[nextFA])
settings.showUpcomingProfessionTraining=true
settings.showProfessionTrainerRecipes=false
rows=run(129,109,150)
assert(has(rows[nextFA].detail,"1 skill point away") and not rows["trainer-recipes-total-129"])
known[1244433]=true
assert(run(129,109,150)[nextFA].spellID==3278)
known={}
assert(run(129,110,150)[nextFA].spellID==3278)
assert(not run(129,74,75)[nextFA])
assert(not run(129,150,150)[nextFA])
assert(not run(186,139,225)["next-trainer-186"])
print("PASS upcoming lessons, quick preview, settings, costs, known recipes, rank caps and Mining")

-- Same-skill recipes share one disclosure and reuse the built rows.
settings.showProfessionTrainerRecipes=true
rows=run(164,14,75)
local key="next-trainer-164"
local header,child=rows[key],rows[key.."-2662"]
assert(header.disclosure and not child.visible() and rows[key.."-2737"])
header.onClick()
assert(child.visible() and repaints==1)
assert(run(164,14,75,"BAG_UPDATE_DELAYED")[key]==header)
who="B"
assert(not child.visible())
who="A"
header.onClick()
assert(not child.visible() and repaints==2)
db.professionRecipeCache={A={["164"]={skillLineID=164, professionName="Blacksmithing",
    cacheVersion=3, recipes={{recipeID=2662}}}}}
rows=run(164,14,75)
assert(rows[key].spellID==2737 and not rows[key].disclosure)
db.professionTrainerCache={A={["164"]={cacheVersion=2, services={
    {name=ns.RecipeCatalogData.names[2844],requiredSkill=35}
}}}}
assert(has(run(164,14,75)[key].detail,"20 Blacksmithing"))
print("PASS tied lessons, cheap expansion, character cache and adjusted trainer skills")

local expert="rank-ready-129"
rows=run(129,125,150)
assert(has(rows[expert].label,"Buy Expert First Aid"))
assert(has(rows[expert].sourceText,"Heavy Silk Bandage (180)") and has(rows[expert].sourceText,"Mageweave Bandage (210)"))
checkPin(rows[expert],1417,27,58.8)
bank[16113]=1
assert(not has(run(129,125,150)[expert].sourceText,"Mageweave"))
bags[16084]=1
rows=run(129,125,150)
assert(has(rows[expert].label,"Use ") and not rows[expert].onClick)
bags[16084]=nil
bank[16084]=1
assert(has(run(129,125,150)[expert].label,"Retrieve "))
rows=run(129,179,225)
local silk, mage="first-aid-manual-7929","first-aid-manual-10840"
assert(has(rows[silk].detail,"1 skill point away") and has(rows[silk].label,"Heavy Silk Bandage"))
assert(rows[mage].sourceText=="In your bank" and not rows[mage].onClick)
checkPin(rows[silk],1417,27,58.8)
assert(rows[silk].tooltipFunc({}) and tooltipItem==16112)
rows=run(129,145,225)
assert(rows[nextFA].spellID==7928 and rows[silk] and not rows[mage])
faction="Horde"
settings.questPlaceMapPinsDirectly=false
bank={}
rows=run(129,180,225)
assert(has(rows[silk].label,"Buy Manual:") and has(rows[silk].detail,"Balai"))
checkPin(rows[silk],1445,36.4,30.4)
bags[16112]=1
assert(has(run(129,180,225)[silk].label,"Use Manual:"))
known[7929]=true
assert(not run(129,180,225)[silk])
known[10840]=true
assert(not run(129,210,225)[mage])
print("PASS Expert shopping list, First Aid manuals, bags, bank and faction pins")

rows=run(129,225,300)
assert(has(rows["first-aid-doctor-10841"].detail,"240 First Aid"))
checkPin(rows["first-aid-doctor-10841"],1417,73.4,36.8)
faction="Alliance"
rows=run(129,240,300)
assert(has(rows["first-aid-doctor-10841"].label,"Learn Heavy Mageweave"))
checkPin(rows["first-aid-doctor-18629"],1445,67.6,48.8)
known[10841]=true
assert(not run(129,245,300)["first-aid-doctor-10841"])
assert(has(run(129,261,300)["first-aid-doctor-18630"].detail,"290 First Aid"))
known[18629],known[18630]=true,true
assert(not run(129,300,300)["first-aid-doctor-18630"])
checkPin(run(185,110,150)["rank-goal-185"],1440,49.6,67)
level=17
local fish=run(356,125,150)["rank-goal-356"]
assert(has(fish.detail,"Level 20") and has(fish.sourceText,"Old Man Heming"))
checkPin(fish,1434,27.4,77)
local books={16084,16072,16083,16112,16113}
C_Container={
    GetContainerNumSlots=function(bag) return bag==0 and #books or 0 end,
    GetContainerItemID=function(_, slot) return books[slot] end,
}
assert(ns.GetRecipeItemInventorySignature()=="16072;16083;16084;16112;16113")
print("PASS Triage lessons, Cooking and Fishing books and bag change detection")

-- Rank destinations are separate from the recipes a city trainer offers.
names[333]="Enchanting"
local ready,goal="rank-ready-333","rank-goal-333"
level=19
rows=run(333,125,150)
assert(not rows[ready] and has(rows[goal].label,"Reach level 20") and not rows[goal].clickHint)
level=20
rows=run(333,124,150)
assert(not rows[ready] and has(rows[goal].label,"in 1 point") and not rows[goal].clickHint)
settings.questPlaceMapPinsDirectly=true
for _,city in ipairs({1453,1455}) do
    currentMap=city
    rows,quick=run(333,125,150)
    assert(rows[ready].label=="Train Expert Enchanting" and quick[ready].detail==rows[ready].detail)
    assert(has(rows[ready].detail,"Kitta Firewind") and has(rows[ready].detail,"Elwynn Forest"))
    assert(has(rows[ready].tooltip,"top floor") and has(rows[ready].tooltip,"225"))
    checkPin(rows[ready],1429,64.9,70.7)
    assert(has(pin[4],"Tower of Azora"))
end
assert(has(run(333,50,75)[ready].detail,"Gimble Thistlefuzz"))
currentMap=1416
checkPin(run(333,150,150)[ready],1416,16.8,62.3)
currentMap=2548
checkPin(run(333,130,150)[ready],2548,66.2,83.4)
faction="Horde"
settings.questPlaceMapPinsDirectly=false
rows=run(333,150,150)
assert(has(rows[ready].detail,"Hgarth") and has(rows[ready].clickHint,"chat"))
checkPin(rows[ready],1442,49.2,57.2)
level=35
for _,side in ipairs({"Horde","Alliance"}) do
    faction=side
    rows=run(333,200,225)
    assert(has(rows[ready].detail,"Annora") and has(rows[ready].detail,"Uldaman"))
    checkPin(rows[ready],1418,66,43)
    assert(has(pin[4],"rear entrance"))
end
currentMap=1453
print("PASS Enchanting rank gates, faction and local trainers, Uldaman and pin settings")

-- Wool in the bags is enough for another orange craft after 100, but
-- spending it should not delay the trainer's next cloth tier.
names[197]="Tailoring"
settings.showProfessionSynergy=true
level,known,bags,bank=25,{[3848]=true},{[2997]=18,[2321]=24},{}
local routeKey,trainerKey="profession-route-197","next-trainer-197"
rows=run(197,97,150)
assert(has(rows[trainerKey].label(),"Bolt of Silk Cloth") and has(rows[trainerKey].detail,"100 Tailoring"))
local function checkWool(result,crafts)
    local text=result[routeKey].label()
    assert(has(text,crafts.."x Double-Stitched Woolen Shoulders to reach 100"),text)
    assert(has(result["profession-route-material-197-2997"].label,(3*crafts).."x Bolt of Woolen Cloth"))
    assert(has(result["profession-route-material-197-2321"].label,(2*crafts).."x Fine Thread"))
end
checkWool(rows,3)
bags[2997]=90
checkWool(run(197,97,150),3)
-- A bag update can arrive ahead of the skill message for the same craft.
checkWool(run(197,99,150,"BAG_UPDATE_DELAYED"),1)
rows=run(197,100,150,"BAG_UPDATE_DELAYED")
assert(has(rows[routeKey].label(),"Learn Bolt of Silk Cloth first"))
assert(not rows[routeKey].onRightClick and not rows[routeKey].onIconClick)
assert(not has(rows[trainerKey].detail,"100 Tailoring"))
assert(ns.MarkProfessionRecipeCachesDirty(3839))
rows=run(197,100,150,"NEW_RECIPE_LEARNED")
assert(has(rows[routeKey].label(),"10x Bolts of Silk Cloth to reach 110"))
assert(rows["profession-route-material-197-4306"].label=="40x Silk Cloth")
bags[4306]=12
rows=run(197,100,150,"BAG_UPDATE_DELAYED")
assert(has(rows["profession-route-material-197-4306"].detail,"28 more needed"))
assert(has(run(197,109,150)[routeKey].label(),"1x Bolt of Silk Cloth to reach 110"))
assert(run(197,110,150)[routeKey].spellID~=3839)
print("PASS wool stops at the Silk lesson, matching trainer, craft and shopping counts")

for _,tier in ipairs({{55,75,2964},{140,150,3865},{205,225,18401}}) do
    local start,maximum,spell=tier[1],tier[2],tier[3]
    known[spell]=true
    assert(run(197,start,maximum)[routeKey].spellID==spell)
end
print("PASS orange Wool, Mageweave and Runecloth bolts also take priority")

-- The shortcut takes a recipe spell, never the crafted item. The ordinary
-- click remains a local disclosure and opening a recipe never crafts it.
local combat,opened,panel,child,loaded=false,nil,nil,0,false
local active=197
function ns.IsCombatRestricted() return combat end
function ProfessionsFrame_LoadUI() loaded=true ProfessionsFrame={} end
C_TradeSkillUI={
    OpenRecipe=function(id) opened=id end,
    OpenTradeSkill=function(skillID) panel=skillID end,
    GetBaseProfessionInfo=function() return {professionID=active} end,
    GetProfessionChildSkillLineID=function() return child end,
    GetProfessionInfoByRecipeID=function() return {professionID=42,parentProfessionID=197} end,
    SetProfessionChildSkillLineID=function(id) child=id end,
}
local bolt=run(197,100,150)[routeKey]
assert(not bolt.expanded())
bolt.onClick()
assert(bolt.expanded() and not opened and not panel)
bolt.onIconClick()
assert(loaded and opened==3839 and child==42 and not panel and bolt.expanded())
combat,opened=true,nil
bolt.onRightClick()
assert(not opened and not panel)
combat,active,child=false,185,0
bolt.onRightClick()
assert(opened==3839 and child==0 and not panel)
C_TradeSkillUI.OpenRecipe=nil
bolt.onIconClick()
assert(panel==197)
print("PASS learned recipe shortcut, independent disclosure, combat, profession switch and fallback")

ns.ROLE_LABELS={DAMAGER="Damage"}
function ns.GetBestCraftedCombatFood()
    return {recipeID=2546,itemID=2687,role="DAMAGER",name="Dry Pork Ribs",effect="Well Fed",
        reagents={{itemID=2677,quantity=1}}}
end
C_TradeSkillUI.OpenRecipe=function(id) opened=id end
local cooking=run(185,120,150)
cooking["best-cooking-food-2687"].onRightClick()
assert(opened==2546 and not cooking["best-cooking-food-material-2687-2677"].onIconClick)
print("PASS Well Fed opens its Cooking recipe and keeps ingredients independent")
