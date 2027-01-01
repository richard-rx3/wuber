-- SPDX-License-Identifier: GPL-3.0-only
-- A shift: the line, the riders, pages that open on top, the second tap to
-- leave, and every way it can end. Runs in both layouts.
local path=arg[0]
arg[0]="tests/run.lua"
local H=dofile("tests/harness.lua")
dofile("tests/local/helpers.lua")(H)
arg[0]=path
local line="Hi, still summoning to Ratchet?"
local function prepare(env)
    env.RegisterStateDriver=function(b) b:Show() end
    env.UnregisterStateDriver=function() end
end
local function click(c,id)
    local b=assert(c.W.UI.controls[id],id.." on "..tostring(c.W.UI.sheet or c.W.UI.tab))
    assert(c:clickOn(b)==b,id)
    assert(#c.world.errors==0,table.concat(c.world.errors,"\n"))
    return b
end
local function world(layout,online)
    local w=H.NewWorld({frameStep=.05})
    local d=w:addClient("Ash Ember",{class="WARLOCK",prepare=prepare,spot="Ratchet",faction="Horde",shards=9})
    d.W.db.layout=layout
    for _,name in ipairs({"Talia Fernway","Kell Marrow","Ivy Thorne","Dorn Ashby","Nessa Pike","Rowan Slate"}) do w:addBot(name,{faction="Horde"}) end
    w:advance(4)
    d.env.JoinChannelByName("WuberRX3PvE")
    w:advance(1)
    d:slash("/wuber duty Ratchet")
    for _,id in ipairs({"queueMore","queueMore","paceMore","confirmReady"}) do click(d,id) end
    if online~=false then click(d,"online") assert(d.W.Board.OnDuty()) w:advance(1) end
    local id
    for i,p in ipairs(d.W.Travel.places) do if p.name=="Ratchet" then id=i end end
    local token=1000
    local function search(name)
        token=token+1
        local n=#w.addonLog
        d:fire("CHAT_MSG_ADDON","RX3PV460",token..":"..id,"CHANNEL",name,"",0,d.env.GetChannelName("WuberRX3PvE"),"WuberRX3PvE",0)
        local sent=w.addonLog[n+1]
        return sent and sent.text:match(":(%d+:%d+)$") or nil
    end
    local function ask(name)
        local answer=search(name)
        d:fire("CHAT_MSG_WHISPER",line,name)
        w:advance(.3)
        return answer
    end
    return w,d,search,ask
end
local function riders(d) return d.W.Services.Inbox(d.world.time) end

for _,layout in ipairs({"phone","window"}) do
    -- The line is honest, and a change reaches the very next search.
    do
        local w,d,search,ask=world(layout,false)
        local B=d.W.Board
        assert(B.Setup().eta==9 and #d:findText("Not online",false,true)==0)
        click(d,"online")
        w:advance(1)
        assert(search("Talia Fernway")=="2:3")
        click(d,"oneDone")
        assert(B.Setup().eta==6 and search("Kell Marrow")=="1:3","A new search saw the old wait")
        click(d,"oneDone")
        assert(B.Setup().queue==0 and B.Setup().eta==3)
        click(d,"oneDone") -- nobody in line: nothing to take off
        assert(B.Setup().queue==0)
        for i=1,12 do click(d,"queueMore") end
        assert(B.Setup().queue==9,"More than nine in line")
    end
    -- Studio, Help, Quiet tools and Privacy open on top. The shift goes on.
    do
        local w,d,search,ask=world(layout)
        local U,B,S=d.W.UI,d.W.Board,d.W.Services
        local started=B.Setup().started
        ask("Talia Fernway")
        assert(#riders(d)==1)
        click(d,"Studio")
        assert(U.sheet=="Studio" and U.tab=="Live" and B.OnDuty() and S.Listening())
        assert(ask("Kell Marrow")=="2:3","A driver with Studio open stopped answering")
        assert(#riders(d)==2 and U.sheet=="Studio")
        click(d,"help")
        click(d,"privacy")
        click(d,"goBack")
        click(d,"Drive")
        assert(not U.sheet and U.controls.accept1 and U.controls.accept2 and B.Setup().started==started)
        click(d,"quiet")
        click(d,"goBack")
        assert(B.OnDuty() and #riders(d)==2)
        d:slash("/wuber studio")
        assert(U.sheet=="Studio" and B.OnDuty(),"/wuber studio ended a shift")
        click(d,"Drive")
        assert(not U.sheet and B.OnDuty())
        -- Practice would close Wuber, so it asks to end the shift first.
        click(d,"help") click(d,"practice")
        assert(B.OnDuty() and U.sheet=="Help")
    end
    -- Leaving takes a second tap on the same tab, 0.4 to 4 seconds later.
    do
        local w,d=world(layout)
        local U,B=d.W.UI,d.W.Board
        click(d,"Trips")
        assert(B.OnDuty() and U.last:find("Tap again to leave",1,true))
        w:advance(.1)
        click(d,"Trips")
        assert(B.OnDuty(),"A double-click ended the shift")
        w:advance(4.5)
        click(d,"Trips")
        assert(B.OnDuty(),"The first tap was remembered too long")
        w:advance(1)
        click(d,"queueMore")
        click(d,"Trips")
        assert(B.OnDuty(),"Another click must call it off")
        w:advance(1)
        click(d,"Eats")
        assert(B.OnDuty(),"A different tab starts over")
        w:advance(1)
        click(d,"Eats")
        assert(not B.OnDuty() and U.tab=="Eats" and B.Ended().why=="stop")
        click(d,"Drive")
        assert(#d:findText("You went offline")==1)
        click(d,"endAgain")
        assert(not B.Ended() and B.Setup().queue==3 and not B.Setup().ready.confirmed)
    end
    -- Accept drafts. Answered riders can join the line once. Rows never jump.
    do
        local w,d,search,ask=world(layout)
        local U,B=d.W.UI,d.W.Board
        for _,name in ipairs({"Talia Fernway","Kell Marrow","Ivy Thorne"}) do ask(name) end
        assert(#w.whispers==0 and d.W.Live.Waiting()==3)
        click(d,"accept2")
        assert(d.chatBox=="/w Kell-Marrow Yes, I can summon to Ratchet. I will invite you manually." and #w.whispers==0)
        assert(d:enter())
        w:advance(.5)
        assert(#w.whispers==1 and d.W.Live.Waiting()==2)
        click(d,"accept2")
        assert(B.Setup().queue==3 and not U.controls.accept2,"Add to line counts once")
        local third=H.rect(U.controls.accept3).b
        click(d,"dismiss1")
        assert(not U.controls.accept1 and H.rect(U.controls.accept3).b==third,"A row moved under the pointer")
        click(d,"tidy")
        assert(U.controls.dismiss1 and U.controls.accept2 and not U.controls.accept3)
        -- Ninety seconds without an answer, and the rider goes off the list.
        w:advance(91)
        assert(#riders(d)==0)
        click(d,"endShift")
        local e=B.Ended()
        assert(e.why=="stop" and e.asked==3 and e.answered==1 and e.open==1 and e.minutes==1)
        assert(#d:findText("1 rider never got an answer")==1)
        click(d,"endDone")
        assert(not B.Ended() and U.controls.online)
    end
    -- Pausing skips searches and clears the list. The clock never stops.
    do
        local w,d,search,ask=world(layout)
        local B=d.W.Board
        local started=B.Setup().started
        ask("Talia Fernway")
        click(d,"duty2")
        assert(not search("Kell Marrow") and #riders(d)==0)
        w:advance(.05)
        click(d,"duty1")
        w:advance(.05)
        assert(search("Ivy Thorne")=="2:3" and B.Setup().started==started)
        click(d,"duty4")
        assert(d.W.db.dnd and not search("Dorn Ashby"))
        click(d,"endShift")
        assert(B.Ended().open==1)
        click(d,"endAgain")
        click(d,"confirmReady") click(d,"online")
        assert(B.OnDuty() and not search("Nessa Pike"),"Do not disturb must stay on for the next shift")
        click(d,"duty1")
        assert(not d.W.db.dnd and search("Rowan Slate")=="2:3")
    end
end

-- Every other way out, and the reason that waits.
local ways={
    time=function(w,d) w.time=w.time+900 w:advance(1) end,
    escape=function(w,d) assert(d:pressEscape()) end,
    combat=function(w,d) w:enterCombat(d) w:leaveCombat(d) end,
    summon=function(w,d) d:fire("CONFIRM_SUMMON") end,
    dead=function(w,d) d:fire("PLAYER_DEAD") end,
    world=function(w,d) d:fire("PLAYER_LEAVING_WORLD") end,
    area=function(w,d) d:fire("ZONE_CHANGED_NEW_AREA") end,
    ready=function(w,d) d.player.shards=0 w:advance(1) end,
}
for why,go in pairs(ways) do
    local w,d,search,ask=world("phone")
    ask("Talia Fernway")
    w:advance(62)
    go(w,d)
    local B,U=d.W.Board,d.W.UI
    assert(not B.OnDuty() and not d.W.Services.Route() and not d.W.Services.Listening(),why)
    local e=assert(B.Ended(),why.." left no reason")
    assert(e.why==why,why.." was filed as "..e.why)
    assert(e.asked==1 and e.open==1 and e.answered==0)
    assert(why=="time" and e.minutes==15 or e.minutes==1,why.." "..e.minutes)
    if not U.Visible() then d:slash("/wuber") end
    assert(U.tab=="Drive" and #d:findText("Shift ended")==1,why.." isn't shown on return")
    assert(not search("Kell Marrow"),why.." still answers")
    assert(#w.whispers==0 and #w.errors==0,table.concat(w.errors,"\n"))
end
print("PASS the line, sheets over a shift, second tap to leave, riders, pauses and eight ways a shift ends")
