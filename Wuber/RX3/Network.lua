-- SPDX-License-Identifier: GPL-3.0-only
-- Module: RX3.Network
-- Opt-in, on-demand availability. Wire owns the transport. No chat body,
-- payment, helper identity, inventory, coordinates or standing roster here.
-- This is the model. RX3.Ride and RX3.Drive draw it, in either layout.
local _,W=...
local B=W.Module("RX3.Network",{"RX3.Live","RX3.Wire","RX3.Readiness","RX3.Art"})
W.Board=B
local S,R,L,U,T=W.Services,W.Request,W.Live,W.UI,W.Travel
local Ready,Wire,Art=W.Readiness,W.Wire,W.Art
local SEARCH,WINDOW,TTL,SHIFT=12,10,45,900
-- HOLD keeps a click meant for one driver off the next.
local HOLD=.65
B.WINDOW,B.TTL,B.SHIFT,B.HOLD=WINDOW,TTL,SHIFT,HOLD
local ids={}
for id,p in ipairs(T.places) do ids[p]=id end
-- ctx is one search or one shift. setup, ask and ended outlive it in memory.
local ctx,ask,ended
local setup={queue=0,minutes=2}
local draftMode
-- Cooldowns outlive navigation. No personal data is written to SavedVariables.
local nextSearch,serial=0,0
local replies={}
local function remaining(now)
    return math.max(0,math.ceil(nextSearch-now))
end
-- The page a player can see it from. A sheet on top (Theme Studio, Help, Quiet
-- tools) leaves U.tab alone, so a search or shift under it carries on.
local function visible(tab)
    return ctx and U.tab==tab and U.Visible() and not InCombatLockdown()
end
local function on(tab) return U.tab==tab and U.Visible() and not InCombatLockdown() end
-- Six rows fit in the window, four on the phone.
local function perPage() return U.Square() and 6 or 4 end
function B.Active() return ctx~=nil end
function B.IsDriver() return ctx and ctx.driver or false end
function B.OnDuty() return ctx and ctx.started~=nil or false end

---------------------------------------------------------------------------
-- How a shift ended, in numbers only
---------------------------------------------------------------------------
-- The first reason given wins: combat also hides the window.
function B.Why(key,words)
    if B.OnDuty() and not ctx.why then ctx.why,ctx.words=key,words end
end
function B.Note(what,name)
    if not B.OnDuty() then return end
    local log=ctx.log
    if what=="asked" then log.asked=log.asked+1 log.open[name]=true
    elseif what=="answered" then log.answered=log.answered+1 log.open[name]=nil
    else log.open[name]=nil end
end
function B.Ended() return ended end
function B.ClearEnded() ended=nil end
function B.Detach()
    if not ctx then return end
    if ctx.started then
        local left=math.max(0,math.min(SHIFT,SHIFT-(GetTime()-ctx.started)))
        local open=0
        for _ in pairs(ctx.log.open) do open=open+1 end
        ended={why=ctx.why or "stop",words=ctx.words,minutes=math.floor((SHIFT-left)/60),left=left/SHIFT,
            asked=ctx.log.asked,answered=ctx.log.answered,open=open}
        setup.confirmation=nil
    end
    Wire.Stop()
    ctx=nil
end
local function reset(place,driver)
    ctx={place=place,driver=driver==true,rows={},seen={},page=1,served={},log={asked=0,answered=0,open={}}}
    W.view.place=place
end
-- A confirmation is for now and here. Leaving the Drive page drops it.
function B.Unconfirm() setup.confirmation=nil end

---------------------------------------------------------------------------
-- Places and the channel
---------------------------------------------------------------------------
local function setPlace(p)
    if p~=W.view.place then setup.confirmation=nil end
    W.view.place,W.view.query=p,p.name
end
-- Typed words: one exact place or nickname, else the only match. Nothing is sent.
function B.Resolve(text)
    text=text or ""
    local p=T.Find(text)
    if not p and text:find("%S") then
        local found=T.Search(text)
        if #found==1 then p=found[1]
        elseif #found>1 then return nil,#found.." places match. Pick one under All places." end
    end
    if not p then return nil,"No place by that name. Nothing was sent." end
    return p
end
function B.SetPlace(text)
    if B.OnDuty() then return end
    local p,why=B.Resolve(text)
    if not p then U.Message(why) return end
    setPlace(p)
    U.Draw(p.name.." is set. Nothing was sent.")
    return true
