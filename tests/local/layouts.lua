-- SPDX-License-Identifier: GPL-3.0-only
-- Phone and Window draw the same state. A switch keeps the search, the shift,
-- the clocks, the cooldowns, the typed words and the focus, and sends nothing.
local path=arg[0]
arg[0]="tests/run.lua"
local H=dofile("tests/harness.lua")
dofile("tests/local/helpers.lua")(H,"ask")
arg[0]=path
local function prepare(env)
    env.RegisterStateDriver=function(b) b:Show() end
    env.UnregisterStateDriver=function() end
end
local function world(class)
    local w=H.NewWorld({frameStep=.05})
    local r=w:addClient("Emil Rider",{class=class or "ROGUE",prepare=prepare,spot="Ratchet",faction="Horde",shards=9})
    for _,name in ipairs({"Ash Ember","Mira Dusk","Osric Vane","Tam Hollow","Ivy Thorne"}) do w:addBot(name,{class="WARLOCK",faction="Horde"}) end
    w:advance(4)
    r.env.JoinChannelByName("WuberRX3PvE")
    w:advance(1)
    return w,r
end
local function clean(w)
    assert(#w.errors==0,table.concat(w.errors,"\n"))
    assert(#w.violations==0 and #w.blocked==0 and #w.invites==0 and #w.summons==0 and #(w.chatPosts or {})==0)
end
local function click(r,id)
    local b=assert(r.W.UI.controls[id],id.." on "..tostring(r.W.UI.sheet or r.W.UI.tab))
    assert(r:clickOn(b)==b,id)
    clean(r.world)
    return b
end

-- 1. First use asks once, then never again. A reload remembers.
do
    local w,r=world()
    local W=r.W
    assert(W.db.layout==nil)
    r:slash("/wuber")
    assert(W.UI.view=="First" and W.UI.controls["pick-phone"] and not W.UI.controls.findLive and not W.UI.controls.Ride)
    r:slash("/wuber close")
    r:slash("/wuber")
    assert(W.UI.view=="First","Closing isn't an answer")
    click(r,"pick-window")
    assert(W.db.layout=="window" and W.UI.tab=="Home" and W.UI.controls.findLive)
    assert(W.UI.frame:GetWidth()==510 and W.UI.frame:GetHeight()==570)
    r=w:reload(r,{savedAfterFiles=true,simple=true})
    W=r.W
    assert(W.db.layout=="window")
    r:slash("/wuber")
    assert(W.UI.controls.findLive and W.UI.frame:GetWidth()==510,"The layout was forgotten")
    r:slash("/wuber layout")
    assert(W.db.layout=="phone" and W.UI.frame:GetWidth()==376)
    r:slash("/wuber layout window")
    assert(W.db.layout=="window")
    r:slash("/wuber layout window")
    assert(W.db.layout=="window")
    clean(w)
end
-- A damaged value asks again instead of breaking.
do
    local w,r=world()
    r.W.db.layout="sideways"
    r=w:reload(r,{savedAfterFiles=true,simple=true})
    assert(r.W.db.layout==nil)
end

-- 2. Mid-search. Same start, same drivers, same pick, same cooldown, nothing sent.
do
    local w,r=world()
    local W=r.W
    local U,B=W.UI,W.Board
    W.db.layout="phone"
    r:slash("/wuber network Ratchet")
    click(r,"findLive")
    w:advance(.3)
    local query=w.addonLog[1].text
    for i,name in ipairs({"Ash Ember","Mira Dusk","Osric Vane","Tam Hollow","Ivy Thorne"}) do
        r:fire("CHAT_MSG_ADDON","RX3PV460",query..":"..i..":2","WHISPER",name)
    end
    w:advance(1)
    click(r,"more")
    click(r,"row1")
    local was=B.State()
    assert(was.pick.name=="Ivy-Thorne" and was.page==2 and #was.rows==1)
    local sent,wait=#w.addonLog,was.remaining
    for i=1,5 do
        click(r,"layout")
        local now=B.State()
        assert(U.Square()==(i%2==1))
        assert(now.sent==was.sent and now.pick==was.pick and now.found==5 and now.remaining==wait)
        assert(#w.addonLog==sent and #w.whispers==0 and #w.macros==0)
        assert(#now.rows==(U.Square() and 5 or i%2==0 and #now.rows) and now.page<=now.pages)
    end
    assert(W.Services.Route()==B.State().place)
    -- The window has a Request on every row, each for its own driver.
    w:advance(1)
    for i=1,5 do
        local b=assert(U.controls["request"..i],"No Request on row "..i)
        assert(b:IsProtected() and b:GetAttribute("macrotext1"):find("/w "..B.State().rows[i].name.." ",1,true)==1)
    end
    assert(not U.controls.request6)
    click(r,"request3")
    assert(#w.whispers==1 and w.whispers[1].to=="Osric Vane" and B.Ask().name=="Osric-Vane")
    -- Your request and its clock come along too, and the cooldown still holds.
    local at=B.Ask().at
    click(r,"layout")
    assert(W.view.asked and B.Ask().at==at and B.Ask().seen)
    click(r,"askBack")
    assert(not U.controls.request1 and #w.whispers==1)
    click(r,"layout")
    for i=1,5 do assert(not U.controls["request"..i],"A switch opened Request early") end
    clean(w)
end

-- 3. Mid-shift. The same shift, line, riders and clock.
do
    local w,r=world("WARLOCK")
    local W=r.W
    local U,B,S=W.UI,W.Board,W.Services
    W.db.layout="window"
    r:slash("/wuber duty Ratchet")
    click(r,"queueMore") click(r,"confirmReady") click(r,"online")
    w:advance(40)
    local started=B.Setup().started
    for i=1,3 do
        click(r,"layout")
        assert(B.OnDuty() and B.Setup().started==started and B.Setup().queue==1 and S.Listening())
    end
    assert(not B.Ended() and #w.addonLog==0)
    clean(w)
end

-- 4. Typed words, focus and cursor survive. So does the page you are on.
do
    local w,r=world()
    local W=r.W
    local U=W.UI
    W.db.layout="phone"
    r:slash("/wuber")
    local box=U.controls.place
    r:type(box,"Scarlet Mon",false)
    box:SetFocus()
    click(r,"layout")
    local now=U.controls.place
    assert(now==box and now:GetText()=="Scarlet Mon" and now:HasFocus(),"Typing was lost in the switch")
    w:advance(1)
    assert(now:GetText()=="Scarlet Mon" and W.view.place.name~="Scarlet Monastery")
    click(r,"findLive") -- one place fits, so Find uses it and says where
    assert(W.Board.State().place.name=="Scarlet Monastery")
    click(r,"Studio") click(r,"tab-colours")
    r:type(U.controls.accent,"12ab",false)
    click(r,"layout")
    assert(U.sheet=="Studio" and U.controls.accent:GetText()=="12ab")
    clean(w)
end

-- 5. No switch in combat.
do
    local w,r=world()
    r.W.db.layout="phone"
    r:slash("/wuber")
    r.player.combat=true
    r.W.UI.SetLayout("window")
    assert(r.W.db.layout=="phone")
end
print("PASS first use, reload, mid-search and mid-shift switches, six window Requests, typed words and combat")
