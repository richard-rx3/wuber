-- SPDX-License-Identifier: GPL-3.0-only
-- Motion may only paint. Nothing runs at rest or while hidden, Motion off is
-- still from the first frame, and no button or Request ever moves with it.
local path=arg[0]
arg[0]="tests/run.lua"
local H=dofile("tests/harness.lua")
dofile("tests/local/helpers.lua")(H)
arg[0]=path
local function prepare(env)
    env.RegisterStateDriver=function(b) b:Show() end
    env.UnregisterStateDriver=function() end
end
local function open(layout)
    local w=H.NewWorld({frameStep=.02})
    local r=w:addClient("Emil Rider",{class="WARLOCK",prepare=prepare,spot="Ratchet",faction="Horde",shards=9})
    r.W.db.layout=layout
    for _,name in ipairs({"Ash Ember","Mira Dusk"}) do w:addBot(name,{class="WARLOCK",faction="Horde"}) end
    w:advance(4)
    r.env.JoinChannelByName("WuberRX3PvE")
    w:advance(1)
    r.W.view.place=r.W.Travel.Find("Ratchet")
    return w,r
end
local function click(r,id)
    local b=assert(r.W.UI.controls[id],id.." on "..tostring(r.W.UI.sheet or r.W.UI.tab))
    assert(r:clickOn(b)==b,id)
    assert(#r.world.errors==0,table.concat(r.world.errors,"\n"))
    return b
end
local function near(a,b,eps) return math.abs(a-b)<(eps or 1e-6) end

-- 1. The spring. Values from the design's own run, and a turn half way.
do
    local w,r=open("phone")
    local M=r.W.Motion
    local got
    M.Bind("probe",0,"slide",function(v) got=v end)
    assert(got==0 and not M.Active(),"A new spring must start at its target")
    M.To("probe",100,"slide")
    assert(M.Active())
    local start=w.time
    -- Same closed form, worked out here on its own.
    local function expected(t)
        local sp,z=24,.78
        local wd=sp*math.sqrt(1-z*z)
        return 100+math.exp(-z*sp*t)*(-100*math.cos(wd*t)-100*z*sp/wd*math.sin(wd*t))
    end
    w:advance(.06)
    assert(near(got,expected(w.time-start),1e-6),"Spring left its path")
    local there=got
    M.To("probe",0,"slide") -- turn round half way
    assert(near(M.Value("probe"),there,1e-6),"A turn must start from where it is")
    w:advance(.02)
    assert(got>there*.7,"A turn must not jump")
    w:advance(1)
    assert(got==0 and not M.Active(),"Motion ran on after everything rested")
    -- A slow frame lands on the same path.
    M.Bind("slow",0,"pop",function(v) got=v end)
    M.To("slow",1,"pop")
    w.frameStep=.5
    w:advance(.5)
    w.frameStep=.02
    w:advance(.02)
    assert(near(got,1,.01))
end

-- 2. Every page comes to rest, and nothing runs while Wuber is hidden.
for _,layout in ipairs({"phone","window"}) do
    local w,r=open(layout)
    local U,M=r.W.UI,r.W.Motion
    local function rest(name) w:advance(1.2) assert(not M.Active(),layout.." "..name.." never rests") end
    r:slash("/wuber")
    rest("Home")
    for _,id in ipairs({"Trips","Drive","Eats"}) do click(r,id) rest(id) end
    click(r,"mage") click(r,"waterMore") rest("order")
    click(r,"Studio") rest("Studio")
    click(r,"tab-looks") rest("Layout")
    click(r,"Ride")
    if U.sheet then click(r,"Ride") end
    r:slash("/wuber")
    r:slash("/wuber")
    w:advance(.5)
    click(r,"findLive")
    w:advance(.3)
    assert(M.Active(),"The seal turns while drivers can answer")
    r:fire("CHAT_MSG_ADDON","RX3PV460",w.addonLog[1].text..":2:3","WHISPER","Ash Ember")
    w:advance(10.5)
    rest("Live drivers")
    click(r,"close")
    assert(not M.Active() and not U.clock:IsVisible(),"Something still runs while hidden")
    r:slash("/wuber")
    click(r,"Drive")
    w:enterCombat(r)
    assert(not M.Active() and not U.Visible(),"Combat must stop motion")
    w:leaveCombat(r)
    assert(#w.errors==0,table.concat(w.errors,"\n"))
end

-- 3. Motion off, and Quiet mode: the end state at once, and never a frame more.
for _,how in ipairs({"motion","quiet"}) do
    local w,r=open("phone")
    local U,M=r.W.UI,r.W.Motion
    if how=="motion" then r.W.db.theme.motion="off" else r.W.db.quiet=true end
    r:slash("/wuber")
    for _,id in ipairs({"Trips","Drive","queueMore","confirmReady","Eats","mage","foodMore","Ride","findLive"}) do
        click(r,id)
        assert(not M.Active(),how.." off still moved after "..id)
    end
    r:fire("CHAT_MSG_ADDON","RX3PV460",w.addonLog[1].text..":2:3","WHISPER","Ash Ember")
    w:advance(1)
    assert(not M.Active() and U.controls.request1)
    w:advance(3.5)
    assert(#r:findText("6s for more replies")==1,"Countdowns must go on without motion")
end

-- 4. A page change slides paint only. Click areas and Request stay put.
do
    local w,r=open("phone")
    local U=r.W.UI
    local function box(b) local q=H.rect(b) return ("%.3f %.3f %.3f %.3f"):format(q.l,q.b,q.w,q.h) end
    r:slash("/wuber")
    w:advance(1)
    click(r,"Drive")
    local first={}
    for id,b in pairs(U.controls) do first[id]=box(b) end
    w:advance(.04)
    local slid=H.rect(U.page.f)
    -- An edit box goes along with the page it is painted on. Everything you click stays.
    for id,b in pairs(U.controls) do
        if U.fields[id]==b then assert(box(b)~=first[id] and math.abs(H.rect(b).l-H.rect(U.page.f).l-b.x*b:GetEffectiveScale())<.01)
        else assert(box(b)==first[id],id.." moved with the page") end
    end
    -- So do the title-bar icons, the tabs and the hint line.
    local bar=H.rect(U.bar.f).l
    assert(U.controls.Studio.view:GetParent()==U.bar.f and U.controls.Ride.view:GetParent()==U.bar.f)
    w:advance(1)
    assert(math.abs(H.rect(U.page.f).l-slid.l)>1,"The page never slid")
    assert(H.rect(U.bar.f).l==bar,"The title bar or the tabs slid")
    for id,b in pairs(U.controls) do
        if U.fields[id]~=b then assert(box(b)==first[id],id.." moved with the page") end
    end
    -- Press: the face drops, the button under it does not.
    local b=U.controls.online
    local at,face=box(b),H.rect(b.face).b
    local q=H.rect(b)
    r:hold(q.l+q.w/2,q.b+q.h/2,.3,"LeftButton",function() assert(box(b)==at) end)
    click(r,"Ride")
    click(r,"findLive")
    r:fire("CHAT_MSG_ADDON","RX3PV460",w.addonLog[1].text..":2:3","WHISPER","Ash Ember")
    w:advance(1)
    local request=assert(U.controls.request1)
    at=box(request)
    local moved=0
    for _,name in ipairs({"SetPoint","SetScale","SetAlpha","Hide","SetSize"}) do
        local real=request[name]
        request[name]=function(...) moved=moved+1 return real(...) end
    end
    r:fire("CHAT_MSG_ADDON","RX3PV460",w.addonLog[1].text..":0:3","WHISPER","Mira Dusk")
    w:advance(1)
    click(r,"row2")
    w:advance(1)
    assert(moved==0 and box(request)==at and U.controls.request1==request,"Request was moved, faded or hidden "..moved.." times")
    assert(#w.errors==0 and face)
end
print("PASS springs, rest, hidden and combat stops, Motion off, Quiet mode and fixed click areas")