end
-- Use the words in the box if they name one place. Never act on the old one.
local function typed()
    local q=W.view.query
    if W.view.place and (q==nil or q=="" or q==W.view.place.name) then return W.view.place end
    local p,why=B.Resolve(q)
    if not p then U.Message(why) return end
    setPlace(p)
    return p
end
function B.Open(query,driver)
    if InCombatLockdown() then return end
    if W.Discovery.Active() then
        W.Show("Drivers","Finish or cancel the simulation before going live.")
        return
    end
    if B.OnDuty() then W.Show("Drive","End your shift first.") return end
    L.Stop()
    local p=T.Find("SM")
    if query and query~="" then p=T.Find(query) else p=W.view.place or p end
    if p then setPlace(p) else W.view.query=query end
    if driver then ended=nil end
    W.Show(driver and "Drive" or "Home",not p and "No exact match. Pick one under All places." or nil)
end
function B.Join()
    if not (on("Home") or on("Drive")) then return end
    U.Message(Wire.Join())
end
function B.Connected() return Wire.Status() end

---------------------------------------------------------------------------
-- Driver
---------------------------------------------------------------------------
local function readiness()
    local ready=Ready.Check(ctx and ctx.place or W.view.place,setup.confirmation)
    if not ready.confirmed then setup.confirmation=nil end
    return ready
end
function B.Setup()
    return {queue=setup.queue,minutes=setup.minutes,eta=Ready.Estimate(setup.queue,setup.minutes),
        place=ctx and ctx.place or W.view.place,ready=readiness(),parts=Ready.Parts(),connected=Wire.Status(),
        started=ctx and ctx.started}
end
-- Before and during a shift. New searches see it at once. A shift, its riders
-- and its clock are left alone.
function B.Adjust(queue,minutes)
    if not on("Drive") and not (visible("Live") and B.OnDuty()) then return end
    if Ready.Estimate(setup.queue+queue,setup.minutes+minutes) then
        setup.queue,setup.minutes=setup.queue+queue,setup.minutes+minutes
        U.Draw()
        return true
    end
    U.Message("Set 0–9 riders ahead and 1–10 minutes per summon.")
end
function B.Confirm()
    if not on("Drive") or not typed() then return end
    local reason
    if setup.confirmation then setup.confirmation=nil
    else setup.confirmation,reason=Ready.Confirm(W.view.place) end
    U.Draw(reason)
end
local function endReason(now)
    if now<ctx.started or now-ctx.started>=SHIFT then return "time" end
    local ok,reason=Wire.Status()
    if not ok then return "ready",reason end
    local state=readiness()
    if not state.ready then return "ready",state.reason end
end
local function answering(now)
    return visible("Live") and B.OnDuty() and S.Route()==ctx.place and
        S.Listening() and L.Duty()=="Available" and not endReason(now)
end
function B.CanReceive(sender)
    local now=GetTime()
    return answering(now) and (ctx.served[sender:lower()] or 0)>now
end
local function prune(now)
    for name,untilTime in pairs(replies) do
        if untilTime<=now then replies[name]=nil end
    end
    if B.OnDuty() then
        for name,untilTime in pairs(ctx.served) do
            if untilTime<=now then ctx.served[name]=nil end
        end
    end
end
local function onFind(sender,query)
    local now=GetTime()
    local token,id=query:match("^([1-9]%d*):([1-9]%d*)$")
    if not token or #token>9 or not B.OnDuty() or id~=tostring(ids[ctx.place]) then return end
    local key=S.Name(sender):lower()
    if key==ctx.me or (replies[key] or 0)>now then return end
    prune(now)
    local count=0
    for _ in pairs(replies) do count=count+1 end
    if count>=8 or not answering(now) then return end
    replies[key]=now+10
    local sent,reason=Wire.Reply(sender,query..":"..setup.queue..":"..setup.minutes)
    if sent then ctx.served[key]=now+60
    else U.Message(reason) end
