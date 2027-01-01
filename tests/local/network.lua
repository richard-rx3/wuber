-- SPDX-License-Identifier: GPL-3.0-only
-- Integration checks under tests/harness.lua. Never contact WoW or players.
local path=arg[0]
arg[0]="tests/run.lua"
local H=dofile("tests/harness.lua")
dofile("tests/local/helpers.lua")(H)
arg[0]=path
local room="WuberRX3PvE"
local rider,driver="Emil Rider","Ash Ember"
local function check(w)
    assert(#w.errors==0,table.concat(w.errors,"\n"))
    assert(#w.violations==0,table.concat(w.violations,"\n"))
    assert(#w.blocked==0 and #w.invites==0 and #w.summons==0 and w.casts==0 and w.trades==0)
    assert(#(w.chatPosts or {})==0 and (w.tradeOpens or 0)==0)
    for _,c in ipairs(w.clients) do
        assert(not c.player.group and c.player.money==12345 and #c.W.journal==0)
    end
end
local function click(c,id)
    local b=assert(c.W.UI.controls[id],id.." on "..tostring(c.W.UI.tab))
    assert(c:clickOn(b)==b,id)
    check(c.world)
    return b
end
local function secure(env)
    env.RegisterStateDriver=function(b,key,rule)
        assert(key=="visibility" and rule=="[combat] hide; show")
        b:Show()
    end
    env.UnregisterStateDriver=function(_,key) assert(key=="visibility") end
end
local function pair(format)
    local w=H.NewWorld({frameStep=.1,senderFormat=format})
    local r=w:addClient(rider,{class="ROGUE",prepare=secure,spot="Ratchet",faction="Horde",money=12345})
    local d=w:addClient(driver,{class="WARLOCK",prepare=secure,spot="Ratchet",shards=8,faction="Horde",money=12345})
    w:advance(4)
    d:slash("/wuber duty Ratchet")
    assert(not d.joinCalls and not next(d.prefixes))
    click(d,"joinBoard")
    click(d,"joinBoard")
    w:advance(1)
    assert(d.joinCalls==1 and d.W.Wire.Status() and not d.W.UI.controls.joinBoard)
    assert(not next(d.prefixes) and #w.addonLog==0)
    click(d,"online")
    assert(not d.W.Board.OnDuty() and not d.W.Services.Listening())
    click(d,"queueMore")
    click(d,"queueMore")
    click(d,"paceMore")
    click(d,"confirmReady")
    click(d,"online")
    assert(d.W.Board.OnDuty() and d.W.Services.Listening())
    -- A later joiner must be able to find an already waiting driver.
    w:advance(3)
    r.env.JoinChannelByName(room)
    w:advance(1)
    r:slash("/wuber network Ratchet")
    assert(#w.addonLog==0 and #w.whispers==0)
    check(w)
    return w,r,d
end
local function search(w,r,expected)
    local n=#w.addonLog
    click(r,"findLive")
    w:advance(1.6) -- the reply, then the .65s in which Request stays shut
    check(w)
    local state=r.W.Board.State()
    assert(#state.rows==expected and #w.addonLog==n+1+expected,"Unexpected discovery result")
    local query=w.addonLog[n+1]
    assert(query.chatType=="CHANNEL" and query.channel==room and query.text:match("^%d+:%d+$"))
    if expected==1 then
        local reply=w.addonLog[n+2]
        assert(reply.from==driver and reply.chatType=="WHISPER")
        local row=state.rows[1]
        assert(row.name=="Ash-Ember" and row.place.name=="Ratchet")
        assert(reply.text==query.text..":"..row.queue..":"..row.minutes)
        return row
    end
end
local function idle(c)
    assert(not c.W.Board.Active() and not c.W.Services.Route() and not c.W.Services.Listening())
    assert(not c.W.UI.controls.request1 and not c.W.UI.controls.accept1)
    for _,f in ipairs(c.frames) do
        assert(not f:IsEventRegistered("CHAT_MSG_ADDON") and not f:IsEventRegistered("CHAT_MSG_WHISPER"))
    end
end
local function snapshot(tbl)
    if type(tbl)~="table" then return tostring(tbl) end
    local items={}
    for k,v in pairs(tbl) do items[#items+1]=tostring(k)..snapshot(v) end
    table.sort(items)
    return table.concat(items,"|")
end
local function booking(format)
    local w,r,d=pair(format)
    local a,b=snapshot(r.env.WuberDB),snapshot(d.env.WuberDB)
    local row=search(w,r,1)
    assert(row.queue==2 and row.minutes==3 and row.eta==9)
    click(r,"findLive")
    assert(#w.addonLog==2 and #w.whispers==0)
    local line="Hi, still summoning to Ratchet?"
    local expected="/w Ash-Ember "..line
    d:fire("CHAT_MSG_WHISPER",line,"Other Player")
    assert(#d.W.Services.Inbox(w.time)==0)
    local control=click(r,"request1")
    assert(not control:GetAttribute("macrotext1") and not r.W.UI.controls.request1)
    local ask=assert(r.W.Board.Ask())
    assert(r.W.view.asked and ask.name=="Ash-Ember" and ask.eta==9 and ask.seen,"Your own whisper was not ticked")
    w:advance(.7)
    assert(#w.whispers==1 and #w.macros==1 and w.whispers[1].text==line and w.whispers[1].to==driver)
    assert(d.W.UI.controls.accept1)
    click(d,"accept1")
    assert(d.chatBox and d.chatBox:match("^/w Emil%-Rider ") and #w.whispers==1)
    d.chatBox=nil -- player discards the draft with Escape
    assert(not d.W.Services.Inbox(w.time)[1].replied)
    click(d,"accept1")
    assert(d:enter())
    w:advance(.6)
    assert(d.W.Services.Inbox(w.time)[1].replied and #w.whispers==2 and w.whispers[2].to==rider)
    click(d,"queueLess")
    assert(d.W.Services.Inbox(w.time)[1].replied and d.W.Board.Setup().queue==1)
    click(d,"accept1") -- the answered rider joins the line
    assert(d.W.Board.Setup().queue==2 and not d.W.UI.controls.accept1)
    click(d,"paceMore")
    assert(d.W.Services.Inbox(w.time)[1].replied and d.W.Board.Setup().minutes==4)
    click(d,"dismiss1")
    click(r,"askBack")
    click(r,"boardStop")
    idle(r)
    w:advance(12)
    r:slash("/wuber network Ratchet")
    search(w,r,1)
    assert(not r.W.UI.controls.request1,"Cooldown lost across views")
    w:advance(18)
    click(r,"mode")
    click(r,"request1")
    assert(r.chatBox==expected and #w.whispers==2)
    r.chatBox=nil
    assert(r.W.Board.Ask().draft and not r.W.Board.Ask().seen,"A draft thrown away counted as sent")
    click(r,"close")
    click(d,"endShift")
    local ended=d.W.Board.Ended()
    assert(ended.why=="stop" and ended.asked==1 and ended.answered==1 and ended.open==0)
    idle(d)
    idle(r)
    assert(snapshot(r.env.WuberDB)==a and snapshot(d.env.WuberDB)==b)
    check(w)
end
booking("space")
booking("hyphen")

do
    local w,r,d=pair("space")
    local row=search(w,r,1)
    local first=w.addonLog[1].text
    local function inject(name,payload)
        r:fire("CHAT_MSG_ADDON","RX3PV460",payload,"WHISPER",name)
    end
    for _,suffix in ipairs({":0:0",":5:11",":10:3",":01:3",":1:4:1",":1:5x",":1:2\n"}) do
        inject("Other Player",first..suffix)
    end
    for _,who in ipairs({driver,rider,"Ab /test",H.SECRET}) do inject(who,first..":0:1") end
    inject("Other Player","12345:999:0:1")
    assert(#r.W.Board.State().rows==1 and row.eta==9)
    w:advance(12)
    inject("Late Reply",first..":1:2")
    assert(#r.W.Board.State().rows==1)
    click(d,"duty2")
    search(w,r,0)
    inject(driver,first..":0:1")
    assert(not r.W.UI.controls.request1 and #r.W.Board.State().rows==0)
    w:advance(12)
    click(d,"duty1")
    click(d,"duty4")
    search(w,r,0)
    w:advance(12)
    click(d,"duty1")
    click(d,"queueLess")
    assert(search(w,r,1).eta==6)
    local button=assert(r.W.UI.controls.request1)
    w:advance(46)
    assert(#r.W.Board.State().rows==0 and not r.W.UI.controls.request1)
    assert(#r:findText("These waits are old now")==1)
    assert(not button:IsVisible() and not button:GetAttribute("macrotext1"))
    assert(#w.whispers==0 and #w.addonLog==6,"Unexpected background sends")
    d.player.shards=0
    w:advance(1)
    idle(d)
    search(w,r,0)
    r.env.LeaveChannelByName(room)
    w:advance(1)
    assert(not r.W.Board.State().searched and not r.W.Services.Route())
    check(w)
end
do
    local w,r,d=pair("space")
    search(w,r,1)
    w:enterCombat(r)
    w:leaveCombat(r)
    idle(r)
    d:fire("ZONE_CHANGED_NEW_AREA")
    idle(d)
    assert(#w.whispers==0)
    check(w)
end
do
    local w,r,d=pair("space")
    -- Advance the monotonic clock to the end of a shift without 9000 frames.
    w.time=w.time+900
    w:advance(1)
    idle(d)
    assert(#w.addonLog==0)
    check(w)
end
-- Active spans and anti-spam limits remain bounded even for manual data
-- events from clients that do not apply this version's outgoing limits.
do
    local w,r,d=pair("space")
    search(w,r,1)
    local q=w.addonLog[1].text
    local function lookup(name,text)
        local slot=d.env.GetChannelName(room)
        d:fire("CHAT_MSG_ADDON","RX3PV460",text,"CHANNEL",name,"",0,slot,room,0)
    end
    lookup(rider,q)
    lookup(driver,q)
    lookup("Wrong Destination",q.."9")
    assert(#w.addonLog==2)
    for i=1,24 do
        local sender="Guest "..string.char(64+i).."ra"
        lookup(sender,q)
        r:fire("CHAT_MSG_ADDON","RX3PV460",q..":1:2","WHISPER",sender)
    end
    assert(#w.addonLog==9 and r.W.Board.State().pages==5)
    w:advance(1)
    check(w)
    click(r,"change")
    assert(not r.W.Board.State().searched and not r.W.Services.Route())
    r:slash("/wuber network Ratchet")
    click(r,"findLive")
    assert(#w.addonLog==9 and not r.W.Board.State().searched)
    w:advance(12)
    search(w,r,1)
    click(r,"change")
    r:type(r.W.UI.controls.place,"DM",false)
    w:advance(2)
    assert(r.W.UI.controls.place:GetText()=="DM")
    click(r,"findLive")
    assert(not r.W.Board.State().searched and not r.W.Services.Route(),"An unclear place searched the old one")
    d.env.LeaveChannelByName(room)
    w:advance(1)
    idle(d)
    check(w)
end
print("PASS ungrouped live query, driver estimate, one-click whisper, manual Accept, cooldowns, privacy, invalidation and timeout")
