-- Run from the addon directory with Lua 5.1+ or Fengari. Not loaded in WoW.
local ns = { BudgetedSort=table.sort, YieldForBudget=function() end }
local settings = { professionRecipeCatalogExpandedByCharacter={}, smithingQuestChoices={} }
local who, side, bag, bank, equipped, spells = "Smith", "Alliance", {}, {}, {}, {}
local active, done, hidden, objectives, cache = {}, {}, {}, {}, {}
local reads, requests, paints = 0, 0, 0
local event
function CreateFrame()
    return {RegisterEvent=function() end, SetScript=function(_, _, f) event=f end}
end
function UnitFactionGroup() return side end
function GetInventoryItemID(_, slot) return equipped[slot] end
function IsSpellKnown(id) return spells[id] end
function GetItemCount(id, includeBank)
    reads = reads + 1
    return (bag[id] or 0) + (includeBank and bank[id] or 0)
end
C_QuestLog = {GetQuestObjectives=function(id) return objectives[id] end}
function ns.CharacterKey() return who end
function ns.Get(key) return settings[key] end
function ns.Set(key, value) settings[key] = value end
function ns.RequestPresentationRefresh() paints=paints+1 end
function ns.RequestRefresh(k) assert(k=="professions"); requests=requests+1 end
function ns.GetProfessionRecipeCache() return {recipes=cache} end
function ns.IsQuestHidden(id) return hidden[id] end
ns.QuestData = {
    IsComplete=function(id) return done[id] end,
    IsInLog=function(id) return active[id] end,
}

for _, file in ipairs({"Data/RecipeCatalog", "Data/ProfessionTraining", "Data/SmithingQuests",
    "RecipeCatalog", "ProfessionRoutes", "SmithingQuests"}) do
    assert(loadfile(file .. ".lua"))("Test", ns)
end
local function build()
    local rows, byKey = {}, {}
    ns.BeginSmithingQuestBuild()
    ns.AddSmithingQuestRows(rows, {skillLineID=164, rank=210, name="Blacksmithing"}, 84)
    ns.CommitSmithingQuestBuild()
    for _, row in ipairs(rows) do
        assert(not byKey[row.key], "duplicate " .. row.key)
        assert((row.indentLevel or 0) <= 4)
        byKey[row.key] = row
    end
    return setmetatable({}, {__index=function(_, k) return byKey["smithing-" .. k] end})
end
local function label(row)
    return type(row.label) == "function" and row.label() or row.label
end
local function has(text, part) assert(text:find(part,1,true), text .. " missing: " .. part) end

-- The whole catalogue, including both factions, must resolve without a database connection.
local valid = {}
for _, entry in ipairs(ns.GetRecipeCatalogForProfession(164)) do valid[entry.productID] = entry end
for _, q in ipairs(ns.SmithingQuests) do
    for i=1,#q[4],2 do
        local id=q[4][i]
        assert(ns.RecipeCatalogData.names[id] or ns.SmithingQuestItems[id], id)
    end
    if q.teaches then assert(valid[q.teaches]) end
end
active[2758]=true
bag[6040], bag[3486], bank[3859] = 2, 3, 5
cache["7223"]={recipeID=7223}
local r=build()
assert(not r["quest-2756"] and r["quest-2758"])
has(r["quest-2758"].detail,"2/6 packed")
assert(r["quest-2758-6040"].rightText=="Craft 4")
has(label(r["quest-2758-6040-3859"]),"20x Steel Bar")
has(label(r["quest-2758-6040-3486"]),"8x Heavy Grinding Stone")
has(label(r["quest-2758-6040-3486-2838"]),"15x Heavy Stone")
assert(not r["plan-6040"] and r["plan-3486"])
assert(r["stock-3859"].rightText=="15 short")
local before=reads
assert(not r["quest-2758"].visible())
r.supplies.onClick()
assert(r["quest-2758"].visible() and not r["quest-2758-6040"].visible())
r["quest-2758"].onClick()
assert(r["quest-2758-6040"].visible())
r.supplies.onClick()
assert(not r["quest-2758-6040"].visible() and paints==3 and reads==before and requests==0)
local ids={6040,1}
C_Container={GetContainerNumSlots=function(b) return b==0 and #ids or 0 end,
    GetContainerItemID=function(_,slot) return ids[slot] end}
