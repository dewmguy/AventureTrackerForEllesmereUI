-- Run from the addon directory with Lua 5.1+ or Fengari.
local ns = { BudgetedSort=table.sort, YieldForBudget=function() end }
local settings = {showZoneQuests=true, questShowNPCStarters=true, questShowItemStarters=true,
    questShowObjectStarters=true, questPlaceMapPinsDirectly=true}
local callbacks, provider = {}, nil
local q,n,i,o,bag = {},{},{},{},{}
local tip,shift,inside,active,reads = {},false,true,nil,0
local function plain(s) return (s:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")) end
function CreateFrame()
    local frame={}
    function frame:RegisterEvent(event) callbacks[event]=self end
    function frame:SetScript(_,fn) self.handler=fn end
    return frame
end
function UnitLevel() return 55 end
function UnitFactionGroup() return "Alliance" end
function IsShiftKeyDown() return shift end
function GetItemCount(id) return bag[id] or 0 end
function IsEquippedItem(id) return id==6040 end
function GetInventoryItemID(_,slot) if slot==9 then return 6040 end end
function GetFactionInfoByID(id) return "Faction "..id end
function ns.Get(key) return settings[key] end
function ns.Set(key,v) settings[key]=v end
function ns.CharacterKey() return "Tester" end
function ns.RegisterProvider(k,_,f) if k=="zone-quests" then provider=f end end
function ns.GetZoneName() return "Ironforge",1455 end
local zones = {uiMapIdToAreaId={[1455]=1537}, areaIdToUiMapId={[1537]=1455,[40]=1436},
    dungeons={[719]={"Blackfathom Deeps",{},{},{{40,21,76}}}}}
LibQuestieDB={Support={Get=function(key) if key=="ZoneDB" then return zones end end}}
C_Map={
    GetMapInfo=function(map) return {name=map==1455 and "Ironforge" or "Westfall"} end,
    GetBestMapForUnit=function() return 1455 end,
    GetMapWorldSize=function() return 1000,1000 end,
    GetPlayerMapPosition=function() return {x=.46,y=.47} end,
}
ns.QuestData={
    GetEntities=function() return q,n,i,o end,
    Value=function(db,k,id)
        if k=="objectivesText" then reads=reads+1 end
        return db and db[id] and db[id][k]
    end,
    IsComplete=function() return false end, IsInLog=function() return false end,
    ProfessionSkills=function() return {} end, RequirementsMet=function() return true end,
    Starter=function() return "Quest giver",1,"npc" end,
}
GameTooltip={
    SetOwner=function(_,owner) active=owner;tip={} end,
    IsOwned=function(_,owner) return active==owner end,
    IsShown=function() return active~=nil end,
    SetText=function(_,text) tip[1]=plain(text) end,
    AddLine=function(_,line) tip[#tip+1]=plain(line) end, Show=function() end,
}
local owner={IsVisible=function()return true end, IsMouseOver=function()return inside end}
local function has(s) return table.concat(tip,"\n"):find(s,1,true) end
local function hover(id,kind,extra)
    local ctx=extra or {}
    ctx.id,ctx.name,ctx.questLevel,ctx.requiredLevel=id,q[id].name,q[id].questLevel,q[id].requiredLevel
    ctx.starterKind,ctx.source=kind or "npc","Unknown contact"
    owner.data={questContext=ctx,tooltipFunc=ns.ShowQuestTooltip,onClick=true,onRightClick=true}
    assert(owner.data.tooltipFunc(owner))
end
local function modifier(down)
    shift=down
    callbacks.MODIFIER_STATE_CHANGED.handler(nil,"MODIFIER_STATE_CHANGED","LSHIFT")
end
for _,file in ipairs({"Data/RecipeCatalog","Data/SmithingQuests","DungeonEvidence","DungeonPlans","Quests","RecipeCatalog","SmithingQuests","QuestMaterials","QuestTooltips"}) do
    assert(loadfile(file..".lua"))("Test", ns)
end

q[8371]={name="Concerted Efforts",startedBy={{11}},finishedBy={{11}},zoneOrSort=1537,
    questLevel=60,requiredLevel=51,nextQuestInChain=8385,
    objectives={[3]={{20558,nil,0},{20559,nil,0},{20560,nil,0}}},
    reputationReward={{509,150},{730,200},{890,150},{2799,150}}}
q[8385]={name="Recurring quest",preQuestSingle={8371},specialFlags=1}
q[100]={name="Another quest",zoneOrSort=1537,startedBy={{11}},questLevel=12}
q.GetAllIds=function() return {8371,8385,100} end
n[11]={name="General",spawns={[1537]={{50,50}}}}
n[12]={name="Doctor",spawns={[40]={{20,33}}}}
for _,id in ipairs({20558,20559,20560,274895}) do i[id]={name="Mark "..id} end
bag[20558]=2
local rows={}
for _,row in ipairs(provider().rows) do rows[row.key]=row end
assert(reads==0)
owner.data=rows["zone-quests-summary-1537"]
assert(owner.data.tooltipFunc(owner) and has("Trivial 1"))
owner.data=rows["zone-quests-category-pvp"]
assert(owner.data.tooltipFunc(owner) and has("Very hard 1") and reads==0)
owner.data=rows["zone-quest-8371"]
assert(owner.data.tooltipFunc(owner) and has("Level 60") and has("PvP") and has("Requires level 51"))
assert(has("~50 yd") and has("2/3  Mark 20558") and has("1 short") and has("0/3  Mark 274895"))
assert(has("Hold Shift") and not has("Recurring quest") and not has("Faction 890"))
bag[20558]=4
modifier(true)
assert(has("4/3  Mark 20558") and has("Faction 890") and not has("Recurring quest") and reads==1)
inside=false
modifier(false)
assert(has("Faction 890"))
inside=true
active=nil
modifier(true)
assert(active==nil)
modifier(false)
print("PASS on-demand group and quest details, four marks, live bag counts and safe Shift refresh")

q[153]={name="Supplies",objectivesText={"Bring 15 Red Leather Bandanas."},
    objectives={[3]={{829,nil,0}}},startedBy={[2]={61}},finishedBy={{12}},nextQuestInChain=201}
o[61]={name="Weathered Stone",spawns={[1537]={{45,48}}}}
i[829]={name="Red Leather Bandana"}
q[201]={name="Follow-up",preQuestSingle={153},nextQuestInChain=202}
q[202]={name="Unrelated replacement"}
bag[829]=10
hover(153,"object",{xp=2345,money=501})
assert(has("10/15") and has("5 short") and has("Weathered Stone") and has("Turn in to Doctor"))
assert(has("2,345 XP") and has("5s 1c") and not has("Left-click") and has("Follow-up"))
modifier(true)
assert(has("Later quests") and has("Follow-up") and not has("Unrelated replacement"))
q[300]={name="Incomplete",objectivesText={"Find a pendant."},objectives={[3]={{829,nil,5}}}}
hover(300)
assert(has("Find a pendant") and not has("10/5") and not has("short"))
C_QuestLog={GetQuestObjectives=function(id)if id==300 then
    return {{type="item",objectID=829,numRequired=12}} end end}
hover(300)
assert(has("10/12"))
print("PASS object pickup, different turn-in, confirmed chain, currency and uncertain quantities")

q[2758]={name="The Origins of Smithing",requiredSkill={164,210}}
bag[6040]=3
hover(2758,nil,{professionRequirement="Blacksmithing 210"})
assert(has("Blacksmithing 210") and has("2/6") and has("0/20  Steel Bar") and has("0/8  Heavy Grinding Stone"))
bag[6040]=7
hover(2758)
assert(not has("remaining crafts"))
q[301]={name="Lost orders",startedBy={[3]={101}},finishedBy={{15}}}
i[101]={name="Torn note",npcDrops={14}}
n[14]={name="Scout",minLevel=30,maxLevel=32,spawns={[1537]={{21,30}}}}
n[15]={name="Inside contact",spawns={[719]={{-1,-1}}}}
hover(301,"item")
assert(has("Torn note") and has("Scout") and has("30–32") and has("Inside Blackfathom Deeps"))
assert(not has("-1.0") and not has("21.0, 76.0"))
q[302]={name="Entrance quest",startedBy={{15}}}
hover(302,"npc",{dungeon="Blackfathom Deeps"})
assert(has("pin entrance") and has("Dungeon"))
print("PASS outstanding crafts, equipped gear exclusion, item drops and dungeon entrance")

function C_QuestLog.ShouldShowQuestRewards(id) return id==153 or id==201 end
function GetNumQuestLogRewards() return 1 end
function GetQuestLogRewardInfo(_,id) return id==153 and "Torch" or "Helm",1,1,2 end
function GetNumQuestLogChoices() return 2 end
function GetQuestLogChoiceInfo(j,id) return "Choice "..j,1,1,3 end
hover(153,"object")
assert(has("Torch") and has("Choose one") and has("Choice 2") and has("Helm"))
hover(301,"item")
assert(not has("Choice 2"))
print("PASS native item rewards, choices and downstream rewards")

q[2761]={name="Smelt On, Smelt Off"}
hover(2761)
assert(has("Teaches ") and not has("Choice 2"))
owner.data.questContext={id=153,name="Recycled row"}
modifier(false)
assert(has("Smelt On, Smelt Off") and not has("Recycled row"))
print("PASS learned plans and recycled rows")
