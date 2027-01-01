-- Run from the addon folder with Lua 5.1+ or Fengari.
local ns = { BudgetedSort=table.sort, YieldForBudget=function() end }
local providers, events, claimed, done, active, hidden = {}, {}, {}, {}, {}, {}
local rank, mapID, pin, refreshed = 14, 1455, nil, nil
local options = {showLegacy=true, showZoneQuests=true, questShowNPCStarters=true,
    questPlaceMapPinsDirectly=true, showUnspentLegacy=true}
function ns.Get(key) return options[key] end
function ns.Set(key, value) options[key]=value end
function ns.RegisterProvider(key, _, build) providers[key]=build end
function ns.RequestRefresh(key) refreshed=key end
function ns.CharacterKey() return "Tester" end
function ns.GetZoneName() return mapID==1455 and "Ironforge" or "The Barrens", mapID end
function ns.IsQuestHidden(id) return hidden[id] end
function ns.AttachExploration() end
function ns.ProfessionItemIcon(id) return id end
function ns.ProfessionItemTooltip(id) return function() return id end end
function ns.ActivateMapPin(...) pin={...} end
function UnitLevel() return 35 end
function UnitClass() return "Paladin","PALADIN" end
function UnitRace() return "Human","Human",1 end
function UnitFactionGroup() return "Alliance" end
function CreateFrame()
    return { RegisterEvent=function(self, event)
        events[event]=events[event] or {}
        table.insert(events[event],self)
    end, SetScript=function(self,_,fn) self.fn=fn end }
end
local zones = {uiMapIdToAreaId={[1455]=1537,[1413]=17},areaIdToUiMapId={[1537]=1455,[17]=1413}}
LibQuestieDB = { RequireContract=function() return true end,
    Enum={classKeys={PALADIN=2},raceMaskById={[1]=1}},
    Support={Get=function(key) if key=="ZoneDB" then return zones end end} }
Constants = { LegacyConsts={LEGACY_REWARD_TRACK_FACTION_ID=100,LEGACY_TREE_PROFESSIONS_ID=101} }
C_MajorFactions = {GetCurrentRenownLevel=function(id) assert(id==100) return rank end}
C_Traits = { GetConfigIDByTreeID=function() return 1 end,
    GetTreeCurrencyInfo=function() return {{quantity=0}} end }
