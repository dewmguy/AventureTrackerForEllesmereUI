-- Exercise the live quest provider with a small fake QuestieDB. Run from the
-- addon folder under Lua 5.1+ or Fengari.
local ns = { BudgetedSort=table.sort, YieldForBudget=function() end }
local done, active, hidden, events = {}, {}, {}, {}
local level, provider, spawnReads = 26, nil, 0
local config = {showZoneQuests=true, questShowZoneLevels=true, questHighLevelZonesFirst=true,
    questShowNPCStarters=true, questShowObjectStarters=true,
    questShowItemStarters=true, questDifficultyFilter="atlevel"}
local zones = {
    uiMapIdToAreaId={[1455]=1537}, areaIdToUiMapId={[1537]=1455,[3]=1418,[139]=1423},
    instanceIdToAreaId={[70]=1337,[48]=719,[229]=1583,[189]=796,[9999]=8888},
    dungeons={[1337]={"Uldaman",{1517,10033},3}, [719]={"Blackfathom Deeps",{},40},
        [3456]={"Naxxramas",{10062},139,{{139,34.25,19.45}}}, [16871]={"The Barrow Deeps",nil,616},
        [1583]={"Blackrock Spire",nil,51}},
    subZoneToParentZone={[1517]=3,[10033]=1337,[10062]=3456},
}
LibQuestieDB = {
    RequireContract=function() return true end,
    Enum={raceMaskById={[1]=1},classKeys={PALADIN=2,MAGE=128}},
    Support={Get=function(key) if key=="ZoneDB" then return zones end end},
}
function UnitLevel() return level end
function UnitClass() return "Paladin","PALADIN" end
function UnitRace() return "Human","Human",1 end
function UnitFactionGroup() return "Alliance" end
local listReads=0
C_LFGList={
    GetAvailableActivities=function(category)
        assert(category==2)
        listReads=listReads+1
        return {1,2,3,4,5,6}
    end,
    GetActivityInfoTable=function(id)
        if id==1 then return {mapID=229,minLevelSuggestion=58,maxLevelSuggestion=60} end
        if id==2 then return {mapID=48,minLevelSuggestion=25,maxLevelSuggestion=33} end
        if id==3 then return {mapID=70,minLevelSuggestion=0,maxLevelSuggestion=0} end
        if id==4 then return {mapID=9999,minLevelSuggestion=20,maxLevelSuggestion=28} end
        if id==5 then return {mapID=9999,minLevelSuggestion=26,maxLevelSuggestion=34} end
        error("activity unavailable")
    end,
}
function ns.Get(k) return config[k] end
function ns.Set(k,v) config[k]=v end
function ns.CharacterKey() return "Tester" end
function ns.GetZoneName() return "Ironforge",1455 end
function ns.RegisterProvider(k,_,f) if k=="zone-quests" then provider=f end end
function ns.IsQuestHidden(id) return hidden[id] end
function ns.GetProfessionList() return {} end
function ns.IsQuestEventAvailable(_,id) return id~=98 end
C_QuestLog = {
    IsQuestFlaggedCompleted=function(id) return done[id]==true end,
    IsOnQuest=function(id) return active[id]==true end,
}
function CreateFrame()
    return {RegisterEvent=function(self,event)
            events[event] = events[event] or {}
            table.insert(events[event],self)
        end,
        SetScript=function(self,k,f) self.handler=f end}
end

