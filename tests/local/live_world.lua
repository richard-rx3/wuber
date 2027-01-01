-- SPDX-License-Identifier: GPL-3.0-only
-- Run from the repository root with Lua 5.1. No real client or network is used.
local path=arg[0]
arg[0]="tests/run.lua"
local H=dofile("tests/harness.lua")
dofile("tests/local/helpers.lua")(H)
arg[0]=path
local TL=dofile("tools/preview/textlayout.lua")
local E=assert(loadfile("tests/layout/engine.lua"))(H)
local tag=E.tag({Wuber=H.ADDONS.Wuber})
local riderName,driverName="Emil Rider","Ash Ember"
local offer="WTS summons to SM, whisper me"
local line="Hi, still summoning to Scarlet Monastery?"
local reply="Yes, I can summon to Scarlet Monastery. I will invite you manually."
local sentEvent="CHAT_MSG_WHISPER_INFORM"
local function watchingReply(c)
    for _,f in ipairs(c.frames) do
        if f:IsEventRegistered(sentEvent) then return true end
    end
    return false
end

-- The harness implements mouse events and protected actions, but has no
-- built-in combat state driver. Model registration, visibility and cleanup,
-- leaving the normal blocked-action and protected-frame checks in place.
local registered={}
local function visibility(env)
    env.RegisterStateDriver=function(b,kind,test)
        assert(kind=="visibility" and test=="[combat] hide; show")
        registered[b]=true
        b:Show()
    end
    env.UnregisterStateDriver=function(b,kind)
        assert(kind=="visibility")
        registered[b]=nil
    end
end
local function world(down)
    H.textMetrics=TL
    H.localeFonts=TL.LF
    return H.NewWorld({useKeyDown=down,frameStep=.1})
end
local function login(w,driver,secure,locale,width,height)
    local c=w:addClient(driver and driverName or riderName,{
        class=driver and "WARLOCK" or "ROGUE",faction="Horde",spot="Ratchet",
        money=12345,shards=10,savedAfterFiles=true,locale=locale or "enUS",
        screenW=width or 1280,screenH=height or 720,prepare=secure and visibility or nil,
        saved={Wuber={autoInvite=true,autoTrade=true,autoReply=true,autoPublic=true,watchPublic=true}}
    })
    w:advance(4)
    local index=w:gameChannelArrives(c,"Services",6)
    w:channelOf(c.player,index).zoneID=42 -- synthetic nonzero built-in channel ID
    return c
