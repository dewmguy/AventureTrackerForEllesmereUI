-- Run from the addon directory with Lua 5.1+ or Fengari.
local ns = { BudgetedSort=table.sort, YieldForBudget=function() end }
local settings = { showProfessions=true, showProfessionGear=true }
local db, level, class, equipped, build = {}, 17, "MAGE", 4698, nil
local learned = { [3843]=true, [3845]=true, [3850]=true }
local products = { [3843]=4310, [3845]=4312, [3848]=4314, [3849]=4315, [3850]=4316 }
-- Slot, quality, item level, required level. Forever changed 4314 to uncommon.
local gear = {
    [4698]={"INVTYPE_SHOULDER",1,21,16},
    [4314]={"INVTYPE_SHOULDER",2,22,17},
    [4315]={"INVTYPE_SHOULDER",2,24,19},
    [4310]={"INVTYPE_HAND",2,17,12},
    [4312]={"INVTYPE_FEET",2,16,11},
    [4316]={"INVTYPE_LEGS",2,22,17},
}
function CreateFrame() return { RegisterEvent=function() end, SetScript=function() end } end
function wipe(t) for k in pairs(t) do t[k]=nil end return t end
function IsSpellKnown(id) return learned[id] == true end
function GetProfessions() return 1 end
function GetProfessionInfo() return "Tailoring",1,100,150,nil,nil,197 end
function UnitLevel() return level end
function UnitClass() return class,class end
function UnitFactionGroup() return "Alliance" end
local otherSlots={}
function GetInventoryItemID(_,slot)
    if slot==3 then return equipped end
    return otherSlots[slot]
end
function GetInventoryItemLink(unit,slot)
    local id=GetInventoryItemID(unit,slot)
    if id then return "item:"..id end
end
function ns.CharacterKey() return "Tailor" end
function ns.Get(k) return settings[k] end
function ns.Set(k,v) settings[k]=v end
function ns.DB() return db end
function ns.GetZoneName() return "Stormwind City",1453 end
function ns.IsCombatRestricted() return false end
function ns.RegisterProvider(id,_,fn) if id=="professions" then build=fn end end

local function itemID(value) return tonumber(value) or tonumber(value:match("item:(%d+)")) end
C_Item = {
    GetItemInfoInstant=function(value)
        local id=itemID(value)
        if gear[id] then return id,"Armor","Cloth",gear[id][1],1,4,1 end
    end,
    GetItemInfo=function(value)
        local id=itemID(value)
        local item=gear[id]
        if not item then return end
        local name=item[5] or (id==4698 and "Seer's Mantle" or ns.RecipeCatalogData.names[id])
        return name,"item:"..id,item[2],item[3],item[4],"Armor","Cloth",1,item[1],1,0,4,1
    end,
    GetItemCount=function() return 0 end,
}
C_TradeSkillUI = {
    GetBaseProfessionInfo=function() return { professionName="Tailoring", professionID=197 } end,
    GetAllRecipeIDs=function() return {3843,3845,3848,3849,3850} end,
    GetRecipeInfo=function(id) return { learned=learned[id]==true, name=ns.RecipeCatalogData.names[products[id]] } end,
    GetRecipeSchematic=function() return { reagentSlotSchematics={} } end,
    GetRecipeItemLink=function(id) return "item:"..products[id] end,
}
for _,file in ipairs({"Data/RecipeCatalog","Data/ProfessionTraining","RecipeCatalog","ProfessionRoutes","Professions"}) do
    assert(loadfile(file..".lua"))("Test",ns)
end

local function upgrades(reason)
    local rows,count={},0
    for _,section in ipairs(build(reason or "UNIT_INVENTORY_CHANGED")) do
        for _,row in ipairs(section.rows) do
            local id=tonumber(row.key:match("^crafted%-gear%-upgrade%-%d+%-(%d+)$"))
            if id then
                assert(not rows[id],"duplicate upgrade "..id)
                rows[id]=row
                count=count+1
            end
            rows[row.key]=row
        end
    end
    ns.OnProfessionProviderCommitted()
    return rows,count
end

-- Skill and the catalog alone do not establish which recipes were learned.
assert(ns.ScanProfessionRecipes(true))
level=25
local rows,count=upgrades()
assert(count==3 and rows[4310] and rows[4312] and rows[4316])
assert(not rows[4314] and not rows[4315])
print("PASS all three learned upgrades shown, unknown recipes excluded")

