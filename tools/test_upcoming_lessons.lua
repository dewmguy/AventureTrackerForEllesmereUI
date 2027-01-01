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
function ns.CharacterKey() return who end
function ns.GetZoneName() return "Stormwind City",1453 end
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
