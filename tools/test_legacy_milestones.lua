-- Run from the addon directory with Lua 5.1+ or Fengari.
local ns = { BudgetedSort=table.sort }
local build, event, player, ids, names, completed, blocked, progress
local category,limit = "Classes",10
local settings={showLegacy=true,showLegacyChallenges=true}
function ns.Get(key) if key=="legacyChallengeLimit" then return limit end return settings[key] end
function ns.RegisterProvider(_,_,fn) build=fn end
function ns.IsExplorerChallenge() return false end
function ns.AttachExploration() end
function ns.InvalidateExploration() end
function ns.GetZoneName() return "Ironforge" end
function CreateFrame()
    return {RegisterEvent=function() end,SetScript=function(_,_,fn) event=fn end}
end
function UnitClass() return player,player:upper() end
function UnitLevel() return 18 end
function GetCategoryList() return {1} end
function GetCategoryInfo() return category end
function GetCategoryNumAchievements() return #ids end
function GetAchievementInfo(_,index)
    local id=ids[index]
    return id,names[id],0,completed[id] or false
end
function IsAchievementEligible(id) return not blocked[id] end
function GetAchievementNumCriteria() return 1 end
function GetAchievementCriteriaInfo(id) return "Progress",0,false,progress[id] or 0,100 end
C_Traits={GetTraitCurrencyForAchievement=function() return 1 end}
assert(loadfile("Legacy.lua"))("Test",ns)

local function expect(...)
    local wanted={...}
    local rows=build().rows
    assert(#rows==#wanted,player..": expected "..#wanted.." challenges, got "..#rows)
    for index,id in ipairs(wanted) do
        assert(rows[index].key=="legacy-challenge-"..id,player..": unexpected "..rows[index].label)
    end
end

-- All nine classes share one cached catalogue. Later goals appear first and
-- have more progress. Neither should override the earliest unfinished goal.
local classes={"Warrior","Druid","Hunter","Mage","Paladin","Priest","Rogue","Shaman","Warlock"}
local titles={"Novice ","Experienced ","Master "}
ids,names,completed,blocked,progress={},{},{},{},{}
for i,class in ipairs(classes) do
    for tier=3,1,-1 do
        local id=63968+(i-1)*3+tier
        ids[#ids+1]=id
        names[id]="Localized "..id
        progress[id]=tier*30
    end
end
for tier=1,3 do
    for i,class in ipairs(classes) do
        player=class
        expect(63968+(i-1)*3+tier)
    end
    for i=1,#classes do completed[63968+(i-1)*3+tier]=true end
    event(nil,"ACHIEVEMENT_EARNED",63968+tier)
end
for _,class in ipairs(classes) do
    player=class
    expect()
end
print("PASS all nine classes advance one Legacy tier at a time and stop after Master")

-- One copy can be completed even if the other is still listed. Spelunker
-- has its own sequence, independent of class and the suggestion limit.
player="Mage"
ids={61996,63979,61995,61994,63978,62033,62032,62031}
completed,blocked,progress={[63978]=true},{},{[61995]=10,[63979]=80,[62033]=99}
ns.InvalidateLegacyChallenges()
expect(63979,62031)
limit=1
expect(63979)
limit=10
completed[63979]=true
event(nil,"ACHIEVEMENT_EARNED",63979)
expect(61996,62031)
blocked[62031]=true
event(nil,"CRITERIA_UPDATE")
expect(61996,62032)
print("PASS paired IDs, completed copies in either order, independent Spelunker tiers and row limits")

-- Unknown IDs use exact titles, even under a class-specific category.
category="Paladin"
player="Paladin"
ids,names,completed,blocked,progress={3,2,1,4},{},{},{[1]=true},{[3]=95,[2]=20}
for tier,title in ipairs(titles) do names[tier]=title..player end
names[4]="A separate class challenge"
ns.InvalidateLegacyChallenges()
expect(2,4)
print("PASS class title fallback skips ineligible milestones and preserves unrelated class goals")
