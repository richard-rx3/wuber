-- SPDX-License-Identifier: GPL-3.0-only
-- Transport boundary in simulated Forever clients. No network access.
local path=arg[0]
arg[0]="tests/run.lua"
local H=dofile("tests/harness.lua")
dofile("tests/local/helpers.lua")(H)
arg[0]=path
local room,prefix,event="WuberRX3PvE","RX3PV460","CHAT_MSG_ADDON"
local rider,driver="Emil Rider","Ash Ember"
local query,answer="12345:12","12345:12:2:3"
local function listening(c)
    for _,f in ipairs(c.frames) do
        if f:IsEventRegistered(event) then return true end
    end
    return false
end
local function clean(w)
    assert(#w.errors==0,table.concat(w.errors,"\n"))
    assert(#w.violations==0,table.concat(w.violations,"\n"))
    assert(#w.blocked==0 and #w.macros==0 and #w.whispers==0 and #(w.chatPosts or {})==0)
    assert(#w.invites==0 and #w.summons==0 and w.casts==0 and w.trades==0)
    for _,c in ipairs(w.clients) do
        assert(not c.player.group and not c.chatBox and not next(c.chatFilters))
    end
end
local function test(format)
    local w=H.NewWorld({senderFormat=format})
    local r=w:addClient(rider,{class="ROGUE",faction="Horde"})
    local d=w:addClient(driver,{class="WARLOCK",faction="Horde"})
    w:advance(4)
    clean(w)
    local R,D=assert(r.W.Wire),assert(d.W.Wire)
    local finds,replies=0,0
    local from=w:senderName(r.player)
    local function search(sender,text)
        assert(sender==from and text==query)
        assert(not D.Reply("Other Player",answer))
        assert(not D.Reply(sender,"12345:13:2:3"))
        assert(not D.Reply(sender,"12345:12:3:2:0"))
        assert(D.Reply(sender,answer))
        assert(not D.Reply(sender,answer))
        finds=finds+1
    end
    local function data(sender,text)
        assert(sender==w:senderName(d.player) and text==answer)
        replies=replies+1
    end
    assert(not R.Start(nil,data) and not D.Start(search,nil))
    assert(not R.Find(query) and not D.Reply(from,answer))
    assert(not next(r.prefixes) and not next(d.prefixes))
    assert(not listening(r) and not listening(d) and #w.addonLog==0)
    d.env.JoinChannelByName("Unrelated")
    d.env.JoinChannelByName(room:lower())
    r.env.JoinChannelByName(room)
    assert(not R.Status() and not D.Status())
    w:advance(1)
    assert(R.Status() and D.Status())
    -- Registration errors fail closed. A successful registration happens
    -- only on Start, once per client, and cannot be undone short of reload.
    local ci=r.env.C_ChatInfo
    local register=ci.RegisterAddonMessagePrefix
    ci.RegisterAddonMessagePrefix=function() return 3 end
    assert(not R.Start(nil,data) and not listening(r))
    ci.RegisterAddonMessagePrefix=register
    assert(R.Start(nil,data) and D.Start(search,nil))
    assert(listening(r) and listening(d) and r.prefixes[prefix] and d.prefixes[prefix])
    assert(not D.Find(query) and not D.Reply(from,answer))
    assert(#w.addonLog==0)
    assert(R.Find(query))
    w:advance(1)
    clean(w)
    assert(finds==1 and replies==1 and #w.addonLog==2)
    local ping,pong=w.addonLog[1],w.addonLog[2]
    assert(ping.from==rider and ping.chatType=="CHANNEL" and ping.channel==room and ping.text==query)
    assert(pong.from==driver and pong.chatType=="WHISPER" and pong.target==from and pong.text==answer)
    assert(not D.Reply(from,answer))
    -- Current slot and name must both refer to the joined channel.
    local id=d.env.GetChannelName(room)
    local function inject(p,t,k,s,i,n) d:fire(event,p,t,k,s,"",0,i,n,0) end
    for _,bad in ipairs({H.SECRET,{},false,"","12345:12\n","VIP","1:2:3",answer,string.rep("9",50)..":1"}) do
        assert(not R.Find(bad))
        inject(prefix,bad,"CHANNEL",from,id,room)
    end
    inject(prefix,query,"CHANNEL",from,id,"Trade")
    inject(prefix,query,"CHANNEL",from,id+1,room)
    inject(prefix,query,"CHANNEL",from,H.SECRET,room)
    inject(prefix,query,"CHANNEL",from,id,H.SECRET)
    inject(prefix,query,"CHANNEL",H.SECRET,id,room)
    inject(prefix,query,"CHANNEL","Sender /bad",id,room)
    inject(prefix,query,"WHISPER",from,id,room)
    inject(prefix,query,"GUILD",from,id,room)
    inject("OTHER",query,"CHANNEL",from,id,room)
    inject(H.SECRET,query,"CHANNEL",from,id,room)
    inject(prefix,query,H.SECRET,from,id,room)
    r:fire(event,prefix,answer,"CHANNEL",driver,"",0,id,room)
    r:fire(event,prefix,answer,"PARTY",driver)
    assert(d.W.Services.Ignore(from))
    inject(prefix,query,"CHANNEL",from,id,room)
    assert(d.W.Services.Unignore(from))
    d.secrets.channels=true
    inject(prefix,query,"CHANNEL",from,id,room)
    assert(not D.Status())
    d.secrets.channels=nil
    d.chatLock=true
    inject(prefix,query,"CHANNEL",from,id,room)
    d.chatLock=false
    clean(w)
    assert(#w.addonLog==2 and finds==1 and replies==1)
    -- Reordering the tester channel must never send to an old slot.
    local slot=r.env.GetChannelName(room)
    ci.SwapChatChannelsByChannelIndex(slot,1)
    assert(R.Find(query))
    w:advance(1)
    assert(w.addonLog[3].target==1 and w.addonLog[3].channel==room and replies==2)
    clean(w)
    local send=ci.SendAddonMessage
    for _,fail in ipairs({function() return 3 end,function() return false end,
        function() error("unsupported") end,function() end,function() return true,7 end,
        function() return H.SECRET end}) do
        ci.SendAddonMessage=fail
        assert(not R.Find(query))
    end
    ci.SendAddonMessage=send
    w.forceThrottle=1
    assert(not R.Find(query))
    local count=#w.addonLog
    w:advance(20)
    assert(#w.addonLog==count and replies==2 and finds==2)
    D.Stop()
    assert(not listening(d) and not D.Reply(from,answer))
    assert(R.Find(query))
    w:advance(1)
    assert(#w.addonLog==count+1 and replies==2 and finds==2)
    assert(D.Start(search,nil))
    assert(R.Find(query))
    R.Stop() -- late answer should be discarded
    w:advance(1)
    assert(not listening(r) and replies==2 and finds==3)
    assert(R.Start(nil,data))
    r.env.LeaveChannelByName(room)
    w:advance(1)
    assert(not R.Status() and not R.Find(query))
    r:fire(event,prefix,answer,"WHISPER",driver)
    assert(replies==2)
    R.Stop()
    D.Stop()
    clean(w)
end
test("space")
test("hyphen")
print("PASS opt-in add-on transport, source/slot validation, bounded replies and refusal handling")