local _, touched=ns.GetRecipeItemInventorySignature()
assert(touched[6040])
ids={1}
ns.MarkRecipeInventoryBagDirty(0)
_,touched=ns.GetRecipeItemInventorySignature()
assert(touched[6040], "dropped item should still be checked")
ns.MarkRecipeInventoryBagDirty(0)
_,touched=ns.GetRecipeItemInventorySignature()
assert(not touched[6040])
before=reads
assert(not ns.SmithingQuestInventoryChanged(touched) and reads==before)
local reused={}
ns.BeginSmithingQuestBuild(true)
ns.AddSmithingQuestRows(reused, {skillLineID=164,rank=210,name="Blacksmithing"},84)
ns.CommitSmithingQuestBuild()
assert(reused[1]==r.supplies and reads==before)
bag[1]=90
assert(not ns.SmithingQuestInventoryChanged())
bank[6040]=4
BankFrame={IsShown=function() return true end}
assert(ns.SmithingQuestInventoryChanged())
r=build()
assert(r["quest-2758-6040"].rightText=="Withdraw 4")
assert(not r["quest-2758-6040-3859"] and not r["stock-3859"])
bank[6040], bag[6040], equipped[9] = nil, 6, 6040
assert(build()["quest-2758-6040"].rightText=="Craft 1")
equipped[9]=nil
assert(build()["quest-2758"].rightText=="Ready to turn in")
event(nil,"QUEST_ACCEPTED",1,100000)
assert(requests==0)
event(nil,"QUEST_TURNED_IN",2758)
assert(requests==1)
active[2758],active[80241],bag[6040]=nil,true,0
objectives[80241]={{type="item",numRequired=3}}
cache["7223"]={recipeID=7223,resultItemID=6040,reagents={{itemID=3859,quantity=6}}}
r=build()
has(label(r["quest-2758-6040-3859"]),"18x Steel Bar")
done[80241],active[80241]=true,nil
assert(not build()["quest-2758"])
print("PASS finished goods, bank, equipment, nested reagents, cheap expansion and refresh")

-- Share one stock balance. A later quest cannot spend a bar already allocated.
active[2762],bag[3860]=true,50
objectives[2762]={{type="item",itemID=6037,numRequired=6},{type="item",itemID=3860,numRequired=40}}
r=build()
has(label(r["quest-2762-6037"]),"6x Truesilver Bar")
assert(r["quest-2762-3860"].rightText=="Ready")
assert(r["quest-2761-3860"].rightText=="30 short")
assert(r["quest-2763-3860"].rightText=="40 short")
has(r["stock-3860"].detail,"40 now")
has(label(r["stock-3860"]),"234x Mithril Bar")
has(label(r["stock-12359"]),"270x Thorium Bar")
assert(r["quest-5283"].rightText=="Not planned" and r["quest-5284"].rightText=="Not planned")
r["quest-5283"].onRightClick()
r=build()
has(label(r["stock-3860"]),"342x Mithril Bar")
has(r["plan-7937"].detail,"A Good Head On Your Shoulders")
r["quest-5284"].onRightClick()
r=build()
has(label(r["stock-3860"]),"290x Mithril Bar")
assert(not r["plan-7937"] and r["plan-3853"])
bank[12163]=1
has(build()["plan-3853"].detail,"Plan in bank")
bank[12163]=nil
assert(r["quest-5305"] and r["quest-5307"])
r["quest-2761"].onRightClick()
r=build()
has(label(r["stock-3860"]),"250x Mithril Bar")
assert(r["quest-2763-3860"].rightText=="30 short")
who="Other"
r=build()
has(label(r["stock-3860"]),"234x Mithril Bar")
assert(not r["quest-5305"])
active[5283]=true
r=build()
assert(not r["quest-5284"] and r["quest-5283"].rightText=="In quest log")
active[5283],active[2762]=nil,nil
print("PASS shared stock, live requirements, exclusive paths, reward plans and character settings")

side="Horde"
hidden[2751]=true
r=build()
assert(not r["quest-2751"] and not r["quest-2758"] and r["quest-2756"])
assert(r["quest-5301"] and not r["quest-5283"])
has(label(r["quest-2756-7963-3859"]),"64x Steel Bar")
assert(r["stock-18779"] and r["stock-18780"])
bag[18769]=1
assert(not build()["stock-18779"])
spells[9787]=true
r=build()
assert(not r["quest-5301"] and not r["quest-5302"] and r["quest-5306"])
active[8869]=true
r=build()
assert(r["quest-5305"] and not r["quest-5306"])
ns.BeginSmithingQuestBuild()
ns.CommitSmithingQuestBuild()
before=reads
assert(not ns.SmithingQuestInventoryChanged() and reads==before)
print("PASS faction gates, hidden quests, manuals, specialization and inactive watch")

