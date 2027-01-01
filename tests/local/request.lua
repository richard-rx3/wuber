-- SPDX-License-Identifier: GPL-3.0-only
-- One Request button for the whole page. It must stay put, name one driver and
-- whisper only that driver. Runs under tests/harness.lua. Never contacts WoW or players.
local path=arg[0]
arg[0]="tests/run.lua"
local H=dofile("tests/harness.lua")
dofile("tests/local/helpers.lua")(H)
arg[0]=path
local room="WuberRX3PvE"
local function prepare(env)
    env.registered=0
    env.RegisterStateDriver=function(b,key,rule)
        assert(key=="visibility" and rule=="[combat] hide; show")
        env.registered=env.registered+1
        b:Show()
    end
    env.UnregisterStateDriver=function(_,key) assert(key=="visibility") end
end
local function check(w)
    assert(#w.errors==0,table.concat(w.errors,"\n"))
    assert(#w.violations==0,table.concat(w.violations,"\n"))
    assert(#w.blocked==0 and #w.invites==0 and #w.summons==0 and w.casts==0 and w.trades==0)
    assert(#(w.chatPosts or {})==0)
end
local function click(c,id)
    local b=assert(c.W.UI.controls[id],id.." on "..tostring(c.W.UI.tab))
    assert(c:clickOn(b)==b,id)
    check(c.world)
    return b
end
local function searching()
    local w=H.NewWorld({frameStep=.05})
    local r=w:addClient("Emil Rider",{class="ROGUE",prepare=prepare,spot="Ratchet",faction="Horde"})
    for _,name in ipairs({"Ash Ember","Mira Dusk"}) do w:addBot(name,{class="WARLOCK",faction="Horde"}) end
    w:advance(4)
    r.env.JoinChannelByName(room)
    w:advance(1)
    r:slash("/wuber network Ratchet")
    click(r,"findLive")
    w:advance(.2)
    local query=assert(w.addonLog[1]).text
    local function reply(name,queue,minutes)
        r:fire("CHAT_MSG_ADDON","RX3PV460",query..":"..queue..":"..minutes,"WHISPER",name)
    end
    return w,r,reply
end
local function request(r) return r.W.UI.controls.request1 end
-- Your request opens after a click. The drivers are still behind it.
local function back(r)
    assert(r.W.view.asked and not request(r),"Request stayed up behind Your request")
    click(r,"askBack")
    assert(not r.W.view.asked and r.W.UI.tab=="Board")
end
local function target(r) local b=request(r) return b and b:GetAttribute("macrotext1") end
local function place(b) local q=H.rect(b) return ("%.3f %.3f %.3f %.3f"):format(q.l,q.b,q.w,q.h) end
local line="Hi, still summoning to Ratchet?"

-- 1. A redraw never hides the button, so a slow press is never lost.
do
    local w,r,reply=searching()
    reply("Ash Ember",0,3)
    w:advance(1)
    local b=assert(request(r))
    local hides,shown,at=0,r.env.registered,place(b)
    local hide=b.Hide
    b.Hide=function(self) hides=hides+1 return hide(self) end
    w:advance(6)
    b.Hide=nil
    assert(hides==0,"Request was hidden "..hides.." times while the seconds ticked")
    assert(request(r)==b and place(b)==at and r.env.registered==shown)
    reply("Mira Dusk",1,4) -- the page redraws with a second row during the press
    local q=H.rect(b)
    assert(r:hold(q.l+q.w/2,q.b+q.h/2,2,"LeftButton",function()
        assert(request(r)==b and place(b)==at and #r.W.Board.State().rows==2)
        assert(#w.whispers==0 and #w.macros==0,"Request fired before release")
    end)==b)
    assert(#w.macros==1 and #w.whispers==1 and w.whispers[1].to=="Ash Ember" and w.whispers[1].text==line)
    check(w)
end

-- 2. Later replies never change the pick. A tap does, without moving the button.
do
    local w,r,reply=searching()
    reply("Ash Ember",2,3)
    w:advance(1)
    local b=assert(request(r))
    local at=place(b)
    assert(target(r)=="/w Ash-Ember "..line and b.sub:GetText()=="Ash Ember, about 9 min")
    reply("Mira Dusk",0,3)
    w:advance(1)
    assert(request(r)==b and target(r)=="/w Ash-Ember "..line,"A reply stole the pick")
    click(r,"row2")
    assert(request(r)==b and place(b)==at)
    assert(target(r)=="/w Mira-Dusk "..line and b.sub:GetText()=="Mira Dusk, about 3 min")
    click(r,"request1")
    assert(#w.macros==1 and #w.whispers==1 and w.whispers[1].to=="Mira Dusk" and w.whispers[1].text==line)
    assert(not request(r) and not b:GetAttribute("macrotext1") and not b:IsVisible())
    back(r)
    -- 5s for anyone, 30s for the same driver. The button comes back in place.
    w:advance(4)
    assert(not request(r))
    w:advance(1.5)
    assert(not request(r),"The same driver needs 30s")
    click(r,"row1")
    assert(request(r)==b and place(b)==at and target(r)=="/w Ash-Ember "..line)
    check(w)
end

-- 3. A new name under the pointer waits .65s before it can be whispered.
do
    local w,r,reply=searching()
    reply("Ash Ember",0,3)
    w:advance(.3)
    assert(r.W.Board.State().pick and not request(r),"Request opened too soon")
    w:advance(.7)
    assert(request(r))
    reply("Mira Dusk",0,3)
    w:advance(.3)
    click(r,"ignore")
    assert(r.W.Board.State().pick.name=="Mira-Dusk" and not request(r))
    click(r,"ignore") -- the second half of a double-click
    assert(r.W.Board.State().found==1 and r.W.Board.State().pick.name=="Mira-Dusk")
    w:advance(1)
    assert(target(r)=="/w Mira-Dusk "..line)
    click(r,"ignore")
    w:advance(1)
    assert(not r.W.Board.State().pick and not request(r) and #w.whispers==0)
    check(w)
end

-- 4. Expiry, combat, closing and a page that fails to draw all leave nothing to click.
do
    local w,r,reply=searching()
    reply("Ash Ember",0,3)
    w:advance(1)
    local b=assert(request(r))
    w:advance(43)
    local q=H.rect(b)
    assert(r:hold(q.l+q.w/2,q.b+q.h/2,2)==b)
    assert(#w.macros==0 and #w.whispers==0,"A hold released after expiry sent a whisper")
    assert(not request(r) and not b:GetAttribute("macrotext1") and not b:IsVisible())
    check(w)
end
do
    local w,r,reply=searching()
    reply("Ash Ember",0,3)
    w:advance(1)
    local b=assert(request(r))
    w:enterCombat(r)
    w:leaveCombat(r)
    w:advance(1)
    assert(not request(r) and not b:GetAttribute("macrotext1") and #w.whispers==0)
    check(w)
end
do
    local w,r,reply=searching()
    reply("Ash Ember",0,3)
    w:advance(1)
    local b=assert(request(r))
    r.W.Request.Hold() -- the redraw started and the page never bound it again
    r:click(b)
    assert(#w.macros==0 and #w.whispers==0 and not b:IsVisible(),"An unproven button sent a whisper")
    check(w)
end

-- 5. Long names lose whole letters. The minutes stay.
for _,name in ipairs({"Wwwwwwwwwwwwwwww Mmmmmmmmmmmmmmmm",("\197\181"):rep(16).." "..("\197\181"):rep(16)}) do
    local w,r,reply=searching()
    reply(name,9,10)
    w:advance(1)
    local words=assert(request(r)).sub:GetText()
    local cut=assert(words:match("^(.-)\226\128\166, about 100 min$"),words)
    assert(#cut>8 and name:sub(1,#cut)==cut and not name:sub(#cut+1,#cut+1):find("[\128-\191]"),"Cut through a letter: "..words)
    check(w)
end
-- A redraw that stops after binding never arms a partial or unnamed button.
do
    local w,r,reply=searching()
    reply("Ash Ember",0,3)
    reply("Mira Dusk",1,4)
    w:advance(1)
    local b,ui=assert(request(r)),r.W.UI
    local shorten=ui.Shorten
    ui.Shorten=function(t,...)
        if t==b.sub then error("interrupted label") end
        return shorten(t,...)
    end
    local ok,reason=pcall(r.W.Board.Pick,r.W.Board.State().rows[2])
    ui.Shorten=shorten
    assert(not ok and tostring(reason):find("interrupted label",1,true))
    if b:IsVisible() then r:click(b) end
    assert(#w.macros==0 and #w.whispers==0,"An incomplete redraw armed Request")
    ui.Draw()
    assert(target(r)=="/w Mira-Dusk "..line)
    click(r,"request1")
    assert(#w.whispers==1 and w.whispers[1].to=="Mira Dusk")
    check(w)
end

-- Re-selecting the automatic pick must not shorten its guard.
do
    local w,r,reply=searching()
    reply("Ash Ember",0,3)
    reply("Mira Dusk",1,4)
    w:advance(.3)
    click(r,"row1")
    assert(not request(r),"Tapping the current row bypassed the guard")
    click(r,"ignore")
    assert(r.W.Board.State().found==2 and #w.whispers==0)
    w:advance(.7)
    assert(target(r)=="/w Ash-Ember "..line)
    click(r,"ignore")
    click(r,"row2")
    click(r,"ignore")
    assert(not request(r) and r.W.Board.State().found==1)
    w:advance(1)
    assert(target(r)=="/w Mira-Dusk "..line)
    check(w)
end

-- If a client rejects the secure control, the mode and instructions must
-- agree with the actual Draft button. A later tick cannot switch it to send.
for _,failure in ipairs({"error","false"}) do
    local w,r,reply=searching()
    local register=r.env.RegisterStateDriver
    r.env.RegisterStateDriver=function()
        if failure=="error" then error("state driver unavailable") end
        return false
    end
    reply("Ash Ember",0,3)
    w:advance(1)
    local ui=r.W.UI
    assert(request(r) and not request(r):IsProtected())
    assert(ui.controls.mode.caption:GetText()=="Draft" and ui.last:find("Enter",1,true),
        "One-click instructions shown for a draft")
    r.env.RegisterStateDriver=register
    w:advance(1)
    assert(r.W.Board.State().draft and not request(r):IsProtected() and not target(r))
    click(r,"request1")
    assert(r.chatBox=="/w Ash-Ember "..line and #w.macros==0 and #w.whispers==0)
    check(w)
end
print("PASS one Request button: stays put, follows the pick, waits .65s, keeps every cooldown and fails closed")