local npc = {
    [11]={name="City contact",spawns={[1537]={{50,50}}}},
    [12]={name="Inside",spawns={[10033]={{-1,-1}}}},
    [13]={name="Dig site",spawns={[1517]={{50,50}}}},
    [14]={name="Two sources",spawns={[1337]={{-1,-1}},[3]={{50,50}}}},
    [15]={name="Second dungeon",spawns={[719]={{-1,-1}}}},
    [16]={name="Raid contact",spawns={[10062]={{-1,-1}}}},
    [17]={name="Spire contact",spawns={[1583]={{-1,-1}}}},
    [18]={name="Barrow contact",spawns={[16871]={{-1,-1}}}},
}
local q = {
    [1]={name="A",zoneOrSort=1537,questLevel=8},
    [2]={name="B",zoneOrSort=1537,preQuestSingle={1},requiredLevel=28,questLevel=28},
    [3]={name="C",zoneOrSort=1517,preQuestSingle={2},requiredLevel=37,finishedBy={{12}}},
    [4]={name="D",zoneOrSort=1517,preQuestSingle={3},startedBy={{12}}},
    [5]={name="Outdoor task",zoneOrSort=1517,startedBy={{13}},finishedBy={{13}}},
    [6]={name="Optional introduction",zoneOrSort=1537,breadcrumbForQuestId=7},
    [7]={name="Inside pickup",zoneOrSort=1517,breadcrumbs={6},startedBy={{12}}},
    [8]={name="Other chain",zoneOrSort=1517,preQuestSingle={9,10},finishedBy={{12}}},
    [9]={name="Wrong faction",zoneOrSort=1537,requiredRaces=2},
    [10]={name="Right faction",zoneOrSort=1537},
    [11]={name="Group",zoneOrSort=1517,preQuestGroup={12,13},finishedBy={{12}}},
    [12]={name="First",zoneOrSort=1537},
    [13]={name="Second",zoneOrSort=1537},
    [14]={name="Loop",zoneOrSort=1517,preQuestSingle={15}},
    [15]={name="Cycle",zoneOrSort=1537,preQuestSingle={14}},
    [16]={name="Mixed",zoneOrSort=1517,objectives={[3]={{33}}}},
    [17]={name="Other dungeon",zoneOrSort=719,preQuestSingle={2},finishedBy={{15}}},
    [18]={name="Parent required",zoneOrSort=1517,parentQuest=19,finishedBy={{12}}},
    [19]={name="Parent",zoneOrSort=1537},
    [20]={name="Choice",zoneOrSort=1517,preQuestSingle={21,22},finishedBy={{12}}},
    [21]={name="Can pick up",zoneOrSort=1537},
    [22]={name="Already accepted",zoneOrSort=1537},
    [23]={name="Ordinary quest",zoneOrSort=1537,requiredLevel=40},
    [24]={name="Raid preparation",zoneOrSort=1537,requiredLevel=28},
    [25]={name="Raid chain target",zoneOrSort=10062,preQuestSingle={24},finishedBy={{16}}},
    [26]={name="Raid pickup",zoneOrSort=3456,startedBy={{16}}},
    [27]={name="Spire dungeon step",zoneOrSort=1583,finishedBy={{17}}},
    [28]={name="Spire preparation",zoneOrSort=1537},
    [29]={name="Spire raid target",zoneOrSort=1583,questFlags=72,preQuestSingle={28},finishedBy={{17}}},
    [30]={name="Unflagged raid step",zoneOrSort=16871,finishedBy={{18}}},
    [97]={name="Repeatable",zoneOrSort=1517,specialFlags=1},
    [98]={name="Closed event",zoneOrSort=1517},
    [99]={name="Mage only",zoneOrSort=1517,requiredClasses=128},
}
for _, row in pairs(q) do
    row.startedBy = row.startedBy or {{11}}
    row.finishedBy = row.finishedBy or {{11}}
    row.questLevel = row.questLevel or 40