end
function B.Online()
    if not on("Drive") or ctx or not typed() then return end
    local check=readiness()
    if not check.ready then U.Draw(check.reason) return end
    local me=L.PlayerName()
    if not me then U.Message("Could not verify your character. Try after loading.") return end
    reset(W.view.place,true)
    local ok,reason=Wire.Start(onFind,nil)
    if not ok then ctx=nil U.Draw(reason) return end
    ok,reason=L.StartShift(ctx.place)
    if not ok then Wire.Stop() ctx=nil U.Draw(reason) return end
    ctx.me,ctx.started=me:lower(),GetTime()
    ended=nil
    W.Motion.Forget("ring")
    W.Motion.Mark("island")
    W.Show("Live")
    Art.Fly(188,490,188,22,90)
end
-- Take the shift down and show why. Anything that hides Wuber does the same on its way out.
function B.End(key,words)
    if not B.OnDuty() then return end
    B.Why(key,words)
    L.Stop()
    W.Motion.Mark("ended")
    U.dir=0
    W.Show("Drive")
end

---------------------------------------------------------------------------
-- Rider
---------------------------------------------------------------------------
-- The player's pick. The first reply starts it. Later replies never move it.
local function choose(row,now)
    ctx.pick=row and row.index or nil
    ctx.hold=row and now+HOLD or nil