end
local function clean(w)
    assert(#w.errors==0,table.concat(w.errors,"\n"))
    assert(#w.violations==0,table.concat(w.violations,"\n"))
    assert(#w.blocked==0 and #w.addonLog==0)
    assert(#w.invites==0 and #w.summons==0 and w.casts==0 and w.trades==0 and (w.tradeOpens or 0)==0)
    for _,p in ipairs(w.chatPosts or {}) do assert(p.how=="user","Unexpected public post") end
    for _,c in ipairs(w.clients) do
        assert(not c.player.group and c.player.money==12345 and c.player.shards==10)
        assert(not next(c.prefixes) and not next(c.chatFilters))
        assert(not c.skipped and #c.notLoaded==0 and #c.W.journal==0)
    end
end
local function click(c,id)
    local t=assert(c.W.UI.controls[id],"No "..id.." on "..tostring(c.W.UI.sheet or c.W.UI.tab))
    assert(c:clickOn(t)==t,id)
    clean(c.world)
    return t
end
local function chat(w,author,text,channel)
    w:chatFrom(author or driverName,text or offer,"CHANNEL",channel or "Services")
    w:advance(.6)
    clean(w)
end
local function snapshot(x)
    if type(x)~="table" then return type(x).."="..tostring(x) end
    local items={}
    for k,v in pairs(x) do items[#items+1]=snapshot(k)..":"..snapshot(v) end
    table.sort(items)
    return "{"..table.concat(items,";").."}"
end
local function idle(c)
    local S=c.W.Services
    assert(not watchingReply(c),"Draft listener persisted after stopping live mode")
    assert(not S.Route() and not S.Listening())
    assert(#S.List(c.world.time)==0 and #S.Inbox(c.world.time)==0)
    assert(not c.W.UI.controls.request1 and not c.W.UI.controls.accept1)
    for _,f in ipairs(c.frames) do
        assert(not f:IsEventRegistered("CHAT_MSG_CHANNEL") and not f:IsEventRegistered("CHAT_MSG_WHISPER"),
            "A chat subscription persisted after the live view stopped")
    end
end
local function preview(c)
    c:slash("/wuber live SM")
    clean(c.world)
    assert(c.W.UI.Visible() and c.W.UI.tab=="Live" and c.W.UI.controls.enableLive)
    idle(c)
end
local function enable(c)
    click(c,"enableLive")
    assert(c.W.Services.Route()==c.W.Travel.Find("SM"))
    assert(c.W.Services.Line(c.W.Services.Route())==line)
    assert(not c.W.Services.Listening())
end
local function dark(b)
    assert(not b:IsVisible() and not registered[b],"Detached request button still live")
    for _,key in ipairs({"macrotext","macrotext1"}) do
        local s=b:GetAttribute(key)
        assert(not s or s=="","Inactive control kept a whisper")
    end
end
local function noOutput(w)
    clean(w)
    assert(#w.whispers==0 and #w.macros==0)
    for _,c in ipairs(w.clients) do assert(not c.chatBox) end
end

local function privatePair()
    local w=world(true)
    local r,d=login(w,false,true),login(w,true,true,"enUS",390,412)
    local clients={r,d}
    local before={}
    local function privateOnly(c)
        local whisper=false
        for _,f in ipairs(c.frames) do
            assert(not f:IsEventRegistered("CHAT_MSG_CHANNEL"),"Private test subscribed to a public channel")
            whisper=whisper or f:IsEventRegistered("CHAT_MSG_WHISPER")
        end
        assert(whisper,"No private messages can reach this view")
    end
    local function check(c)
        w:advance(.6) -- pages slide for less than this
        local issues,scan=E.check(c,{TL=TL})
        assert(#scan.texts>5)
        for _,item in ipairs(issues) do error("Private "..item.kind.." "..item.what.." "..item.detail) end
    end
    for _,c in ipairs(clients) do
        before[c]=snapshot(c.env.WuberDB)
        c:slash("/wuber private SM")
        idle(c)
        check(c)
        enable(c)
        privateOnly(c)
        check(c)
    end
    click(d,"inboxToggle")
    assert(d.W.Services.Listening())
    privateOnly(d)
    check(d)
    -- Even a matching Services post cannot populate the private tab.
    chat(w)
    assert(not r.W.UI.controls.request1 and #r.W.Services.List(w.time)==0)
    r:fire("CHAT_MSG_WHISPER","Can you summon me to SM?",driverName)
    r:fire("CHAT_MSG_WHISPER","Summons to Ratchet, whisper me",driverName)
    w:advance(.5)
    assert(not r.W.UI.controls.request1 and #r.W.Services.List(w.time)==0)
    noOutput(w)
    assert(w:whisper(d,riderName,"Summons to SM, whisper me","user"))
    w:advance(.5)
    assert(#w.whispers==1 and #w.macros==0)
    local b=assert(r.W.UI.controls.request1)
    assert(b:IsProtected() and registered[b] and b:GetAttribute("macrotext1")=="/w Ash-Ember "..line)
    click(r,"request1")
    w:advance(.5)
    dark(b)
    assert(#w.whispers==2 and #w.macros==1)
    assert(w.whispers[2].from==riderName and w.whispers[2].to==driverName and w.whispers[2].text==line)
    local rows=d.W.Services.Inbox(w.time)
    assert(#rows==1 and rows[1].name=="Emil-Rider" and not rows[1].replied)
    assert(d.W.UI.controls.accept1 and not d.W.UI.controls.accept2)
    check(d)
    for _,c in ipairs(clients) do
        privateOnly(c)
        click(c,"close")
        idle(c)
        assert(not c.W.UI.Visible() and not c.chatBox)
        assert(snapshot(c.env.WuberDB)==before[c])
    end
    w:advance(95)
    clean(w)
    assert(#w.whispers==2 and #w.macros==1 and #w.chatPosts==1)
end

local function driverReplies()
    local w=world(false)
    local r,d=login(w,false,true),login(w,true,true)
    local D=d.W.Services
    local before=snapshot(d.env.WuberDB)
    local function open()
        d:slash("/wuber private SM")
        enable(d)
        click(d,"inboxToggle")
        assert(D.Listening() and not watchingReply(d))
        d:fire("CHAT_MSG_WHISPER",line,riderName)
        w:advance(.4)
    end
    local function pending()
        assert(#D.Inbox(w.time)==1 and D.Inbox(w.time)[1].replied==false)
        assert(d.W.UI.controls.accept1 and not d.W.UI.controls.accept2)
        assert(not watchingReply(r))
    end
    local function draft()
        pending()
        click(d,"accept1")
        assert(d.chatBox=="/w Emil-Rider "..reply and watchingReply(d))
        pending()
    end
    open()
    -- No unsolicited, inbound or pre-click line can mark an inbox entry.
    d:fire(sentEvent,reply,riderName)
    d:fire("CHAT_MSG_WHISPER",reply,riderName)
    pending()
    local saveOpen,saveUtil=d.api.ChatFrame_OpenChat,d.api.ChatFrameUtil
    d.api.ChatFrameUtil=nil
    for _,mode in ipairs({"missing","error","false"}) do
        if mode=="error" then d.api.ChatFrame_OpenChat=function() error("No chat") end
        elseif mode=="false" then d.api.ChatFrame_OpenChat=function() return false end
        else d.api.ChatFrame_OpenChat=nil end
        click(d,"accept1")
        assert(not watchingReply(d) and not d.chatBox)
        pending()
    end
    d.api.ChatFrame_OpenChat,d.api.ChatFrameUtil=saveOpen,saveUtil
    draft()
    -- WoW owns the text buffer. Model Escape in that buffer, not Escape
    -- on the addon window. No outgoing event is generated by this action.
    d.chatBox=nil
    w:advance(1)
    pending()
    assert(#w.whispers==0)
    draft()
    d.chatBox=nil
    d:fire(sentEvent,reply,"Other Rider")
    assert(not watchingReply(d))
    d:fire(sentEvent,reply,riderName)
    pending()
    draft()
    d.chatBox=nil
    d:fire(sentEvent,reply.." edited",riderName)
    assert(not watchingReply(d))
    pending()
    -- An offline recipient produces an error instead of a sent whisper.
    draft()
    r.player.online=false
    assert(not d:enter())
    r.player.online=true
    pending()
    draft()
    d.chatBox=nil
    click(d,"dismiss1")
    assert(not watchingReply(d) and #D.Inbox(w.time)==0)
    d:fire("CHAT_MSG_WHISPER",line,riderName)
    w:advance(.4)
    d:fire(sentEvent,reply,riderName)
    assert(#D.Inbox(w.time)==0 and not watchingReply(d))
    click(d,"inboxToggle")
    click(d,"inboxToggle")
    d:fire("CHAT_MSG_WHISPER",line,riderName)
    w:advance(.5)
    assert(#D.Inbox(w.time)==0,"A dismissed rider bypassed the repeat limit")
    w:advance(30)
    d:fire("CHAT_MSG_WHISPER",line,riderName)
    w:advance(.4)
    d:fire(sentEvent,reply,riderName)
    pending()
    draft()
    d.chatBox=nil
    w:advance(91)
    assert(not watchingReply(d) and #D.Inbox(w.time)==0)
    click(d,"stopLive")
    idle(d)
    open()
    draft()
    d.chatBox=nil
    click(d,"inboxToggle")
    assert(not D.Listening() and not watchingReply(d))
    click(d,"stopLive")
    idle(d)
    open()
    draft()
    d.chatBox=nil
    click(d,"close")
    idle(d)
    open()
    draft()
    d.chatBox=nil
    w:enterCombat(d)
    idle(d)
    w:leaveCombat(d)
    noOutput(w)
    open()
    draft()
    assert(d:enter())
    w:advance(.4)
    assert(D.Inbox(w.time)[1].replied and not watchingReply(d))
    assert(not d.W.UI.controls.accept1 and d.W.UI.controls.dismiss1.caption:GetText()=="Done")
    assert(#w.whispers==1 and w.whispers[1].to==riderName and w.whispers[1].text==reply)
    click(d,"dismiss1")
    click(d,"stopLive")
    idle(d)
    clean(w)
    assert(snapshot(d.env.WuberDB)==before)
end

local function paired()
    local w=world(false)
    local r,d=login(w,false,true),login(w,true,true)
    local R,D=r.W.Services,d.W.Services
    local beforeR,beforeD=snapshot(r.env.WuberDB),snapshot(d.env.WuberDB)
    local function unchanged()
        assert(snapshot(r.env.WuberDB)==beforeR and snapshot(d.env.WuberDB)==beforeD,
            "Live mode leaked into saved variables")
    end
    r:slash("/wuber")
    assert(r.W.UI.tab=="Home" and r.W.UI.controls.Drivers)
    click(r,"Drivers")
    assert(r.W.UI.tab=="Drivers" and r.W.UI.controls.book1)
    idle(r)
    chat(w)
    idle(r)
    preview(r)
    preview(d)
    chat(w)
    idle(r)
    idle(d)
    enable(r)
    enable(d)
    -- No backfill from earlier chat, no self-listing, no cross-channel or
    -- secret-value matches, no buyer requests treated as supply.
    for _,name in ipairs({"General","Trade","LookingForGroup"}) do chat(w,nil,nil,name) end
    chat(w,nil,"WTB summon SM")
    chat(w,nil,"WTS summons to Ratchet, whisper me")
    r:secret("sender")
    chat(w)
    r:unsecret()
    assert(#R.List(w.time)==0 and #D.List(w.time)==0)
    assert(not r.W.UI.controls.request1 and not d.W.UI.controls.request1)
    click(d,"inboxToggle")
    assert(D.Listening())
    d:fire("CHAT_MSG_WHISPER","Private unrelated text",riderName)
    d:secret("sender")
    d:fire("CHAT_MSG_WHISPER",line,d:secretArg("sender",riderName))
    d:unsecret()
    w:advance(.6)
    assert(#D.Inbox(w.time)==0 and not d.W.UI.controls.accept1)
    chat(w)
    chat(w)
    assert(#R.List(w.time)==1 and R.List(w.time)[1].name=="Ash-Ember")
    assert(#D.List(w.time)==0 and not r.W.UI.controls.request2)
    w:addBot("Mira Water",{class="WARLOCK",faction="Horde",spot="Ratchet"})
    chat(w,"Mira Water")
    assert(#R.List(w.time)==2 and R.List(w.time)[1].name=="Ash-Ember")
    noOutput(w)
    unchanged()
    local b=assert(r.W.UI.controls.request1)
    assert(b:IsProtected() and registered[b])
    click(r,"request1")
    w:advance(.6)
    clean(w)
    assert(not r.W.UI.controls.request1 and not r.W.UI.controls.request2,
        "A second whisper can slip through immediately")
    dark(b)
    assert(#w.macros==1 and w.macros[1].text=="/w Ash-Ember "..line)
    assert(#w.whispers==1 and w.whispers[1].to==driverName and w.whispers[1].text==line)
    w:advance(3.9)
    assert(not r.W.UI.controls.request1 and not r.W.UI.controls.request2)
    w:advance(1)
    assert(not r.W.UI.controls.request1 and r.W.UI.controls.request2,
        "Per-driver cooldown must outlast the five-second global cooldown")
    w:advance(24)
    assert(not r.W.UI.controls.request1)
    w:advance(1)
    assert(r.W.UI.controls.request1 and r.W.UI.controls.request2 and #w.macros==1)
    assert(not r.chatBox and not d.chatBox)
    local rows=D.Inbox(w.time)
    assert(#rows==1 and rows[1].name=="Emil-Rider" and not rows[1].replied)
    assert(d.W.UI.controls.accept1 and d.W.UI.controls.dismiss1)
    d:fire("CHAT_MSG_WHISPER",line,riderName)
    w:advance(.6)
    assert(#D.Inbox(w.time)==1 and not d.W.UI.controls.accept2)
    click(d,"accept1")
    w:advance(.6)
    assert(not D.Inbox(w.time)[1].replied and d.W.UI.controls.accept1 and watchingReply(d))
    assert(#w.whispers==1 and d.chatBox and d.chatBox:find("/w Emil-Rider ",1,true)==1)
    assert(not d.chatBox:find("[\r\n]"))
    -- Only the driver's explicit Enter sends the reply.
    assert(d:enter())
    w:advance(.6)
    assert(D.Inbox(w.time)[1].replied and not d.W.UI.controls.accept1 and not watchingReply(d))
    assert(#w.whispers==2 and w.whispers[2].how=="user" and w.whispers[2].to==riderName)
    unchanged()
    click(d,"dismiss1")
    assert(#D.Inbox(w.time)==0)
    click(d,"inboxToggle")
    assert(not D.Listening())
    d:fire("CHAT_MSG_WHISPER",line,riderName)
    w:advance(.6)
    assert(#D.Inbox(w.time)==0)
    click(r,"stopLive")
    click(d,"stopLive")
    idle(r)
    idle(d)
    dark(b)
    w:advance(95)
    unchanged()
    clean(w)
    assert(#w.macros==1 and #w.whispers==2)
end

local function armed(w,r)
    preview(r)
    enable(r)
    chat(w)
    local b=assert(r.W.UI.controls.request1)
    assert(b:IsProtected() and registered[b])
    return b
end

local function consent()
    local w=world(false)
    local r=login(w,false,true)
    r:slash("/wuber live DM")
    idle(r)
    assert(not r.W.UI.controls.enableLive,"Ambiguous route was accepted")
    preview(r)
    r:secret("UnitName")
    click(r,"enableLive")
    idle(r)
    r:unsecret()
    r:type(r.W.UI.controls.livePlace,"Ratchet",false)
    click(r,"enableLive")
    idle(r)
    assert(r.W.UI.controls.livePlace:GetText()=="Ratchet")
    click(r,"enableLive")
    assert(r.W.Services.Route()==r.W.Travel.Find("Ratchet"))
    click(r,"goBack")
    click(r,"book1")
    r:slash("/wuber live SM")
    assert(r.W.Discovery.Active() and r.W.UI.tab=="Drivers")
    idle(r)
    noOutput(w)
end
local function expiration()
    local w=world(true)
    local r=login(w,false,true)
    w:addBot(driverName,{spot="Ratchet",faction="Horde"})
    local b=armed(w,r)
    local f=r.W.UI.frame
    local old,start=H.rect(b),H.rect(f)
    r:drag(f,80,30,{start.l+100,start.b+start.h-28})
    w:advance(.3)
    local moved=H.rect(assert(r.W.UI.controls.request1))
    assert(math.abs(moved.l-old.l-80)<1 and math.abs(moved.b-old.b-30)<1,
        "Request action detached from the dragged window")
    r:fire("UI_SCALE_CHANGED")
    w:advance(.3)
    assert(math.abs(H.rect(assert(r.W.UI.controls.request1)).l-old.l)<1)
    w:advance(88)
    assert(#r.W.Services.List(w.time)==1 and r.W.UI.controls.request1)
    w:advance(2)
    assert(not r.W.UI.controls.request1 and #r.W.Services.List(w.time)==0)
    dark(b)
    noOutput(w)
    chat(w)
    click(r,"updateRows")
    click(r,"request1")
    w:advance(1)
    clean(w)
    assert(#w.whispers==1 and #w.macros==1 and w.whispers[1].to==driverName)
    click(r,"close")
end

local function slots()
    local w=world(true)
    local r=login(w,false,true)
    w:addBot(driverName,{spot="Ratchet",faction="Horde"})
    local old=armed(w,r)
    w:advance(20)
    w:addBot("Mira Water",{class="WARLOCK",faction="Horde",spot="Ratchet"})
    chat(w,"Mira Water")
    local second=assert(r.W.UI.controls.request2)
    chat(w,"Mira Water")
    assert(r.W.UI.controls.request2==second and not r.W.UI.controls.request3)
    w:advance(70)
    dark(old)
    assert(not r.W.UI.controls.request1 and r.W.UI.controls.request2==second,
        "An expired request was replaced by a different sender under the mouse")
    click(r,"updateRows")
    assert(r.W.UI.controls.request1 and not r.W.UI.controls.request2)
    dark(second)
    noOutput(w)
    click(r,"request1")
    assert(#w.whispers==1 and w.whispers[1].to=="Mira Water")
    click(r,"close")
end

local function stale()
    local w=world(false)
    local r=login(w,false,true)
    w:addBot(driverName,{spot="Ratchet",faction="Horde"})
    local b=armed(w,r)
    -- The next click arrives before another render, after this row expired.
    w.frameStep=120
    w:advance(91)
    if b:IsVisible() then assert(r:clickOn(b)==b) end
    dark(b)
    noOutput(w)
    click(r,"close")
end
local function unavailable()
    local w=world(true)
    w.macroChatWorks=false
    local r=login(w,false,true)
    w:addBot(driverName,{spot="Ratchet",faction="Horde"})
    armed(w,r)
    click(r,"request1")
    w:advance(95)
    clean(w)
    assert(#w.macros==1 and w.lostMacroWhispers==1 and #w.whispers==0,
        "Failed whisper was silently retried")
    click(r,"close")
end
local function interruption()
    local w=world(false)
    local r=login(w,false,true)
    w:addBot(driverName,{spot="Ratchet",faction="Horde"})
    local changes={
        function() click(r,"goBack") end,
        function() r:slash("/wuber practice") end,
        function() assert(r:pressEscape()) end,
        function() click(r,"close") end,
        function() r:slash("/wuber close") end,
        function() r:fire("ZONE_CHANGED_NEW_AREA") end,
        function() r:fire("PLAYER_LEAVING_WORLD") end,
        function() r:fire("CONFIRM_SUMMON") end,
        function() r:fire("PLAYER_DEAD") end,
        function() w:enterCombat(r) r:slash("/wuber live SM") idle(r) w:leaveCombat(r) end,
        function()
            -- Also exercise lockdown before the regen event. The engine
            -- would have hidden protected buttons via their state driver.
            for b in pairs(registered) do b:Hide() end
            r.player.combat=true
            r:fire("PLAYER_REGEN_DISABLED")
            idle(r)
            w:leaveCombat(r)
        end
    }
    for _,change in ipairs(changes) do
        local button=armed(w,r)
        change()
        w:advance(.6)
        clean(w)
        idle(r)
        dark(button)
        chat(w)
        idle(r)
        noOutput(w)
    end
    local button=armed(w,r)
    -- throughDisk runs after PLAYER_LOGOUT, before the harness destroys
    -- the old widgets. Inspect the real button while it is still valid.
    local inspected=false
    local fresh=w:reload(r,{savedAfterFiles=true,simple=true,throughDisk=function(data)
        dark(button)
        idle(r)
        inspected=true
        return data
    end})
    w:advance(2)
    idle(fresh)
    assert(not fresh.W.UI.Visible())
    assert(inspected and not registered[button] and not H.state[button])
    noOutput(w)
end
local function drafts(supported)
    local w=world(false)
    local r=login(w,false,supported)
    w:addBot(driverName,{spot="Ratchet",faction="Horde"})
    preview(r)
    enable(r)
    chat(w)
    if supported then
        local b=assert(r.W.UI.controls.request1)
        assert(registered[b])
        click(r,"mode")
        dark(b)
    end
    local req=click(r,"request1")
    assert(not req:IsProtected())
    w:advance(1)
    assert(#w.whispers==0 and #w.macros==0)
    assert(r.chatBox=="/w Ash-Ember "..line)
    assert(r:enter())
    w:advance(1)
    clean(w)
    assert(#w.macros==0 and #w.whispers==1 and w.whispers[1].how=="user")
    click(r,"stopLive")
    idle(r)
end
local function layout(locale,width,height)
    local w=world(false)
    local r=login(w,false,true,locale,width,height)
    local function check(which)
        local issues,scan=E.check(r,{TL=TL})
        assert(#scan.texts>5)
        -- Every secure request is a separate UIParent child. Its full
        -- rectangle intentionally sits inside the main window. Verify
        -- each hit area and the exact overlap reports, no others.
        local overlays={}
        if which=="offers" then
            local ui=r.W.UI
            local root,scale=H.rect(ui.frame),ui.frame:GetScale()
            local entries=r.W.Services.List(w.time)
            for i=1,4 do
                local b=assert(ui.controls["request"..i])
                assert(b:GetParent()==r.env.UIParent and b:IsProtected() and registered[b])
                assert(r:topAt(b)==b and b:IsVisible() and b.caption:GetText()=="Request")
                assert(b:GetAttribute("macrotext1")=="/w "..entries[i].name.." "..line)
                local rect=H.rect(b)
                local x,y,bw,bh=258,184+62*(i-1),84,35 -- fixed places on the phone's rows
                assert(math.abs(rect.l-root.l-x*scale)<.01)
                assert(math.abs(root.b+root.h-rect.b-rect.h-y*scale)<.01)
                assert(math.abs(rect.w-bw*scale)<.01 and math.abs(rect.h-bh*scale)<.01)
                local issue=E.nameOf(b)..(" over the window WuberLocal (boxes meet, %.0f x %.0f)"):format(rect.w,rect.h)
                overlays[issue]=(overlays[issue] or 0)+2 -- over the phone, and over its own row's card
            end
        end
        for _,item in ipairs(issues) do
            local issue=item.what.." "..item.detail
            if item.kind~="windows" or not overlays[issue] or overlays[issue]<=0 then
                error(locale.." "..which.." "..item.kind.." "..issue)
            end
            overlays[issue]=overlays[issue]-1
        end
        for issue,n in pairs(overlays) do assert(n==0,issue) end
    end
    preview(r)
    check("preview")
    enable(r)
    check("enabled")
    for _,name in ipairs({"Ash Ember","Mira Water","Shadowfang Spellbound","Aurora Dawn"}) do
        w:addBot(name,{spot="Ratchet",faction="Horde"})
        chat(w,name)
    end
    check("offers")
    assert(#r.W.Services.List(w.time)==4)
    click(r,"mode")
    check("draft")
    click(r,"inboxToggle")
    check("empty inbox")
    for _,name in ipairs({"Ash Ember","Mira Water","Shadowfang Spellbound","Aurora Dawn"}) do
        r:fire("CHAT_MSG_WHISPER",line,name)
    end
    w:advance(.6)
    check("requests")
    assert(#r.W.Services.Inbox(w.time)==4)
    click(r,"dismiss1")
    check("dismissed")
    click(r,"duty2")
    check("busy")
    click(r,"dnd")
    check("dnd")
    click(r,"stopLive")
    r:slash("/wuber quiet")
    w:advance(.5) -- a page slides under the title bar, which stays still
    check("empty ignore list")
    for _,name in ipairs({"Shadowfang Spellbound","Aurora Dawn","River Run"}) do
        assert(r.W.Services.Ignore(name))
    end
    r.W.UI.Draw()
    check("ignore list")
    for _,name in ipairs({"Osric Vane"}) do assert(r.W.Services.Ignore(name)) end
    r.W.UI.Draw()
    click(r,"more")
    check("last ignored")
    click(r,"unignore1")
    check("ignore list after removal")
    assert(#r.W.Services.Ignored()==3)
    click(r,"goBack")
    assert(not r.W.UI.sheet and r.W.UI.tab=="Live")
    w:advance(.5) -- the page has finished sliding
    check("private preview")
    noOutput(w)
end

local function quietControls()
    local w=world(true)
    local d=login(w,true,true)
    local L,S,U=d.W.Live,d.W.Services,d.W.UI
    local before=snapshot(d.env.WuberDB)
    local function incoming()
        d:fire("CHAT_MSG_WHISPER",line,riderName)
        w:advance(.5)
    end
    local function paused(label)
        assert(L.Duty()==label and not S.Listening() and not watchingReply(d))
        for _,f in ipairs(d.frames) do
            assert(not f:IsEventRegistered("CHAT_MSG_WHISPER") and not f:IsEventRegistered("CHAT_MSG_CHANNEL"))
        end
        incoming()
        assert(#S.Inbox(w.time)==0 and not U.controls.accept1 and not U.controls.request1)
        noOutput(w)
    end
    local function on()
        assert(L.Duty()=="Available" and S.Listening())
        incoming()
        assert(#S.Inbox(w.time)==1 and U.controls.accept1)
    end
    d:slash("/wuber private SM")
    assert(L.Duty()=="Offline")
    click(d,"quietTools")
    click(d,"quietMode")
    assert(d.W.db.quiet and d.W.Motion.Still())
    click(d,"goBack")
    enable(d)
    click(d,"inboxToggle")
    on()
    assert(not U.last:find("New request",1,true),"Quiet mode announced a new request")
    click(d,"accept1")
    assert(watchingReply(d))
    d.chatBox=nil
    click(d,"duty2")
    paused("Busy")
    click(d,"dnd")
    paused("Do not disturb")
    click(d,"dnd")
    paused("Busy")
    click(d,"duty3")
    paused("Away")
    click(d,"duty1")
    on()
    click(d,"dnd")
    paused("Do not disturb")
    click(d,"duty4")
    idle(d)
    enable(d)
    click(d,"inboxToggle")
    paused("Do not disturb")
    click(d,"dnd")
    on()
    click(d,"inboxToggle")
    assert(L.Duty()=="Offline" and not S.Listening())
    click(d,"inboxToggle")
    on()
    -- The sheet opens on top. The inbox under it keeps its rider and its listener.
    click(d,"quietTools")
    assert(U.sheet=="Quiet" and U.tab=="Live" and S.Listening() and #S.Inbox(w.time)==1)
    click(d,"quietMode")
    click(d,"goBack")
    assert(not U.sheet and S.Listening() and #S.Inbox(w.time)==1 and U.controls.accept1)
    click(d,"inboxToggle")
    click(d,"inboxToggle")
    w:advance(91)
    on()
    assert(U.last:find("New request",1,true),"Optional notices could not be re-enabled")
    click(d,"duty4")
    assert(L.Duty()=="Offline")
    idle(d)
    noOutput(w)
    assert(snapshot(d.env.WuberDB)==before)
end

local function ignoreAndLimits()
    local w=world(true)
    local r=login(w,false,true)
    local S,U=r.W.Services,r.W.UI
    local before=snapshot(r.env.WuberDB)
    w:addBot(driverName,{spot="Ratchet",faction="Horde"})
    local b=armed(w,r)
    click(r,"ignore1")
    assert(S.IsIgnored(driverName) and not U.controls.request1)
    dark(b)
    chat(w)
    click(r,"updateRows")
    assert(#S.List(w.time)==0)
    click(r,"stopLive")
    r:slash("/wuber private SM")
    enable(r)
    r:fire("CHAT_MSG_WHISPER",offer,driverName)
    w:advance(.5)
    assert(not U.controls.request1 and #S.List(w.time)==0)
    click(r,"quietTools")
    click(r,"unignore1")
    assert(#S.Ignored()==0)
    noOutput(w)
    armed(w,r)
    click(r,"request1")
    assert(#w.macros==1 and #w.whispers==1)
    click(r,"stopLive")
    r:slash("/wuber private SM")
    enable(r)
    r:fire("CHAT_MSG_WHISPER",offer,"ASH-EMBER")
    r:fire("CHAT_MSG_WHISPER",offer,"Mira Water")
    w:advance(.7)
    assert(not U.controls.request1 and not U.controls.request2)
    w:advance(5)
    assert(not U.controls.request1 and U.controls.request2)
    click(r,"close")
    preview(r)
    enable(r)
    chat(w)
    assert(not U.controls.request1)
    w:advance(25)
    assert(U.controls.request1 and #w.macros==1 and #w.whispers==1)
    click(r,"stopLive")
    idle(r)
    assert(snapshot(r.env.WuberDB)==before)
end

local function filterTest()
    local w=world(true)
    local r=login(w,false,true)
    local before=snapshot(r.env.WuberDB)
    r:slash("/wuber private SM")
    click(r,"quietTools")
    local function tap(id)
        local b=assert(r.W.UI.controls[id])
        assert(r:clickOn(b)==b)
        assert(#w.errors==0,table.concat(w.errors,"\n"))
    end
    -- Filter is a separate, explicit session choice. Refuse unsupported API pairs.
    local remove=r.api.ChatFrame_RemoveMessageEventFilter
    r.api.ChatFrame_RemoveMessageEventFilter=nil
    tap("filterRepeats")
    assert(not next(r.chatFilters))
    r.api.ChatFrame_RemoveMessageEventFilter=remove
    tap("filterRepeats")
    local event="CHAT_MSG_CHANNEL"
    local filters=r.chatFilters[event]
    assert(filters and #filters==1)
    local function view(id,sender,body,zone,label)
        return filters[1](r.env.ChatFrame1,event,body or offer,sender or driverName,"","","","",zone or 42,6,label or "Services",0,id)
    end
    assert(not view(1) and not view(1))
    assert(view(2) and view(2) and not view(1),"Inconsistent decisions for the same line across frames")
    assert(not view(3,driverName,"WTS summons to SM, 2g"))
    assert(not view(4,"Mira Water"))
    assert(not view(5,driverName,offer,2,"Trade"))
    assert(view(6,driverName,offer,2,"Trade"))
    for n=7,8 do
        assert(not view(n,riderName))
        assert(not view(n,driverName,"LF summoner to SM"))
        assert(not view(n,driverName,"WTS summons SM?",42,"Services"))
        assert(not view(n,driverName,offer,0,"Services"))
        assert(not view(n,driverName,offer,1,"General"))
    end
    assert(not filters[1](nil,"CHAT_MSG_WHISPER",offer,driverName,"","","","",42,6,"Services",0,9))
    -- Also exercise the actual chat-frame dispatch path, independent of the Live reader.
    local function visible(text,id,expected)
        local prior=#r.chatShown
        r:chatEvent(event,text,"Robin Hood","","","","",42,6,"Services",0,id)
        assert(#r.chatShown==prior+expected)
        assert(not r.W.Services.Route() and #r.W.Services.List(w.time)==0)
    end
    visible(offer,60,1)
    visible(offer,61,0)
    visible("LF summon to SM",62,1)
    visible("LF summon to SM",63,1)
    tap("close")
    assert(view(10),"Explicit repeat filter should remain active while closed")
    w:advance(45.5)
    assert(not view(11) and view(12))
    r:slash("/wuber private SM")
    tap("quietTools")
    tap("filterRepeats")
    assert(#filters==0)
    tap("filterRepeats")
    assert(#filters==1 and not view(13))
    tap("filterRepeats")
    assert(#filters==0)
    assert(snapshot(r.env.WuberDB)==before)
    assert(#w.errors==0 and #w.whispers==0 and #(w.chatPosts or {})==0 and #w.macros==0)
end

quietControls()
ignoreAndLimits()
filterTest()
driverReplies()
consent()
privatePair()
paired()
expiration()
slots()
stale()
unavailable()
interruption()
drafts(true)
drafts(false)
for _,spec in ipairs({{"enUS",1280,720},{"enUS",390,412},{"deDE",1024,768},{"frFR",1024,768},
    {"esMX",1024,768},{"esES",1024,768},{"ptBR",1024,768},{"ruRU",1024,768},
    {"zhCN",1024,768},{"zhTW",1024,768},{"koKR",1024,768}}) do layout(unpack(spec)) end
assert(not next(registered),"Secure visibility registration leaked")
print("PASS private whispers and Services opt-in, two-client requests, secure clicks, drafts, interruptions, expiry, privacy and 11 layouts")