end
local function Adapter(records)
    local ids = {}
    for id in pairs(records) do ids[#ids+1]=id end
    return setmetatable({GetAllIds=function() return ids end}, {__index=function(_,key)
        return function(id)
            if key=="spawns" then spawnReads=spawnReads+1 end
            return records[id] and records[id][key]
        end
    end})
end
QuestDB, NpcDB, ObjectDB = Adapter(q), Adapter(npc), Adapter({})
ItemDB = Adapter({[33]={name="Stone",class=12,npcDrops={14}}})
for _, name in ipairs({"Instances","DungeonEvidence","DungeonPlans","Quests","Data/SmithingQuests",
    "SmithingQuests","QuestMaterials","QuestTooltips"}) do
    assert(loadfile(name..".lua"))("Test",ns)
end
local function Fire(event, ...)
    for _,frame in ipairs(events[event] or {}) do frame.handler(frame,event,...) end
end
local function Build(event)
    Fire(event)
    local rows, steps = {}, {}
    for _, row in ipairs(provider().rows) do
        assert(not rows[row.key], "duplicate "..row.key)
        rows[row.key]=row
        local id = tonumber(row.key:match("^dungeon:1337%-zone%-quest%-(%d+)$"))
        if id then steps[id]=row end
    end
    return steps,rows
end
done[1],active[22]=true,true
local steps,rows=Build("QUEST_LOG_UPDATE")
assert(steps[2] and steps[2].rightText=="Requires level 28" and steps[2].detail:find("Leads to C"))
assert(not steps[1] and not steps[3] and not steps[4] and not steps[5] and not steps[6])
assert(steps[7].rightText=="Pick up inside" and steps[16].detail:find("outside"))
assert(steps[10] and not steps[9] and steps[12] and steps[13] and not steps[11])
assert(steps[19] and not steps[18] and steps[22] and not steps[21])
assert(not steps[14] and not steps[15] and not steps[97] and not steps[98] and not steps[99])
assert(not rows["zone-quest-2"] and not rows["zone-quest-23"])
assert(rows["dungeon:719-zone-quest-2"] and not rows["zone-quests-dungeons"].detail:find("available"))
local reads=spawnReads
Build()
assert(spawnReads==reads)
print("PASS level gates, eligibility, alternate paths, shared steps, mixed sources, aliases and cached redraw")
level=28
steps,rows=Build("PLAYER_LEVEL_UP")
assert(steps[2].rightText=="To pick up" and rows["zone-quest-2"])
active[2],active[19],done[12],done[1]=true,true,true,nil
steps,rows=Build("QUEST_ACCEPTED")
assert(steps[2].rightText=="In your log" and not steps[2].onClick and steps[2].onRightClick)
assert(steps[2].detail:find("Leads to C") and not steps[1] and not steps[3])
assert(not rows["zone-quest-2"] and steps[18] and not steps[19] and steps[13] and not steps[12])
local summary=rows["zone-quests-summary-dungeon:1337"]
assert(summary.detail:find("in your log") and not summary.label():find("available"))
local lines={}
GameTooltip={SetOwner=function() end,SetText=function(_,s) lines={s} end,
    AddLine=function(_,s) lines[#lines+1]=s end,Show=function() end}
assert(summary.tooltipFunc({data=summary}) and not table.concat(lines):find("available"))
assert(table.concat(lines):find("Recommended levels 42–52",1,true))
assert(steps[2].tooltipFunc({data=steps[2]}) and table.concat(lines):find("In your log"))
assert(not table.concat(lines):find("Left%-click"))
print("PASS active B, missing history, no stale pickup action, group/quest tooltips, current zone and active parent")
local raids,dungeons=rows["zone-quests-raids"],rows["zone-quests-dungeons"]
assert(raids.label()=="+ Raid quests" and raids.detail=="3 raids • 4 quest steps")
assert(dungeons.label()=="+ Dungeon quests" and dungeons.detail:find("3 dungeons"))
local function DungeonOrder(list)
    local order={}
    for _,group in ipairs(list["zone-quests-dungeons"].questSummary.groups) do
        order[#order+1]=group.id
    end
    return table.concat(order,",")
end
assert(DungeonOrder(rows)=="1583,1337,719")
assert(rows["zone-quests-summary-dungeon:1583"].rightText=="lvl 55–60")
assert(summary.rightText=="lvl 42–52" and summary.fitRightText)
assert(rows["zone-quests-summary-dungeon:719"].rightText=="lvl 25–33")
assert(listReads==1)
config.questShowZoneLevels=false
local _,hiddenLevels=Build()
assert(DungeonOrder(hiddenLevels)=="1583,1337,719" and not hiddenLevels[summary.key].rightText)
config.questHighLevelZonesFirst,config.questShowZoneLevels=false,true
local _,alphabetical=Build()
assert(DungeonOrder(alphabetical)=="719,1583,1337" and alphabetical[summary.key].rightText=="lvl 42–52")
config.questHighLevelZonesFirst=true
assert(listReads==1)
local fallback,coverage=ns.GetDungeonLevelRanges(nil),0
for _,range in pairs(fallback) do
    assert(range[1]>0 and range[2]>=range[1])
    coverage=coverage+1
end
assert(coverage==28 and fallback[719][1]==24 and fallback[796][2]==45 and fallback[16544][1]==28)
local merged=ns.GetDungeonLevelRanges(zones.instanceIdToAreaId)
assert(merged[8888][1]==20 and merged[8888][2]==34 and not merged[2159])
print("PASS dungeon levels, wing ranges, client overrides, cached redraws, independent toggles and alphabetical order")
local raidSummary=rows["zone-quests-summary-raid:3456"]
local prep=rows["raid:3456-zone-quest-24"]
assert(prep and prep.detail:find("Leads to Raid chain target") and rows["zone-quest-24"])
assert(rows["raid:3456-zone-quest-26"].rightText=="Pick up inside")
assert(not rows["zone-quests-summary-dungeon:3456"])
assert(rows["raid:16871-zone-quest-30"] and not rows["zone-quest-30"])
local barrow=rows["zone-quests-summary-raid:16871"]
assert(barrow.rightText=="No attunement" and barrow.tooltipFunc({data=barrow}))
assert(table.concat(lines):find("One raider needs the Brooch of the Wardens"))
assert(not raidSummary.rightText and not rows["zone-quests-summary-raid:1583"].rightText)
assert(rows["dungeon:1583-zone-quest-27"] and not rows["raid:1583-zone-quest-27"])
assert(rows["raid:1583-zone-quest-28"] and not rows["dungeon:1583-zone-quest-28"])
assert(raids.tooltipFunc({data=raids}) and lines[1]=="Raid quests")
assert(table.concat(lines):find("3 to pick up") and table.concat(lines):find("1 inside"))
assert(prep.tooltipFunc({data=prep}) and table.concat(lines):find("Raid • Naxxramas",1,true))
assert(prep.onClick and prep.onRightClick)
local pin
function ns.ActivateMapPin(...) pin={...} end
rows["raid:3456-zone-quest-26"].onClick()
assert(pin[1]==1423 and pin[2]==34.25 and pin[3]==19.45 and pin[4]:find("Naxxramas entrance"))
print("PASS raid destinations, subzones, mixed targets, prerequisites, counts, tooltips and entrance pins")
reads=spawnReads
assert(not raidSummary.visible() and not prep.visible())
raids.onClick()
assert(raidSummary.visible() and not prep.visible() and not summary.visible())
raidSummary.onClick()
assert(prep.visible())
dungeons.onClick()
raids.onClick()
assert(not prep.visible() and not raidSummary.visible() and summary.visible())
assert(spawnReads==reads)
active[24]=true
steps,rows=Build("QUEST_ACCEPTED")
prep=rows["raid:3456-zone-quest-24"]
assert(prep.rightText=="In your log" and not prep.onClick and not prep.visible())
assert(rows["zone-quests-dungeons"].expanded() and not rows["zone-quests-raids"].expanded())
rows["zone-quests-raids"].onClick()
assert(prep.visible())
done[24],active[24]=true,nil
steps,rows=Build("QUEST_TURNED_IN")
assert(not rows["raid:3456-zone-quest-24"] and rows["raid:3456-zone-quest-25"].visible())
assert(not rows["zone-quest-25"])
print("PASS independent expansion, cached clicks and raid progression through acceptance and turn-in")
done[1],done[2],active[2],done[13],done[19],active[19]=true,true,nil,true,true,nil
steps=Build("QUEST_TURNED_IN")
assert(steps[3].rightText=="Requires level 37" and steps[11] and not steps[2] and not steps[18])
level=52
steps,rows=Build("PLAYER_LEVEL_UP")
assert(steps[3] and not rows["zone-quest-23"])
active[3]=true
assert(Build("QUEST_ACCEPTED")[3].rightText=="In your log")
active[3]=nil
assert(Build("QUEST_REMOVED")[3].rightText=="To pick up")
done[3]=true
assert(Build("QUEST_TURNED_IN")[4].rightText=="Pick up inside")
done[4],hidden[7]=true,true
steps=Build("QUEST_TURNED_IN")
assert(not steps[4] and not steps[7])
print("PASS turn-in, abandon, locked pickup, gray steps, inside follow-up, hidden and completed quests")

for id in pairs(q) do hidden[id]=id~=30 end
steps,rows=Build("QUEST_LOG_UPDATE")
assert(not rows["zone-quests-dungeons"] and rows["zone-quests-raids"].detail=="1 raid • 1 quest step")
hidden[30],hidden[27]=true,nil
steps,rows=Build("QUEST_LOG_UPDATE")
assert(not rows["zone-quests-raids"] and rows["zone-quests-dungeons"].detail=="1 dungeon • 1 quest step")
print("PASS empty groups disappear and raid-only Quest Progress stays visible")

-- Entry quests are filed outside the lair. The abbreviated paths still use
-- the database for alternate, parallel and availableStartingWith edges.
zones.dungeons[2159]={"Onyxia's Lair",nil,15}
zones.dungeons[3606]={"Hyjal Summit",nil,616}
zones.dungeons[16597]={"Hyjal Summit",nil,616}
npc[41]={name="Helendis Riverhorn",spawns={[46]={{85.82,68.95}}}}
npc[42]={name="Hyjal contact",spawns={[16597]={{-1,-1}}}}
npc[43]={name="Inside Onyxia",spawns={[2159]={{-1,-1}}}}
local function Quest(id,name,area,giver,min,prior)
    q[id]={name=name,zoneOrSort=area,startedBy={{giver}},finishedBy={{giver}},
        questLevel=60,requiredLevel=min,preQuestSingle=prior}
end
Quest(4182,"Dragonkin Menace",46,41,48)
Quest(6403,"The Great Masquerade",1519,11,50,{4182})
Quest(99435,"Alternate",1519,11,50,{4182})
Quest(6502,"Drakefire Amulet",1583,11,50,{6403,99435})
Quest(98325,"Blood and Thunder",3,11,55)
Quest(4903,"Warlord's Command",1583,11,55)
q[4903].availableStartingWith=98325
for id=6582,6584 do Quest(id,"Trial "..id,15,11,55,{4903}) end
Quest(6602,"Blood of the Black Dragon Champion",1583,11,55)
q[6602].preQuestGroup={6582,6583,6584}
Quest(7509,"A second quest",2159,43,60)
Quest(93314,"Hyjal quest",16597,42,60)
hidden[7509]=true
QuestDB,NpcDB=Adapter(q),Adapter(npc)
local bags,bank,worn,refresh=0,0,false,0
C_Item={
    GetItemCount=function(id,includeBank)
        assert(id==16309)
        return bags+(includeBank and bank or 0)
    end,
    IsEquippedItem=function(id) return id==16309 and worn end,
}
local lair,key="zone-quests-summary-raid:2159","raid:2159-zone-quest-"
level=45
Fire("ADDON_LOADED","QuestieDB")
steps,rows=Build()
assert(rows[lair].rightText=="Amulet required" and rows[lair].detail=="1 level-locked")
local start=rows[key..4182]
assert(start.rightText=="Requires level 48" and start.detail:find("Helendis Riverhorn"))
assert(start.onClick and start.onRightClick and not rows[key..98325])
assert(start.tooltipFunc({data=start}) and table.concat(lines):find("carry or equip a Drakefire Amulet"))
assert(rows["zone-quests-summary-raid:3606"].rightText=="No attunement")
assert(ns.RaidEntries()[16597].label=="No attunement")
assert(rows["zone-quests-raids"].tooltipFunc({data=rows["zone-quests-raids"]}))
assert(table.concat(lines):find("Amulet required") and table.concat(lines):find("Hyjal Summit"))
level,active[99435],hidden[7509],config.questSortMode=60,true,nil,"name"
steps,rows=Build("QUEST_ACCEPTED")
assert(rows[lair].questSummary.candidates[1].id==99435 and rows[key..7509])
assert(not rows[key..6403] and not rows[key..4182] and rows[key..99435].rightText=="In your log")
active[99435],done[99435]=nil,true
steps,rows=Build("QUEST_TURNED_IN")
assert(rows[key..6502] and rows[key..6502].detail:find("Drakefire Amulet"))
print("PASS Onyxia entry path outside the raid, level lock, alternate in-log step, Hyjal aliases and raid hints")

function ns.RequestRefresh(providerKey)
    if providerKey=="zone-quests" then refresh=refresh+1 end
end
reads=spawnReads
for i=1,20 do Fire("BAG_UPDATE_DELAYED") end
assert(refresh==0 and spawnReads==reads)
bank=1
steps,rows=Build("BANKFRAME_OPENED")
assert(refresh==1 and not rows[key..6502] and rows[key..7509] and rows[lair].rightText=="Amulet in bank")
assert(rows[lair].tooltipFunc({data=rows[lair]}) and table.concat(lines):find("out of the bank"))
bags,bank=1,0
steps,rows=Build("BAG_UPDATE_DELAYED")
assert(refresh==2 and rows[lair].rightText=="Amulet ready" and not rows[key..6502])
worn,bags=true,0
steps,rows=Build("PLAYER_EQUIPMENT_CHANGED")
assert(refresh==2 and rows[lair].rightText=="Amulet ready" and spawnReads==reads)
worn,done[6502]=false,true
steps,rows=Build("QUEST_TURNED_IN")
assert(rows[lair].rightText=="Bring amulet" and not rows[key..6502])
hidden[7509],bank=true,1
steps,rows=Build("QUEST_LOG_UPDATE")
local overview=rows["zone-quests-raids"]
assert(not rows[lair] and overview.tooltipFunc({data=overview}))
assert(table.concat(lines):find("Amulet in bank"))
hidden[7509],bank=nil,0
print("PASS bank, bags, equipped, completed without amulet and unchanged inventory events without rescans")

function UnitFactionGroup() return "Horde" end
level=54
steps,rows=Build("PLAYER_LEVEL_CHANGED")
assert(rows[key..98325].rightText=="Requires level 55" and not rows[key..6502])
level,active[98325]=55,true
steps,rows=Build("QUEST_ACCEPTED")
assert(rows[key..4903] and not rows[key..98325])
active[98325],done[4903],done[6582],active[6584]=nil,true,true,true
steps,rows=Build("QUEST_TURNED_IN")
assert(not rows[key..6582] and rows[key..6583] and rows[key..6584].rightText=="In your log")
hidden[6583]=true
steps,rows=Build("QUEST_LOG_UPDATE")
assert(not rows[key..6583] and not rows[key..6602])
print("PASS Horde starter, active gate, parallel trials and hidden steps")
