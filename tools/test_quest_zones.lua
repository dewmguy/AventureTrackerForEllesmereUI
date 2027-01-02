-- Exercise zone summaries through the actual Quest Progress provider.
local ns={BudgetedSort=table.sort,YieldForBudget=function() end}
local settings={showZoneQuests=true,questShowNPCStarters=true,questZoneSortMode="recent",
    questShowZoneLevels=true,questHighLevelZonesFirst=true,questContinentSortMode="current",
    questSortMode="level_desc",zoneQuestVisitedByCharacter={}}
local zones={areaIdToUiMapId={},uiMapIdToAreaId={}}
local quests,npcs,maps,ids={},{},{},{}
local provider,scans= nil,0
function ns.Get(key) return settings[key] end
function ns.Set(key,v) settings[key]=v end
function ns.GetZoneName() return "Westfall",1436 end
function ns.CharacterKey() return "Traveler" end
function ns.RegisterProvider(key,_,fn) if key=="zone-quests" then provider=fn end end
function UnitLevel() return 39 end
function UnitClass() return "Mage","MAGE" end
function CreateFrame() return {RegisterEvent=function() end,SetScript=function() end} end
LibQuestieDB={Support={Get=function(key) if key=="ZoneDB" then return zones end end}}
C_Map={
    GetMapInfo=function(id) return maps[id] end,
    GetMapLevels=function(id)
        if id==8000 then return 32,34 end
        if id==1455 then error("map not ready") end
        return 0,0
    end,
}
function quests.GetAllIds() scans=scans+1 return ids end
ns.QuestData={
    GetEntities=function() return quests,npcs,{},{} end,
    Value=function(db,key,id) return db[id] and db[id][key] end,
    IsComplete=function() return false end,IsInLog=function() return false end,
    ProfessionSkills=function() return {} end,RequirementsMet=function() return true end,
    Starter=function() return "Quest giver",1,"npc" end,
}
local tip={}
GameTooltip={SetOwner=function() tip={} end,SetText=function(_,t) tip[1]=t end,
    AddLine=function(_,t) tip[#tip+1]=t end,Show=function() end}
for _,file in ipairs({"Data/Exploration","DungeonEvidence","DungeonPlans","Quests","QuestTooltips"}) do
    assert(loadfile(file..".lua"))("Test",ns)
end
for id,zone in pairs(ns.ExplorationZones) do
    local range=assert(ns.ZoneLevelRanges[id],zone.name)
    assert(range[1]>0 and range[1]<=range[2])
end
assert(ns.ZoneLevelRanges[2521][2]==12)
local function visit(map,area,name,recent,levels,continent)
    maps[map]={name=name,mapType=3,parentMapID=continent or 1415}
    zones.areaIdToUiMapId[area],zones.uiMapIdToAreaId[map]=map,area
    settings.zoneQuestVisitedByCharacter["Traveler:"..area]=
        {name=name,mapID=map,areaID=area,lastVisited=recent}
    npcs[area]={name=name,spawns={[area]={{50,50}}}}
    for _,level in ipairs(levels) do
        local id=100+#ids
        ids[#ids+1]=id
        quests[id]={name="Quest "..id,zoneOrSort=area,questLevel=level or nil,startedBy={{area}}}
    end
end
maps[1414]={name="Kalimdor",mapType=2}
maps[1415]={name="Eastern Kingdoms",mapType=2}
visit(1436,40,"Westfall",1,{14,50})
visit(1431,10,"Duskwood",9,{21})
visit(1437,11,"Wetlands",2,{12})
visit(1422,28,"Western Plaguelands",3,{12})
visit(1417,45,"Arathi Highlands",4,{24,38})
visit(1416,36,"Alterac Mountains",6,{39})
visit(1433,44,"Redridge Mountains",8,{18})
visit(1453,1519,"Stormwind City",10,{20,30,false,-1})
visit(1455,1537,"Ironforge",7,{false})
visit(1426,1,"Dun Morogh",11,{})
visit(8000,8000,"New zone",5,{31})
visit(2482,616,"Mount Hyjal",2,{55},1414)
visit(2652,16651,"Shen'dralas",3,{40},1414)
-- The submap saved during this visit has no range of its own.
maps[7999]=maps[1431]
settings.zoneQuestVisitedByCharacter["Traveler:10"].mapID=7999
local function build()
    local rows,order={},{}
    for _,row in ipairs(provider().rows) do
        local id=tonumber(row.key:match("^zone%-quests%-summary%-(%d+)$"))
        if id then rows[id]=row order[#order+1]=id end
    end
    return rows,table.concat(order,",")
end
local rows,order=build()
assert(order=="40,28,36,45,8000,11,10,44,1519,1537,616,16651",order)
assert(rows[40].rightText=="lvl 10–20" and rows[10].rightText=="lvl 18–30")
assert(rows[8000].rightText=="lvl 32–34" and not rows[1])
assert(rows[616].rightText=="lvl 55–60" and rows[16651].rightText=="lvl 35–45")
assert(rows[10].tooltipFunc({data=rows[10]}) and table.concat(tip):find("Recommended levels 18–30",1,true))
print("PASS current zone pinned, ranges by map ID, submaps, highest first per continent and ties")
assert(rows[1519].rightText=="Quest lvl 20–30" and not rows[1537].rightText)
assert(rows[1519].tooltipFunc({data=rows[1519]}) and table.concat(tip):find("Quest levels 20–30",1,true))
settings.questMaxPerZone=1
rows=build()
assert(rows[1519].rightText=="Quest lvl 30" and rows[40].rightText=="lvl 10–20")
print("PASS city quest levels respect filters, missing levels and unchanging zone recommendations")
settings.questShowZoneLevels=false
settings.questMaxPerZone=0
settings.questZoneSortMode="quests"
rows,order=build()
assert(order=="40,28,45,36,8000,11,10,44,1519,1537,616,16651",order)
assert(not rows[40].rightText and not rows[45].rightText and not rows[1519].rightText)
settings.questShowZoneLevels=true
settings.questHighLevelZonesFirst=false
settings.questZoneSortMode="recent"
rows,order=build()
assert(order=="40,1519,10,44,1537,36,8000,45,28,11,16651,616",order)
assert(rows[10].rightText=="lvl 18–30" and scans==1)
settings.questHistoryScope="current"
rows,order=build()
assert(order=="40" and rows[40].rightText=="lvl 10–20")
print("PASS independent zone toggles, restored visit order, history scope and cached quest data")