C_QuestLog = {
    IsQuestFlaggedCompleted=function(id) return done[id]==true end,
    IsOnQuest=function(id) return active[id]==true end,
    IsQuestFlaggedCompletedOnAccount=function(id) return claimed[id]==true end,
}
local function adapter(rows)
    return setmetatable({GetAllIds=function()
        local ids={}
        for id in pairs(rows) do ids[#ids+1]=id end
        return ids
    end}, { __index=function(_,field)
        return function(id) return rows[id] and rows[id][field] end
    end })
end
-- QuestieDB Forever marks the Cub with a multi-class mask. Keep real
-- class quests (including shared ones) and normal Ratchet pickups intact.
QuestDB=adapter({
    [96383]={name="Legacy Reward: Spectral Bear Cub",zoneOrSort=17,requiredClasses=7,
        startedBy={{6791}},requiredLevel=1,questLevel=60},
    [96339]={name="Legacy Reward: Replica Ironforge Air Rifle",zoneOrSort=17,
        startedBy={{6791}},requiredLevel=1,questLevel=60},
    [123]={name="Class lesson",zoneOrSort=40,startedBy={{12}},requiredClasses=2},
    [124]={name="Shared lesson",zoneOrSort=40,startedBy={{12}},requiredClasses=7},
    [125]={name="Local errand",zoneOrSort=17,startedBy={{6791}}},
})
NpcDB=adapter({[6791]={name="Innkeeper Wiley",spawns={[17]={{62.05,39.41}}}},
    [12]={name="Mentor",spawns={[40]={{45,45}}}}})
ObjectDB,ItemDB=adapter({}),adapter({})
for _,file in ipairs({"Legacy","Instances","Quests"}) do
    assert(loadfile(file..".lua"))("Test",ns)
end
local function build(key)
    local result={}
    for _,row in ipairs(providers[key]().rows) do result[row.key]=row end
    return result
end
for _,map in ipairs({1455,1413}) do
    mapID=map
    local rows=build("zone-quests")
    assert(not rows["zone-quest-96383"] and not rows["zone-quest-96339"])
    assert(rows["zone-quest-123"] and rows["zone-quest-124"])
    if map==1413 then assert(rows["zone-quest-125"]) end
end
print("PASS Legacy pickups excluded from class and zone lists, normal quests intact")
local function rewards()
    local rows=build("legacy")
    return rows["legacy-reward-96339"], rows["legacy-reward-96383"]
end
assert(not rewards())
rank=15
local rifle,cub=rewards()
assert(rifle and not cub)
rank=24
assert(not select(2,rewards()))
rank=25
rifle,cub=rewards()
assert(rifle and cub and cub.tooltipFunc()==277714)
cub.onClick()
assert(pin[1]==1413 and pin[2]==62.05 and pin[3]==39.41 and pin[5]==true)
claimed[96339]=true
assert(not rewards())
hidden[96383]=true
assert(not select(2,rewards()))
hidden[96383],active[96383]=nil,true
assert(not select(2,rewards()))
active[96383],done[96383]=nil,true
assert(not select(2,rewards()))
done[96383],claimed[96383]=nil,true
assert(not select(2,rewards()))
claimed[96383]=nil
C_QuestLog.IsQuestFlaggedCompletedOnAccount=nil
assert(not select(2,rewards()))
print("PASS rank gates with spent points, Wiley pin, hidden, active, claimed and unknown status")

local function questEvent(event,...)
    refreshed=nil
    for _,frame in ipairs(events[event]) do frame.fn(frame,event,...) end
    return refreshed
end
assert(questEvent("QUEST_ACCEPTED",1,96383)[2]=="legacy")
assert(questEvent("QUEST_TURNED_IN",96339)[2]=="legacy")
assert(questEvent("QUEST_REMOVED",96383)[2]=="legacy")
assert(questEvent("QUEST_ACCEPTED",1,125)=="zone-quests")
print("PASS targeted Legacy refresh for reward pickups only")

-- A pending point, the overall Legacy rank and unspent points do not
-- confer Working Overtime. A late trait load or a refund updates routes.
options.showLegacy=false
assert(ns.GetWorkingOvertimeRank()==0)
local applied,reads=2,0
function C_Traits.GetConfigIDByTreeID(id) assert(id==101) return 42 end
function C_Traits.GetNodeInfo(config,node)
    assert(config==42 and node==110290)
    reads=reads+1
    return {activeRank=applied,currentRank=5}
end
assert(questEvent("TRAIT_CONFIG_LIST_UPDATED")=="professions")
assert(ns.GetWorkingOvertimeRank()==2)
assert(not questEvent("TRAIT_NODE_CHANGED",123))
assert(not questEvent("TRAIT_TREE_CHANGED",999) and reads==2)
assert(not questEvent("TRAIT_NODE_CHANGED",110290))
applied=5
assert(questEvent("TRAIT_NODE_CHANGED",110290)=="professions")
applied=0
assert(questEvent("TRAIT_TREE_CHANGED",101)=="professions")
applied=nil
assert(ns.GetWorkingOvertimeRank()==0)
applied=3
issecretvalue=function(n) return n==3 end
assert(ns.GetWorkingOvertimeRank()==0)
issecretvalue=nil
C_Traits.GetNodeInfo=function() error("config not ready") end
assert(ns.GetWorkingOvertimeRank()==0)
print("PASS Working Overtime uses applied ranks, refreshes on changes and tolerates missing trait data")