local provider
function wipe(t) for k in pairs(t) do t[k]=nil end return t end
function ns.RegisterProvider(id,order,f)if id=="professions" then provider=f end end
function GetProfessions()return 1 end
function GetProfessionInfo()return "Blacksmithing",1,210,225,nil,nil,164 end
function UnitLevel()return 41 end
function ns.GetZoneName()return "Stormwind City",84 end
function ns.DB()return settings end
assert(loadfile("Professions.lua"))("Test",ns)
settings.showProfessions=true
settings.showSmithingQuestSupplies=true
local function run(reason)
 local sections=provider(reason,nil,true)
 ns.OnProfessionProviderCommitted()
 return sections[1] and sections[1].rows or {}
end
local first=run('PLAYER_LOGIN')
assert(first[1].key=="smithing-supplies")
local nextRows=run("BAG_UPDATE_DELAYED")
assert(first[1]==nextRows[1])
settings.showSmithingQuestSupplies=false
local empty=run("setting: showSmithingQuestSupplies")
assert(#empty==0)
assert(not ns.SmithingQuestInventoryChanged())
print("PASS profession provider wiring, reuse and disabling")

-- Use the real provider, trainer catalogue and profession route selection.
local skill, cap = 200, 225
function GetProfessionInfo()return "Blacksmithing",1,skill,cap,nil,nil,164 end
settings.showSmithingQuestSupplies, settings.showProfessionSynergy = true, true
settings.showProfessionTrainerRecipes = true
side, who, bag, bank, equipped, spells = "Alliance", "SmithGoals", {}, {}, {}, {}
active, done, hidden, objectives = {[5284]=true}, {}, {}, {}
local function selection(reason)
    local rows = {}
    for _, row in ipairs(run(reason or "SKILL_LINES_CHANGED")) do
        rows[row.key] = row
        if row.key:find("^trainer%-recipe%-") then rows[row.spellID] = row end
    end
    return rows, ns.GetSelectedProfessionRouteCandidate(164)
end

local rows, route = selection()
local mace = rows["smithing-plan-7945"]
assert(mace.rightText=="Active quest" and not rows[10001])
has(mace.detail,"Requires 205 Blacksmithing")
has(rows["smithing-quest-5284-7945"].detail,"Requires 205 Blacksmithing")
assert(route.entry.productID==7941 and not route.learned)
has(rows["profession-route-164"].sourceText,"Craft 2 for The Way of the Weaponsmith")
bag[7941]=2
skill=204
rows, route=selection()
assert(not rows[10001] and route.entry.productID~=7945)
skill=205
rows, route=selection()
assert(rows[10001] and route.entry.productID==7945 and not route.learned)
assert(route.expectedCrafts==2 and route.target==207 and route.quest.active)
has(rows["profession-route-material-164-3860"].label,"32x Mithril Bar")

-- An explicit trainer requirement wins, including when a realm differs
-- from the permanent catalogue. Never inherit it on another character.
settings.professionTrainerCache = {[who]={["164"]={cacheVersion=2,
    services={{name="Big Black Mace",requiredSkill=200,cost=15000}}}}}
skill=199
rows,route=selection()
assert(not rows[10001] and route.entry.productID~=7945)
has(rows["smithing-plan-7945"].detail,"Requires 200 Blacksmithing")
skill=200
rows,route=selection()
assert(rows[10001] and route.entry.productID==7945)
who="SecondSmith"
rows,route=selection()
assert(not rows[10001] and route.entry.productID~=7945)
print("PASS separate quest and trainer requirements, live override and character isolation")

skill=205
spells[10001],spells[10097]=true,true
rows,route=selection()
assert(not rows[10001] and not rows["smithing-plan-7945"])
has(label(rows["profession-route-164"]),"Craft 2x Big Black Maces to reach 207")
has(rows["profession-route-164"].detail,"The Way of the Weaponsmith")
local ranked = route.smithingOptions
bank[7945]=1
rows,route=selection("smithing quest progress")
assert(route.smithingOptions==ranked and route.expectedCrafts==1 and route.target==206)
has(rows["profession-route-material-164-3860"].label,"16x Mithril Bar")
local mining={skillLineID=186,name="Mining",rank=212,maxRank=225}
local gathering={}
ns.AddProfessionGatheringRouteRows(gathering,mining,{{skillLineID=164,name="Blacksmithing",rank=skill}},84)
has(gathering[1].tooltip,"The Way of the Weaponsmith")
has(gathering[2].label,"16x Mithril Ore")
bag[7945]=1
rows,route=selection("smithing quest progress")
assert(route.smithingOptions==ranked and route.quest and not route.quest.active)
assert(route.entry.productID~=7945)
print("PASS active turn-ins, learned recipes, remaining copies, cached route and matching Mining goals")

-- A right-click can remove or restore a goal without rescanning recipes.
skill,bag,bank,spells,active=160,{[6040]=2},{[6040]=1},{[7223]=true},{}
rows,route=selection()
assert(route.quest and not route.quest.active and route.entry.productID==6040)
assert(route.expectedCrafts==3 and route.target==163)
has(rows["profession-route-material-164-3859"].label,"15x Steel Bar")
rows["smithing-quest-2758"].onRightClick()
rows,route=selection("smithing quest progress")
assert(not route.quest)
rows["smithing-quest-2758"].onRightClick()
rows,route=selection("smithing quest progress")
assert(route.expectedCrafts==3 and route.quest)
done[2758]=true
rows,route=selection("smithing quest progress")
assert(not route.quest)
skill=225
rows,route=selection()
assert(not route and not rows["profession-route-164"])
print("PASS planned goals, opt-out, completion, skill cap and normal route fallback")

-- The next trainer lesson can be beyond the current craft's gray threshold.
skill,cap=260,300
rows,route=selection()
assert(route.target<=route.entry.greyAt and route.expectedCrafts<math.huge)
print("PASS attainable skill target between trainer lessons")

-- The Mining checklist uses the full quest plan, even with leveling hidden.
local miningOnly=false
function GetProfessions() return 1, not miningOnly and 2 or nil end
function GetProfessionInfo(index)
    if index==1 then return "Mining",1,150,225,nil,nil,186 end
    return "Blacksmithing",1,200,225,nil,nil,164
end
settings.showProfessionTrainerRecipes, settings.showProfessionSynergy=false,false
side,who,bag,bank,equipped,spells="Alliance","QuestMiner",{},{},{},{}
active,done,hidden,objectives={},{},{},{}
for _,q in ipairs(ns.SmithingQuests) do done[q[1]]=true end
local function oreRows(reason)
    local sections=provider(reason or "PLAYER_LOGIN",nil,true)
    ns.OnProfessionProviderCommitted()
    local result={}
    for _,section in ipairs(sections) do
        for _,row in ipairs(section.rows) do
            if row.key:find("^smithing%-ore") then
                assert(section.id=="profession-186" and not result[row.key])
                result[row.key]=row
            end
        end
    end
    return result
end

active[5284]=true
done[2761],done[2762],done[5124]=nil,nil,nil
bag[3859],bank[3575],bag[2772]=2,4,3
local ores=oreRows()
local iron=ores["smithing-ore-2772"]
-- Weaponsmith needs 32 Steel and 56 Iron. The future turn-in needs 40 Iron.
assert(iron.label=="119x Iron Ore")
has(iron.detail,"79 for active quests")
has(iron.detail,"40 for planned quests")
assert(ores["smithing-ore-10620"].label=="6x Thorium Ore") -- Enchanted Thorium
assert(ores["smithing-ore-3858"].label=="136x Mithril Ore")
assert(ores["smithing-ore-2776"].label=="16x Gold Ore")
assert(not ores["smithing-ore-2838"] and not ores["smithing-ore-3857"])
before=reads
assert(not iron.visible())
ores["smithing-ore"].onClick()
assert(iron.visible() and reads==before)
assert(oreRows("BAG_UPDATE_DELAYED")["smithing-ore-2772"]==iron)
bank[7945],bag[3860],bank[3858]=1,10,33
assert(ns.SmithingQuestInventoryChanged({[3858]=true}))
ores=oreRows("smithing quest progress")
local mithril=ores["smithing-ore-3858"]
assert(mithril.label=="77x Mithril Ore")
has(mithril.detail,"0 for active quests")
has(mithril.detail,"77 for planned quests")
bag[3858]=77
assert(not oreRows("smithing quest progress")["smithing-ore-3858"])

-- The last Bronze smelt for the active quest also covers one planned bar.
side,bag,bank,active,objectives="Horde",{[2841]=33},{[2840]=1},{[2751]=true},{}
done[2761],done[2762],done[5124]=true,true,true
done[2752]=nil
-- 34 Bronze for 2751 and 88 for 2752. 89 missing bars need 45 smelts.
ores=oreRows()
assert(ores["smithing-ore-2770"].label=="44x Copper Ore")
assert(ores["smithing-ore-2771"].label=="45x Tin Ore")
has(ores["smithing-ore-2771"].detail,"1 for active quests")
has(ores["smithing-ore-2771"].detail,"44 for planned quests")
bank[2841]=89
assert(not next(oreRows("smithing quest progress")))
bank[2841]=nil
settings.showSmithingQuestSupplies=false
assert(not next(oreRows()))
settings.showSmithingQuestSupplies=true
miningOnly=true
assert(not next(oreRows()))
print("PASS ore by quest priority, bank, Steel, Bronze, Enchanted Thorium, reuse and profession gates")
