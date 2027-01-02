-- Run from the addon directory with Lua 5.1+ or Fengari.
-- Exercise the real render, provider patch and collapse paths. The scroll frame
-- can lose its binding or geometry between a render and the next UI frame.
local unpack = unpack or table.unpack
local ns = { EUI={}, DEFAULTS={} }
local settings = { enabled=true, paneHeightLimitMode="PIXELS", paneHeightLimitPixels=250 }
local timers, widgets, snapshots = {}, {}, 0
C_Timer = { After=function(_, callback) timers[#timers+1]=callback end }
local function nextFrame()
    local callbacks=timers
    timers={}
    for _,callback in ipairs(callbacks) do callback() end
end
local function settle()
    for _=1,5 do
        if #timers==0 then return end
        nextFrame()
    end
    assert(#timers==0, "viewport repair kept scheduling work")
end
function wipe(t) for k in pairs(t) do t[k]=nil end return t end
function ns.Get(k) return settings[k] end
function ns.Set(k,v)
    settings[k]=v
    if k=="collapsed" then ns.RequestRefresh(false,"toggle") end
end
function ns.DB() return settings end
function ns.CharacterKey() return "Tailor" end
function ns.QueueBudgetedWork(_,work,done)
    local result=work()
    if done then done(result) end
end
local function unexpectedRefresh() error("viewport repair requested new provider data") end
ns.InvalidateProvider,ns.InvalidateProviders,ns.InvalidateAllProviders =
    unexpectedRefresh,unexpectedRefresh,unexpectedRefresh

local pane,scroll
local methods={}
local function noop() end
local meta={ __index=function(_,key)
    return methods[key] or (key:match("^[A-Z]") and noop)
end }
function CreateFrame(kind,name,parent)
    local w=setmetatable({parent=parent,kind=kind,shown=true,points={},scripts={},offset=0},meta)
    widgets[#widgets+1]=w
    if name=="EllesmereUIAdventureTrackerFrame" then pane=w end
    if kind=="ScrollFrame" then scroll=w end
    return w
end
function methods:CreateTexture() return CreateFrame("Region",nil,self) end
methods.CreateFontString,methods.CreateAnimationGroup,methods.CreateAnimation =
    methods.CreateTexture,methods.CreateTexture,methods.CreateTexture
function methods:SetScript(key,handler) self.scripts[key]=handler end
methods.HookScript=methods.SetScript
function methods:SetShown(value)
    if value==self.shown then return end
    self.shown=value
    local handler=self.scripts[value and "OnShow" or "OnHide"]
    if handler then handler(self) end
end
function methods:Show() self:SetShown(true) end
function methods:Hide() self:SetShown(false) end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function methods:SetPoint(...) self.points[#self.points+1]={...} end
function methods:ClearAllPoints() self.points={} end
function methods:GetNumPoints() return #self.points end
function methods:GetPoint(i) return unpack(self.points[i or 1] or {}) end
function methods:GetParent() return self.parent end
function methods:SetParent(p) self.parent=p end
function methods:GetFrameLevel() return 1 end
function methods:GetEffectiveScale() return 1 end
function methods:SetText(s) self.value=s end
function methods:SetSize(w,h) self.width,self.height=w,h end
function methods:SetHeight(h) self.height=h end
function methods:SetWidth(w) self.width=w end
function methods:GetHeight() return self.height or 0 end
function methods:GetWidth() return self.width or (self.parent and self.parent:GetWidth()) or 0 end
function methods:GetBottom() return self.bottom or 0 end
function methods:GetTop() return self:GetBottom()+self:GetHeight() end
function methods:SetScrollChild(child) self.child=child end
function methods:GetScrollChild() return self.child end
function methods:SetVerticalScroll(v) self.offset=v end
function methods:GetVerticalScroll() return self.offset end
function methods:GetVerticalScrollRange() return self.range or 0 end
function methods:UpdateScrollChildRect()
    self.measures=(self.measures or 0)+1
    self.range=math.max(0,(self.child and self.child:GetHeight() or 0)-self:GetHeight())
end

GameTooltip=CreateFrame("Frame")
UIParent=CreateFrame("Frame")
UIParent:SetSize(1920,1080)
assert(loadfile("Tracker.lua"))("Test",ns)
local meter=CreateFrame("Frame",nil,UIParent)
meter.bottom=500
pane:SetPoint("TOP",meter,"BOTTOM",0,0)
local child=scroll:GetScrollChild()
local content,toggle
for _,w in ipairs(widgets) do
    if w.parent==child and w.kind=="Frame" then content=w end
    if w.parent==pane and w.kind=="Button" and w.text then toggle=w end
end
local function recipes(n,label)
    local section={id="tailoring",title="Tailoring",rows={}}
    for i=1,n do section.rows[i]={key="recipe-"..i,label=label..i,detail="Silk"} end
    return section
end
local current=recipes(20,"Old ")
local character={id="character",title="Character",rows={{key="talents",label="Talents"}}}
function ns.BuildSnapshot()
    snapshots=snapshots+1
    return {sections={character,current},statuses={{key="buff",state="ready"}},activeStatusCount=1}
end
local function commit(n,label)
    local old=current
    current=recipes(n,label)
    ns.QueueProviderPresentation("professions",old,current)
end
local function checkList(n,label)
    assert(scroll:GetScrollChild()==child, "native scroll child detached")
    assert(content:IsVisible(), "list hidden below the buff strip")
    assert(content:GetNumPoints()>0 and scroll:GetNumPoints()>0, "missing list anchors")
    assert(scroll:GetHeight()>1 and child:GetHeight()==content:GetHeight(), "stale viewport dimensions")
    local limit=math.max(0,child:GetHeight()-scroll:GetHeight())
    assert(scroll:GetVerticalScrollRange()==limit and scroll:GetVerticalScroll()<=limit,"stale scroll range")
    local sections,rows=0,0
    for _,w in ipairs(widgets) do
        if w.parent==content and w:IsVisible() then
            if w.sectionID then sections=sections+1 end
            if w.data then
                rows=rows+1
                if rows>1 then assert(w.label.value==label..(rows-1),"wrong recipe") end
            end
        end
    end
    assert(sections==2 and rows==n+1,"missing sections or rows")
end

ns.RequestRender("login")
settle()
checkList(20,"Old ")
scroll.scripts.OnMouseWheel(scroll,-100)
local bottom=scroll:GetVerticalScroll()
assert(bottom>0 and bottom==scroll:GetVerticalScrollRange())
local height,viewport=pane:GetHeight(),scroll:GetHeight()
commit(9,"Learned ")
settle()
checkList(9,"Learned ")
assert(pane:GetHeight()==height and scroll:GetVerticalScrollRange()<bottom)
assert(scroll:GetVerticalScroll()==scroll:GetVerticalScrollRange())
print("PASS shorter trainer list clamps scroll without resizing the pane")

local count=snapshots
local measures=scroll.measures
commit(9,"Updated ")
settle()
checkList(9,"Updated ")
assert(snapshots==count,"same-shape provider change rebuilt the list")
assert(scroll.measures==measures,"healthy patch remeasured the scroll tree")

-- The pane is still expanded and all frames report visible. A stale scroll
-- from the longer list can put even the final row above the visible area.
commit(9,"Trained ")
scroll:SetVerticalScroll(bottom)
assert(bottom>child:GetHeight())
settle()
checkList(9,"Trained ")
assert(scroll:GetVerticalScroll()==scroll:GetVerticalScrollRange())
assert(pane:GetHeight()==height and snapshots==count)
print("PASS an expanded pane recovers from an offscreen list without rebuilding")

commit(8,"New ")
local expectedHeight=content:GetHeight()
content:ClearAllPoints()
content:SetHeight(1)
scroll:SetScrollChild(nil)
child:Hide()
scroll:SetHeight(1)
scroll:SetVerticalScroll(bottom)
settle()
checkList(8,"New ")
assert(content:GetHeight()==expectedHeight,"lost committed list height")
assert(scroll:GetHeight()==viewport and pane:GetHeight()==height)
print("PASS detached child, hidden list and stale offset recovered after refresh")

count=snapshots
commit(8,"Changed ")
content:Hide()
scroll:Hide()
settle()
checkList(8,"Changed ")
assert(snapshots==count,"viewport repair rebuilt the list")
print("PASS provider patch repairs list visibility without rebuilding")

scroll.scripts.OnMouseWheel(scroll,-100)
local saved=scroll:GetVerticalScroll()
-- A pending repair must honor a newer collapse, even when a provider commit
-- and the click land in the same frame.
commit(8,"Changed ")
toggle.scripts.OnClick(toggle)
settle()
assert(settings.collapsed and not content:IsVisible() and pane:IsVisible())
toggle.scripts.OnClick(toggle)
settle()
checkList(8,"Changed ")
assert(saved>0 and scroll:GetVerticalScroll()==saved)
assert(snapshots==count+2,"unexpected extra render")
print("PASS manual collapse and expansion retain scroll position")

-- The anchor can finish moving after a layout callback has already fired
-- inside a budgeted render. No second anchor notification is guaranteed.
count=snapshots
local interrupted=false
function ns.YieldForBudget()
    if interrupted then return end
    interrupted=true
    ns.RequestPaneLayout()
    nextFrame()
end
ns.RequestRender("trainer update")
ns.YieldForBudget=nil
assert(interrupted and pane:GetHeight()==height)
meter.bottom=190
settle()
checkList(8,"Changed ")
assert(pane:GetHeight()==190 and scroll:GetHeight()==viewport-(height-190),"missed moving anchor")
assert(snapshots==count+1,"anchor adjustment rebuilt the list")
print("PASS layout during a render tracks the settled anchor without another render")

-- A patch that paused while checking the old rows must not write its labels
-- into widgets already reused by a newer snapshot.
local replaced=false
function ns.YieldForBudget()
    if replaced then return end
    replaced=true
    current=recipes(8,"Latest ")
    ns.RequestRender("new snapshot")
end
commit(8,"Outdated ")
ns.YieldForBudget=nil
settle()
assert(replaced)
checkList(8,"Latest ")
print("PASS an older update cannot overwrite a newer render")

local output
local originalPrint=print
print=function(message) output=message end
ns.PrintTrackerLayoutDiagnostics()
print=originalPrint
assert(output:find("expanded, 2 sections, 9 rows",1,true) and output:find("scroll",1,true))
print("PASS diagnostics report the current list and scroll state")

-- A short level range leaves room for the zone name. Reusing that widget
-- for a standard right-aligned value restores the regular allocation.
function methods:GetUnboundedStringWidth() return 46.5 end
local summary={key="zone-quests-summary-10",label="+ 3 Duskwood quests available",
    detail="Total rewards: 450 XP",rightText="lvl 18–30",fitRightText=true}
current={id="zone-quests",title="Quest Progress",rows={summary}}
ns.RequestRender("zone levels")
settle()
local zoneRow
for _,w in ipairs(widgets) do if w.data==summary then zoneRow=w end end
assert(zoneRow and zoneRow.rightText.value=="lvl 18–30" and zoneRow.rightText:GetWidth()==50)
local labelWidth=zoneRow.label:GetWidth()
summary.fitRightText=nil
ns.RequestRender("standard right text")
settle()
assert(zoneRow.rightText:GetWidth()>50 and zoneRow.label:GetWidth()<labelWidth)
print("PASS level ranges use measured text width without changing other row layouts")
