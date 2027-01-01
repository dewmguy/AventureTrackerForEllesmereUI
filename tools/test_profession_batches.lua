-- Run from the addon directory with Lua 5.1+ or Fengari.
local ns = { BudgetedSort=table.sort, YieldForBudget=function() end }
local bags, known, prices = {[8365]=5}, {[20916]=true}, {}
function CreateFrame() return {RegisterEvent=function() end, SetScript=function() end} end
function GetItemCount(id) return bags[id] or 0 end
function IsSpellKnown(spell) return known[spell] end
function ns.GetMarketPrice(id) return prices[id] end
function ns.Get() return false end
function ns.CharacterKey() return "Chef" end
function ns.IsFishingMaterial(id) return id==8365 end
function ns.GetFishingMaterialSpot() end
for _,file in ipairs({"Data/RecipeCatalog", "Data/ProfessionTraining", "RecipeCatalog", "ProfessionRoutes"}) do
    assert(loadfile(file..".lua"))("Test", ns)
end
local function plan(rank, cap)
    local p={name="Cooking", skillLineID=185, rank=rank, maxRank=cap or 225}
    ns.BeginProfessionRouteBuild(false)
    local choice=ns.PrepareProfessionRouteCandidate(p,84,false)
    local cooking, fishing={}, {}
    ns.AddProfessionRouteRow(cooking,p,{p},84)
    ns.AddProfessionGatheringRouteRows(fishing,{skillLineID=356,rank=200},{p},84)
    ns.DiscardProfessionRouteBuild()
    return choice,cooking,fishing
end

-- Spider Sausage unlocks at 200, but Trout still wins until 215.
local route,rows,fish=plan(195)
assert(route.entry.productID==8364 and route.target==215 and route.expectedCrafts==20)
assert(rows[2].label=="20x Raw Mithril Head Trout")
assert(rows[2].detail:find("15 more needed",1,true))
assert(fish[2].label=="Catch 15x Raw Mithril Head Trout")
assert(plan(200).target==215)
assert(plan(215).entry.productID==17222)
assert(plan(195,205).expectedCrafts==10)

-- A trainer unlock really can be a better choice after using up the fish.
prices[8365],prices[12205]=1250,500
assert(plan(195).target==200)
bags[8365]=0
assert(plan(200).entry.productID==17222)
prices,bags,known={},{},{[2541]=true,[2546]=true}
assert(plan(70).target==90) -- skip two unrelated lessons
route,rows=plan(115)
assert(route.entry.productID==2687 and route.target==125 and route.expectedCrafts==11)
assert(rows[1].label():find("~11x",1,true) and rows[2].label=="~11x Boar Ribs")
assert(plan(120).target==125)
assert(not plan(225))
-- Don't send the player to gather enough for a long green grind by default.
-- Show the extra projection up front using the same bag balance.
known,bags={[20916]=true},{[8365]=5}
local catalog=ns.GetRecipeCatalogForProfession
function ns.GetRecipeCatalogForProfession(id)
    if id~=185 then return catalog(id) end
    for _,recipe in ipairs(catalog(id)) do
        if recipe.productID==8364 then return {recipe} end
    end
end
route,rows,fish=plan(195,300)
assert(route.target==235 and route.optionalTarget==255)
assert(route.optionalCrafts>route.expectedCrafts)
assert(rows[1].sourceText:find("Turns green at 235",1,true))
assert(rows[2].sourceText:find((route.optionalCrafts-5).." short",1,true))
assert(fish[2].sourceText:find("~"..(route.optionalCrafts-5).." total",1,true))
route,rows=plan(235,300)
assert(rows[1].label():find("is green",1,true))
print("PASS combined Cooking runs, Fishing shortages, prices, estimates, recipe switches and caps")

-- Trout turns yellow at 215, green at 235 and gray at 255.
local overtime,reads=0,0
function ns.GetWorkingOvertimeRank() reads=reads+1 return overtime end
local base=plan(225,300)
assert(base.chance==0.75 and reads==1)
-- Sum the expected crafts for all 20 points through gray, rounding only once.
local expected={144,139,134,129,125,120}
for points=0,5 do
    overtime=points
    route,rows=plan(235,300)
    local percent=50+2*points
    assert(math.abs(route.chance*100-percent)<0.0001 and route.tier==3)
    assert(rows[1].detail:find(percent.."% skill-up chance",1,true))
    assert((rows[1].tooltip:find("Working Overtime",1,true)~=nil)==(points>0))
    assert(route.expectedCrafts==expected[points+1])
end
assert(reads==7)
assert(rows[1].tooltip:find("Working Overtime (5/5) • 50% → 60%",1,true))
route,rows,fish=plan(225,300)
assert(route.expectedCrafts<base.expectedCrafts and route.optionalCrafts<base.optionalCrafts)
assert(rows[2].label=="~"..route.expectedCrafts.."x Raw Mithril Head Trout")
assert(fish[2].label=="Catch ~"..(route.expectedCrafts-5).."x Raw Mithril Head Trout")
assert(fish[2].sourceText:find("~"..(route.optionalCrafts-5).." total",1,true))
route,rows=plan(195,205)
assert(route.chance==1 and route.expectedCrafts==10 and not rows[1].tooltip:find("Overtime"))
route=plan(219,225)
assert(route.chance==1 and route.tier==4)
assert(not plan(255,300))
overtime=1
route,rows=plan(254,300)
assert(rows[1].tooltip:find("2.5% → 2.6%",1,true))
print("PASS Working Overtime ranks, recipe colors, capped chance, expected crafts and gathering totals")

local cook={name="Cooking",skillLineID=185,rank=235,maxRank=300}
overtime=5
ns.BeginProfessionRouteBuild(false)
local boosted=ns.PrepareProfessionRouteCandidate(cook,84,false)
ns.CommitProfessionRouteBuild()
overtime=0
ns.BeginProfessionRouteBuild(true)
local reset=ns.PrepareProfessionRouteCandidate(cook,84,true)
assert(reset.chance==0.5 and reset.expectedCrafts>boosted.expectedCrafts)
ns.DiscardProfessionRouteBuild()
ns.GetRecipeCatalogForProfession=catalog
print("PASS a Working Overtime refund invalidates the previous shopping list on inventory refresh")