-- A complete profession scan supplies the crafted item ID directly.
learned[3848]=true
ns.MarkProfessionRecipeCachesDirty(3848)
assert(ns.ScanProfessionRecipes(false))
level=17
rows,count=upgrades()
assert(count==4 and rows[4314],"uncommon 4314 should replace common 4698")
level=16
assert(not upgrades()[4314],"must be level 17 to wear 4314")
level=25
assert(not upgrades()[4315],"unlearned shoulders cannot be an upgrade")
equipped=4314
assert(not upgrades()[4314],"already equipped")
equipped,class=4698,"PALADIN"
assert(not upgrades()[4314],"cloth armor for a mail wearer")
class="MAGE"
print("PASS shoulder comparison, level, equipped item and preferred armor")

-- Learn 3848 at the trainer with the crafting panel closed. The spell is
-- known, but only the bundled catalog can supply the result and materials.
db={}
learned[3848]=nil
assert(ns.ScanProfessionRecipes(true))
assert(not upgrades()[4314])
local live = C_TradeSkillUI
C_TradeSkillUI={ GetTradeSkillLineForRecipe=function() return 0,"",0 end }
learned[3848]=true
assert(ns.MarkProfessionRecipeCachesDirty(3848))
rows,count=upgrades("LEARNED_SPELL_IN_TAB")
assert(count==4 and rows[4314],"learning 3848 should surface 4314 before reopening Tailoring")
assert(not rows[4315])
local group=rows["crafted-gear-upgrades-197"]
assert(group and not rows[4314].visible())
group.onClick()
assert(rows[4314].visible())
rows[4314].onClick()
for id,quantity in pairs({[2997]=3,[2321]=2}) do
    local row=rows["crafted-gear-upgrade-material-197-4314-"..id]
    assert(row and row.visible() and row.label:match("^"..quantity.."x "))
end
print("PASS newly learned recipe restored from catalog with the right materials")
local opened
C_TradeSkillUI.OpenRecipe=function(id) opened=id end
rows[4314].onRightClick()
assert(opened==3848 and rows[4314].expanded(),"open the learned recipe and keep its materials expanded")

-- A previous session saved a missing recipe, a partial recipe, and a
-- complete live recipe whose materials differ from the catalogue.
C_TradeSkillUI=nil
local saved={cacheVersion=3, professionName="Tailoring", skillLineID=197, learnedCount=2, recipes={
    ["3843"]={recipeID=3843},
    ["3845"]={recipeID=3845,resultItemID=4312,reagents={{itemID=2997,quantity=12}}},
}}
db={professionRecipeCache={Tailor={["197"]=saved}}}
local probes=0
function IsSpellKnown(id) probes=probes+1 return learned[id]==true end
rows,count=upgrades("PLAYER_LOGIN")
assert(count==4 and rows[4314] and not rows[4315])
assert(saved.recipes["3848"].resultItemID==4314 and saved.recipes["3843"].resultItemID==4310)
assert(saved.recipes["3845"].reagents[1].quantity==12 and saved.learnedCount==4)
assert(not ns.MarkProfessionRecipeCachesDirty(3491),"smithing spell must not enter Tailoring")
local initialProbes=probes
equipped=4314
assert(not upgrades("PLAYER_EQUIPMENT_CHANGED")[4314])
equipped=4698
assert(upgrades("PLAYER_EQUIPMENT_CHANGED")[4314])
assert(upgrades("BAG_UPDATE_DELAYED")[4314])
assert(initialProbes>0 and probes==initialProbes,"unexpected repeat spellbook scan")
print("PASS stale and incomplete snapshots repaired once, live materials kept, equipment refreshed")

-- Changes to a linked profession or a panel closing mid-scan must not
-- overwrite the player's working snapshot. A new lesson also wins a race
-- with a scan that already read the old list.
C_TradeSkillUI=live
live.IsTradeSkillLinked=function() return true end
assert(not ns.ScanProfessionRecipes(true))
live.IsTradeSkillLinked=nil
local ready=true
live.IsTradeSkillReady=function() return ready end
live.GetRecipeSchematic=function() ready=false end
assert(not ns.ScanProfessionRecipes(true))
assert(ns.GetProfessionRecipeCache(197)==saved)
ready=true
live.GetRecipeSchematic=function(id)
    if id==3850 then
        learned[3849]=true
        assert(ns.MarkProfessionRecipeCachesDirty(3849))
    end