end
-- All results belong to a single player-initiated query. A response must
-- match both the local request number and the exact catalogue destination.
-- Rows never move while clickable, even when ignored or another driver replies.
local function onReply(sender,payload)
    local now=GetTime()
    if not visible("Board") or not ctx.sent or now<ctx.sent or now-ctx.sent>=WINDOW or
        S.Route()~=ctx.place or #ctx.rows>=18 then return end
    local query,q,m=payload:match("^(%d+:%d+):(%d):([1-9]%d?)$")
    if query~=ctx.query then return end
    local name=S.Name(sender)
    local key=name:lower()
    if key==ctx.me or ctx.seen[key] then return end
    q,m=tonumber(q),tonumber(m)
    local eta=Ready.Estimate(q,m)
    if not eta then return end
    ctx.seen[key]=true
    local index=#ctx.rows+1
    local taken={}
    for _,r in ipairs(ctx.all) do taken[#taken+1]=r.angle end
    local row={name=name,label=(name:gsub("-"," ")),place=ctx.place,queue=q,minutes=m,eta=eta,at=now,index=index,
        angle=Art.Free(taken,Art.Angle(eta))}
    ctx.rows[index],ctx.all[index]=row,row
    if not ctx.pick then choose(row,now) end
    W.Motion.Mark("imp letter")
    Art.Hop("imp",150)
    ctx.dirty,ctx.soon=true,true
end
local function clearSearch()
    Wire.Stop()
    S.Stop()
    R.Clear()
    ctx=nil
end
function B.Find()
    if not (on("Home") or visible("Board")) or B.OnDuty() then return end
    local place=typed()
    if not place then return end
    local now=GetTime()
    if remaining(now)>0 then U.Message("Searches are 12 seconds apart.") return end
    local joined,hint=Wire.Status()
    if not joined then U.Message(hint) return end
    L.Stop()
    local me=L.PlayerName()
    if not me then W.Show("Home","Could not verify your full character name.") return end
    reset(place,false)
    ctx.all={}
    local ok,reason=Wire.Start(nil,onReply)
    if ok and not S.Start(place) then ok,reason=false,"Check your destination." end
    if not ok then clearSearch() W.Show("Home",reason) return end
    serial=serial%999+1
    local nonce=math.floor(now*1000)%999999000+serial
    ctx.query=tostring(nonce)..":"..ids[place]
    ctx.me,ctx.sent=me:lower(),now
    nextSearch=now+SEARCH
    ok,reason=Wire.Find(ctx.query)
    if not ok then clearSearch() W.Show("Home",reason) return end
    W.view.asked=nil
    W.Motion.Mark("find")
    W.Motion.Mark("island")
    Art.Hop("imp",260)
    W.Motion.Unmark("imp letter")
    W.Show("Board")
end
local function current(row,now)
    return row and visible("Board") and ctx.sent and ctx.rows[row.index]==row and
        row.place==S.Route() and now>=ctx.sent and now-ctx.sent<TTL and not S.IsIgnored(row.name)
end
local function pageOf(index) return math.ceil(index/perPage()) end
local function active(row,now)
    return current(row,now) and pageOf(row.index)==ctx.page
end
local function pageCount()
    return math.max(1,pageOf(#ctx.rows))
end
local function picked(now)
    local row=ctx.pick and ctx.rows[ctx.pick]
    if row and current(row,now) then return row end
end
function B.Pick(row)
    if not current(row,GetTime()) then U.Draw("Result expired.") return end
    if ctx.pick==row.index then return end
    ctx.page=pageOf(row.index)
    ctx.pick,ctx.hold=row.index,nil
    Art.Hop("imp",70)
    U.Draw()
end
-- rows: live drivers on this page. all: every place on this page in order, with
-- false where the player ignored someone, and old rows after they expire.
function B.State()
    local now=GetTime()
    local connected,hint=Wire.Status()
    local state={place=ctx and ctx.place or W.view.place,connected=connected,hint=hint,searched=false,
        remaining=remaining(now),rows={},all={},draft=B.Draft(),page=1,pages=1,found=0,total=0}
    if not ctx or not ctx.sent then return state end
    ctx.page=math.min(ctx.page,pageCount())
    state.searched,state.sent=true,ctx.sent
    state.age=math.max(0,math.floor(now-ctx.sent))
    state.page,state.pages,state.total=ctx.page,pageCount(),#ctx.rows
    local per=perPage()
    for i=(ctx.page-1)*per+1,math.min(#ctx.rows,ctx.page*per) do
        local row=ctx.rows[i]
        if row then row.slot=(i-1)%per+1 end
        state.all[#state.all+1]=row
    end
    for _,row in ipairs(ctx.rows) do
        if active(row,now) then state.rows[#state.rows+1]=row end
        if current(row,now) then state.found=state.found+1 end
    end
    state.pick=picked(now)
    state.every=ctx.rows
    state.answered=0
    for _,row in ipairs(ctx.rows) do if row then state.answered=state.answered+1 end end
    return state
end
function B.Ignore(row)
    local now=GetTime()
    if not current(row,now) then U.Draw("Result expired.") return end
    -- On the phone a new name slides under the pointer, so it waits first.
    if not U.Square() and (ctx.hold or 0)>now then return end
    if not S.Ignore(row.name) then U.Message("Ignore list full. Open Quiet tools to undo.") return end
    ctx.rows[row.index]=false
    if ctx.pick==row.index then
        -- The next driver on this page, or the first one left.
        local nextRow
        for _,r in ipairs(ctx.rows) do
            if active(r,now) then nextRow=r break end
        end
        for _,r in ipairs(ctx.rows) do
            if not nextRow and current(r,now) then nextRow=r end
        end
        choose(nextRow,now)
        if nextRow then ctx.page=pageOf(nextRow.index) end
    end
    U.Draw(row.label," is hidden. Undo it in Quiet tools.")
end
function B.Draft()
    if draftMode==nil then return not R.Available() end
    return draftMode
end
function B.Mode()
    if not (on("Home") or visible("Board")) then return end
    if not R.Available() then U.Message("Use Draft and press Enter on this client.") return end
    draftMode=not B.Draft()
    U.Draw()
end
function B.Page(delta)
    if not visible("Board") or not ctx.sent then return end
    ctx.page=(ctx.page-1+delta)%pageCount()+1
    U.Draw()
end

---------------------------------------------------------------------------
-- Request. One click, one whisper to the name on the button.
---------------------------------------------------------------------------
function B.Ask() return ask end
function B.ClearAsk() ask=nil L.Watch(nil) end
local function allowed(row)
    local t=GetTime()
    return current(row,t) and (U.Square() or picked(t)==row) and L.Cooling(row.name,t)==0 and Wire.Status()
        and (U.Square() and t-row.at>=HOLD or not U.Square() and (ctx.hold or 0)<=t)
end
-- Runs just before the click sends, so the whisper the game reports back can be matched.
local function arm(row,draft)
    return function()
        ask={name=row.name,label=row.label,queue=row.queue,minutes=row.minutes,eta=row.eta,place=row.place,
            at=GetTime(),draft=draft}
        L.Watch(ask)
    end
end
local function asked(row,x,y)
    return function()
        if not ask or ask.name~=row.name then return end
        L.Cool(row.name)
        W.view.asked=true
        U.dir=1
        U.Draw()
        Art.Fly(x,y,76,140,-70)
    end
end
-- Why this driver can't be asked right now: seconds left, or the short guard.
local function closed(row,now)
    local wait=math.ceil(L.Cooling(row.name,now))
    if wait>0 then return wait end
    if U.Square() then return now-row.at<HOLD and 0 or nil end
    return (ctx.hold or 0)>now and 0 or nil
end
-- Binds secure button i for one driver. look says how it reads. Returns the real
-- mode: a button that can't be secured becomes a Draft, and says so.
local function bind(i,row,x,y,w,h,look,plain)
    local function valid() return allowed(row) end
    local done=asked(row,x+w/2,y+h/2)
    if not B.Draft() then
        look.arm=arm(row,false)
        local b=R.Bind(i,x,y,w,h,row,valid,done,true,look)
        if b then return b end
        -- A timer must never turn a visible draft into a one-click action.
        draftMode=true
    end
    return plain(function()
        if not valid() then U.Draw("Result unavailable. Search again.") return end
        if R.Draft(row.name,row.place,false) then arm(row,true)() done()
        else U.Message("Chat unavailable. Check your chat settings.") end
    end)
end
-- The phone's one button. It always names the driver it will whisper.
function B.Request(x,y,w,h)
    local now=GetTime()
    local row=picked(now)
    local K=W.Kit
    if not row then
        local old=now-ctx.sent>=TTL and #ctx.rows>0
        local over=now-ctx.sent>=WINDOW
        K.Btn("requestOff",x,y,w,h,old and "Results expired" or "Request","gold",{off=true,
            sub=over and "Search again below" or "No driver picked yet",hint="Pick a driver first"})
        return
    end
    local tail=", about "..row.eta.." min"
    local function named(t) return U.Shorten(t,row.label,tail,w-15) end
    local wait=closed(row,now)
    if wait then
        local b=K.Btn("requestOff",x,y,w,h,wait>0 and "Wait "..wait.."s" or "Request a summon","gold",{off=true,
            sub=" ",hint="One whisper at a time. This opens again by itself."})
        named(b.sub)
        return
    end
    local b=bind(1,row,x,y,w,h,{title="Request a summon",sub=" ",fill="gold",ink="ink"},function(fn)
        return K.Btn("request1",x,y,w,h,"Draft a whisper","gold",{sub=" ",act=fn,hint="Opens a whisper in chat. Enter sends it."})
    end)
    named(b.sub)
end
-- The window's table has one for every row.
function B.RowRequest(i,row,x,y,w,h)
    local now=GetTime()
    local K=W.Kit
    local live=current(row,now)
    local wait=live and closed(row,now)
    if not live or wait then
        K.Btn("requestOff"..i,x,y,w,h,wait and wait>0 and "Wait "..wait.."s" or B.Draft() and "Draft" or "Request","accent",
            {off=true,size=12,r=3,hint=live and "One whisper at a time. This opens again by itself." or "Search again first."})
        return
    end
    bind(i,row,x,y,w,h,{title="Request",fill="accent",ink="label",r=3},function(fn)
        return K.Btn("request"..i,x,y,w,h,"Draft","accent",{size=12,r=3,act=fn,hint="Opens a whisper to "..row.label..". Enter sends it."})
    end)
end

-- Local clock only. No retries, passive polling of players or heartbeats.
-- Countdowns on the page belong to the page. This only ends or expires things.
local ticker=CreateFrame("Frame")
local elapsed=0
ticker:SetScript("OnUpdate",function(_,dt)
    if not ctx and not next(replies) then return end
    elapsed=elapsed+dt
    -- A reply shows on the next frame. Everything else can wait for the beat.
    if elapsed<.25 and not (ctx and ctx.soon) then return end
    elapsed=0
    if ctx then ctx.soon=nil end
    local now=GetTime()
    prune(now)
    if not ctx or not U.Visible() or InCombatLockdown() then return end
    if ctx.started then
        local key,words=endReason(now)
        if key then B.End(key,words) end
        return
    end
    if not visible("Board") or U.frame.moving then return end
    local connected,hint=Wire.Status()
    if not connected or now<ctx.sent then clearSearch() W.Show("Home",hint) return end
    local age=now-ctx.sent
    if age>=WINDOW and ctx.query then
        Wire.Stop()
        ctx.query=nil
        if #ctx.rows==0 then ctx.dirty=true Art.Hop("imp",120) end
    end
    if age>=TTL and not ctx.old then ctx.old,ctx.dirty=true,true ctx.pick,ctx.hold=nil,nil end
    if ctx.hold and now>=ctx.hold then ctx.hold,ctx.dirty=nil,true end
    if ctx.dirty then ctx.dirty=nil U.Draw() end
end)