end
assert(not ns.ScanProfessionRecipes(true))
assert(ns.GetProfessionRecipeCache(197)==saved and saved.recipes["3849"].resultItemID==4315)
live.GetRecipeItemLink=function() end
live.GetRecipeSchematic=function() end
assert(ns.ScanProfessionRecipes(true))
local repaired=ns.GetProfessionRecipeCache(197).recipes["3848"]
assert(repaired.resultItemID==4314 and #repaired.reagents==2)
rows,count=upgrades()
assert(count==4 and rows[4315] and not rows[4314],"one upgrade per slot across five learned crafts")
print("PASS interrupted scans, simultaneous lessons, missing schematics and item links")

-- Some recipe info arrives after the window opens. Simulate learning
-- without a spellbook API or a learn event and let the list update repair it.
local getInfo=live.GetRecipeInfo
db={}
IsSpellKnown=nil
live.GetRecipeInfo=function(id) if id~=3848 then return getInfo(id) end end
assert(ns.ScanProfessionRecipes(true))
assert(not ns.GetProfessionRecipeCache(197).recipes["3848"])
live.GetRecipeInfo=getInfo
assert(ns.ScanProfessionRecipes(false))
assert(ns.GetProfessionRecipeCache(197).recipes["3848"].resultItemID==4314)
assert(not ns.ScanProfessionRecipes(false))
print("PASS late recipe info recovered on the next update without polling")

-- Only the two shoulder recipes are learned. The weaker one is still the
-- right choice until the player can wear Reinforced Woolen Shoulders.
db,learned={}, { [3848]=true, [3849]=true }
settings.professionRecipeCatalogExpandedByCharacter={}
assert(ns.ScanProfessionRecipes(true))
local function onlyUpgrade(id)
    local result,n=upgrades()
    assert(n==1 and result[id],"expected only upgrade "..id)
    return result
end
level=17
onlyUpgrade(4314)
level=19
rows=onlyUpgrade(4315)
group=rows["crafted-gear-upgrades-197"]
assert(group.detail:match("^1 item ") and not group.expanded())
local tip=group.tooltip()
assert(tip:find(ns.RecipeCatalogData.names[4315],1,true) and not tip:find(ns.RecipeCatalogData.names[4314],1,true))
assert(not tip:find("+1 more",1,true) and not rows[4315].visible())
for key in pairs(rows) do
    assert(not tostring(key):find("crafted-gear-upgrade-material-197-4314-",1,true))
end
group.onClick()
rows[4315].onClick()
for id,quantity in pairs({[2997]=6,[2319]=2,[2321]=2}) do
    local row=rows["crafted-gear-upgrade-material-197-4315-"..id]
    assert(row and row.visible() and row.label:match("^"..quantity.."x "))
end
live.OpenRecipe=function(id) opened=id end
rows[4315].onIconClick()
assert(opened==3849)
opened=nil
rows[4315].onRightClick()
assert(opened==3849 and rows[4315].expanded())
print("PASS strongest wearable shoulders, collapsed preview, materials and recipe shortcuts")

-- Empty slots still need a real comparison between competing crafts.
equipped=nil
onlyUpgrade(4315)
gear[4314][2]=3 -- rare 22 outranks uncommon 24
onlyUpgrade(4314)
equipped=4698
onlyUpgrade(4314)
-- Equal adjusted level. Give the higher ID a worse name so only rarity
-- can win, then make the names and IDs disagree to test the next tie.
gear[4314]={"INVTYPE_SHOULDER",2,27,17,"Amber"}
gear[4315]={"INVTYPE_SHOULDER",3,22,19,"Zinc"}
onlyUpgrade(4315)
gear[4315]={"INVTYPE_SHOULDER",2,27,19,"Agate"}
onlyUpgrade(4315)
gear[4315][5]="Amber"
onlyUpgrade(4314)
print("PASS empty slot, quality-adjusted ranking, rarity, name and item ID ties")

-- Synthetic locations isolate the evaluator from the crafting source.
-- A shirt never fills an upgrade slot, even when no shirt is equipped.
gear[4314][1],gear[4315][1]="INVTYPE_BODY","INVTYPE_CHEST"
rows=onlyUpgrade(4315)
assert(rows["crafted-gear-upgrades-197"].detail:match("^1 item "))
gear[4315][1]="INVTYPE_BODY"
rows,count=upgrades()
assert(count==0 and not rows["crafted-gear-upgrades-197"])
assert(ns.GetProfessionRecipeCache(197).recipes["3848"].resultItemID==4314)
print("PASS shirts stay learned but never create an upgrade row or inflate the count")

-- Robes share the chest slot. Paired slots compare to the weaker piece,
-- which is the second ring and the first trinket here.
gear[4314][1],gear[4315][1],gear[4315][3]="INVTYPE_CHEST","INVTYPE_ROBE",28
onlyUpgrade(4315)
for _,pair in ipairs({{"INVTYPE_FINGER",11,12},{"INVTYPE_TRINKET",14,13}}) do
    local loc,strong,weak=pair[1],pair[2],pair[3]
    gear[4314][1],gear[4315][1]=loc,loc
    gear[90001],gear[90002]={loc,2,32,1,"Strong"},{loc,2,20,1,"Weak"}
    otherSlots={[strong]=90001,[weak]=90002}
    onlyUpgrade(4315)
    otherSlots[weak]=90001
    assert(not upgrades()["crafted-gear-upgrades-197"])
end
print("PASS shared chest slot and one recommendation for the weaker ring or trinket")

-- Both active professions compete for the same slot. Blacksmithing sorts
-- first, so make its synthetic trinket both win and lose against Tailoring.
local getProfessions,getProfessionInfo=GetProfessions,GetProfessionInfo
function GetProfessions() return 1,2 end
function GetProfessionInfo(index)
    if index==2 then return "Blacksmithing",1,100,150,nil,nil,164 end
    return getProfessionInfo(index)
end
otherSlots={}
gear[90003]={"INVTYPE_TRINKET",2,29,1,"Forged Trinket"}
db.professionRecipeCache.Tailor["164"]={
    cacheVersion=3,professionName="Blacksmithing",skillLineID=164,learnedCount=1,
    recipes={["90004"]={recipeID=90004,resultItemID=90003,reagents={}}},
}
rows=onlyUpgrade(90003)
assert(rows["crafted-gear-upgrades-164"] and not rows["crafted-gear-upgrades-197"])
gear[90003][3]=26
rows=onlyUpgrade(4315)
assert(rows["crafted-gear-upgrades-197"] and not rows["crafted-gear-upgrades-164"])
GetProfessions,GetProfessionInfo=getProfessions,getProfessionInfo
print("PASS one winner across professions, shown under the winning profession only")

-- Fire the tracker's real events against a work queue that keeps just the
-- latest callback for a given key, as the addon's budgeted worker does.
local events,queue,refreshed,seen=nil,{},nil,{}
local frameMethods={
    GetFrameLevel=function() return 1 end,
    CreateFontString=function() return CreateFrame() end,
    CreateTexture=function() return CreateFrame() end,
    RegisterEvent=function(self,event) if event=="NEW_RECIPE_LEARNED" then events=self end end,
    SetScript=function(self,key,fn) self[key]=fn end,
}
function CreateFrame()
    return setmetatable({},{__index=function(_,k) return frameMethods[k] or function() end end})
end
ns.EUI={}
function ns.QueueBudgetedWork(key,work,done) queue[key]=function() done(work()) end end
function ns.InvalidateProviders(providers) refreshed=providers end
assert(loadfile("Tracker.lua"))("Test",ns)
db={}
C_TradeSkillUI=nil
local record=ns.MarkProfessionRecipeCachesDirty
function ns.MarkProfessionRecipeCachesDirty(id)
    seen[id]=(seen[id] or 0)+1
    return record(id)
end
events:OnEvent("LEARNED_SPELL_IN_TAB",3848)
events:OnEvent("NEW_RECIPE_LEARNED",3848)
events:OnEvent("NEW_RECIPE_LEARNED",3849)
queue["profession-cache-dirty"]()
assert(seen[3848]==1 and seen[3849]==1)
assert(ns.GetProfessionRecipeCache(197).learnedCount==2)
assert(refreshed[1]=="professions")
events:OnEvent("PLAYER_EQUIPMENT_CHANGED",3,true)
assert(#refreshed==1 and refreshed[1]=="professions")
print("PASS trainer batch, duplicate notifications, first cache and equipment event")
