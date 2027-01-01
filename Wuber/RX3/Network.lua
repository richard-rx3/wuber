-- SPDX-License-Identifier: GPL-3.0-only
-- Opt-in, on-demand availability. Wire owns the transport. No chat body,
-- payment, helper identity, inventory, coordinates or standing roster here.
local _,W=...
local B=W.Module("RX3.Network",{"RX3.Live","RX3.Wire","RX3.Readiness"})
W.Board=B
local S,R,L,U,T=W.Services,W.Request,W.Live,W.UI,W.Travel
local Ready,Wire=W.Readiness,W.Wire
local SEARCH,WINDOW,TTL,SHIFT=12,10,45,900
-- Four drivers to a page. HOLD keeps a click meant for one driver off the next.
local PAGE,HOLD=4,.65
local ids={}
for id,p in ipairs(T.places) do ids[p]=id end
local ctx
-- Cooldowns outlive navigation. No personal data is written to SavedVariables.
local nextSearch,serial=0,0
local replies={}
local function remaining(now)
    return math.max(0,math.ceil(nextSearch-now))
end
local function visible(tab)
    return ctx and U.tab==tab and U.Visible() and not InCombatLockdown()
end
function B.Active() return ctx~=nil end
function B.IsDriver() return ctx and ctx.driver or false end
function B.OnDuty() return ctx and ctx.started~=nil or false end
function B.Detach()
    if ctx then Wire.Stop() ctx=nil end
end
local function reset(place,driver,queue,minutes)
    ctx={place=place,driver=driver==true,queue=queue or 0,minutes=minutes or 2,
        rows={},seen={},page=1,draft=not R.Available(),served={}}
    W.view.place=place
end
function B.Open(query,driver)
    if InCombatLockdown() then return end
    if W.Discovery.Active() then
        W.Show("Drivers","Finish or cancel the simulation before going live.")
        return
    end
    local place
    if query and query~="" then place=T.Find(query)
    else place=W.view.place or T.Find("SM") end
    L.Stop()
    reset(place,driver)
    W.Show("Board",not place and "Choose an exact destination, then tap Set." or nil)
end
function B.Join()
    if not visible("Board") or ctx.sent then return end
    if U.controls.boardPlace then U.controls.boardPlace:ClearFocus() end
    U.Message(Wire.Join())
end
-- Updating a queue must not discard pending riders or extend this shift.
-- A search during an edit still gets the last saved estimate.
function B.Edit()
    if not visible("Live") or not B.OnDuty() then return end
    ctx.edit={queue=ctx.queue,minutes=ctx.minutes}
    U.Draw()
end
function B.Editing()
    return ctx and ctx.edit
end
function B.Finish(save)
    if not visible("Live") or not B.Editing() then return end
    if save then ctx.queue,ctx.minutes=ctx.edit.queue,ctx.edit.minutes end
    ctx.edit=nil
    U.Draw(save and "Wait updated for new searches. Existing results expire after 45s." or nil)
end
function B.Resolve(text)
    if not visible("Board") or ctx.sent then return end
    local p=T.Find(text)
    if p~=ctx.place then ctx.confirmation=nil end
    ctx.place,W.view.place=p,p
    U.Draw(not p and "No exact match. Try SM or choose a full destination in Ride." or nil)
end
local function unchanged()
    local field=U.controls.boardPlace
    if not field then return ctx.sent~=nil end
    local value=field:GetText()
    if ctx.place and T.Find(value)==ctx.place then return true end
    B.Resolve(value)
    if ctx.place then U.Message("Destination changed. Check it before continuing.") end
    return false
end
local function readiness()
    local ready=Ready.Check(ctx.place,ctx.confirmation)
    if not ready.confirmed then ctx.confirmation=nil end
    return ready
end
function B.Adjust(queue,minutes)
    local data=B.Editing()
    if data then
        if not visible("Live") then return end
    else
        if not visible("Board") or not ctx.driver or not unchanged() then return end
        data=ctx
    end
    if Ready.Estimate(data.queue+queue,data.minutes+minutes) then
        data.queue,data.minutes=data.queue+queue,data.minutes+minutes
        U.Draw()
    else U.Message("Set 0–9 riders ahead and 1–10 minutes per summon.") end
end
function B.Confirm()
    if not visible("Board") or not ctx.driver or not unchanged() then return end
    local reason
    if ctx.confirmation then ctx.confirmation=nil
    else ctx.confirmation,reason=Ready.Confirm(ctx.place) end
    U.Draw(reason)
end
local function endReason(now)
    if now<ctx.started or now-ctx.started>=SHIFT then return "15-minute shift ended." end
    local ok,reason=Wire.Status()
    if not ok then return reason end
    local state=readiness()
    if not state.ready then return state.reason end
end
local function answering(now)
    return visible("Live") and B.OnDuty() and S.Route()==ctx.place and
        S.Listening() and L.Duty()=="Available" and not endReason(now)
end
function B.CanReceive(sender)
    local now=GetTime()
    return answering(now) and (ctx.served[sender:lower()] or 0)>now
end
function B.ShiftInfo()
    return "Online · "..Ready.Describe(ctx.queue,ctx.minutes)..". Accept drafts a reply. Enter sends it."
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
    local sent,reason=Wire.Reply(sender,query..":"..ctx.queue..":"..ctx.minutes)
    if sent then ctx.served[key]=now+60
    else U.Message(reason) end
end
function B.Online()
    if not visible("Board") or not ctx.driver or not unchanged() then return end
    local check=readiness()
    if not check.ready then U.Draw(check.reason) return end
    local me=L.PlayerName()
    if not me then U.Message("Could not verify your character. Try after loading.") return end
    local ok,reason=Wire.Start(onFind,nil)
    if not ok then U.Draw(reason) return end
    ok,reason=L.StartShift(ctx.place)
    if not ok then Wire.Stop() U.Draw(reason) return end
    ctx.me,ctx.started=me:lower(),GetTime()
    W.Show("Live",B.ShiftInfo())
end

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
    ctx.rows[index]={name=name,place=ctx.place,queue=q,minutes=m,eta=eta,at=now,
        slot=(index-1)%PAGE+1,index=index}
    if not ctx.pick then choose(ctx.rows[index],now) end
    ctx.dirty=true
end
local function clearSearch()
    Wire.Stop()
    S.Stop()
    R.Clear()
    ctx.query,ctx.sent,ctx.page,ctx.rows,ctx.seen=nil,nil,1,{},{}
    ctx.dirty,ctx.notice,ctx.untilTime=nil,nil,nil
    ctx.pick,ctx.hold=nil,nil
end
function B.Find()
    if not visible("Board") or ctx.driver or not unchanged() then return end
    local now=GetTime()
    if remaining(now)>0 then U.Message("Wait "..remaining(now).."s to search again.") return end
    clearSearch()
    local me=L.PlayerName()
    if not me then U.Draw("Could not verify your full character name.") return end
    local ok,reason=Wire.Start(nil,onReply)
    if not ok then U.Draw(reason) return end
    if not S.Start(ctx.place) then clearSearch() U.Draw("Check your destination.") return end
    serial=serial%999+1
    local nonce=math.floor(now*1000)%999999000+serial
    ctx.query=tostring(nonce)..":"..ids[ctx.place]
    ctx.me,ctx.sent=me:lower(),now
    nextSearch=now+SEARCH
    ok,reason=Wire.Find(ctx.query)
    if not ok then clearSearch() U.Draw(reason) return end
    U.Draw()
end
local function current(row,now)
    return row and visible("Board") and ctx.sent and ctx.rows[row.index]==row and
        row.place==S.Route() and now>=ctx.sent and now-ctx.sent<TTL and not S.IsIgnored(row.name)
end
local function active(row,now)
    return current(row,now) and math.ceil(row.index/PAGE)==ctx.page
end
local function pageCount()
    return math.max(1,math.ceil(#ctx.rows/PAGE))
end
local function picked(now)
    local row=ctx.pick and ctx.rows[ctx.pick]
    if row and current(row,now) then return row end
end
function B.Pick(row)
    if not active(row,GetTime()) then U.Draw("Result expired.") return end
    if ctx.pick==row.index then return end
    ctx.pick,ctx.hold=row.index,nil
    U.Draw(ctx.notice)
end
local function signature(hint,ready,now)
    return hint..":"..(ready and (ready.reason..":"..tostring(ready.shards)) or "")..":"..remaining(now)
end
function B.State()
    local now=GetTime()
    local connected,hint=Wire.Status()
    local ready=ctx.driver and readiness() or nil
    ctx.signature=signature(hint,ready,now)
    local age=ctx.sent and math.max(0,math.floor(now-ctx.sent))
    local state={driver=ctx.driver,place=ctx.place,queue=ctx.queue,minutes=ctx.minutes,
        ready=ready,confirmed=ready and ready.confirmed or false,connected=connected,hint=hint,
        searched=ctx.sent~=nil,age=age,remaining=remaining(now),rows={},draft=ctx.draft,
        page=ctx.page,pages=pageCount(),found=0}
    if connected then
        for _,row in ipairs(ctx.rows) do
            if active(row,now) then state.rows[#state.rows+1]=row end
            if current(row,now) then state.found=state.found+1 end
        end
        state.pick=picked(now)
    end
    return state
end
function B.Ignore(row)
    local now=GetTime()
    if not current(row,now) then U.Draw("Result expired.") return end
    if (ctx.hold or 0)>now then return end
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
        if nextRow then ctx.page=math.ceil(nextRow.index/PAGE) end
    end
    U.Draw("Hidden for this login. Use Quiet tools to undo.")
end
function B.Mode()
    if not visible("Board") or not ctx.sent then return end
    if not R.Available() then U.Message("Use Draft and press Enter on this client.") return end
    ctx.draft=not ctx.draft
    U.Draw()
end
function B.Page(delta)
    if not visible("Board") or not ctx.sent then return end
    ctx.page=(ctx.page-1+delta)%pageCount()+1
    U.Draw()
end
-- One Request for the page. It always names the driver it will whisper.
-- Return the actual mode so even a failed secure bind shows Draft instructions.
function B.Request(x,y,w,h)
    local now=GetTime()
    local row=picked(now)
    local function face(title,sub,style,id,fn,hint)
        local b=U.Pill(id or "requestOff",x,y,w,h,"",fn or function() end,style,hint)
        U.Pair(b,title,sub,5,style=="gold" and "ink" or "muted",style=="gold" and "ink" or "muted",true)
        b.fill:SetRadius(math.min(h/2,20))
        return b
    end
    if not row then
        face("Request",now-ctx.sent<WINDOW and "No driver picked yet" or "Search again below","card",
            nil,nil,"Pick a driver first.")
        return ctx.draft
    end
    local tail=", about "..row.eta.." min"
    local function named(t) return U.Shorten(t,(row.name:gsub("-"," ")),tail,w-15) end
    local wait=math.ceil(L.Cooling(row.name,now))
    if wait>0 or (ctx.hold or 0)>now then
        local b=face(wait>0 and "Wait "..wait.."s" or "Request a summon","","card",nil,nil,
            "One whisper at a time. This opens again by itself.")
        b.sub:SetText(named(b.sub))
        return ctx.draft
    end
    local function valid()
        local t=GetTime()
        return picked(t)==row and (ctx.hold or 0)<=t and L.Cooling(row.name,t)==0 and Wire.Status()
    end
    local function asked(draft)
        L.Asked(row,draft)
        ctx.notice=draft and "Draft opened. Enter sends it. Escape discards it."
            or "Whisper attempted. Check your chat."
        ctx.untilTime=GetTime()+6
        U.Draw(ctx.notice)
    end
    if not ctx.draft then
        local b=R.Bind(1,x,y,w,h,row,valid,function() asked(false) end,true,
            {title="Request a summon",sub=" ",fill="gold",ink="ink"})
        if b then b.sub:SetText(named(b.sub)) return false end
        -- A timer must never turn a visible draft into a one-click action.
        ctx.draft=true
    end
    local b=face("Draft a whisper","","gold","request1",function()
        if not valid() then U.Draw("Result unavailable. Search again.") return end
        if R.Draft(row.name,row.place,false) then asked(true)
        else U.Message("Chat unavailable. Check your chat settings.") end
    end,"Opens a whisper in chat. Enter sends it.")
    b.sub:SetText(named(b.sub))
    return true
end

-- Local clock only. No retries, passive polling of players or heartbeats.
local ticker=CreateFrame("Frame")
local elapsed=0
ticker:SetScript("OnUpdate",function(_,dt)
    if not ctx and not next(replies) then return end
    elapsed=elapsed+dt
    if elapsed<.25 then return end
    elapsed=0
    local now=GetTime()
    prune(now)
    if not ctx or not U.Visible() or InCombatLockdown() then return end
    if ctx.started then
        local reason=endReason(now)
        if reason then W.Show("Drive","Offline. "..reason) end
        return
    end
    if not visible("Board") or U.frame.moving then return end
    local connected,hint=Wire.Status()
    if ctx.sent then
        if not connected or now<ctx.sent then clearSearch() U.Draw(hint) return end
        local age=math.floor(now-ctx.sent)
        if age>=WINDOW and ctx.query then Wire.Stop() ctx.query=nil end
        if age>=TTL and #ctx.rows>0 then
            ctx.rows,ctx.seen,ctx.page,ctx.dirty={},{},1,true
            ctx.pick,ctx.hold=nil,nil
        end
        if ctx.hold and now>=ctx.hold then ctx.hold,ctx.dirty=nil,true end
        if ctx.untilTime and now>=ctx.untilTime then ctx.notice,ctx.untilTime=nil,nil end
        -- Redraw only when answers or displayed countdowns change.
        if ctx.dirty or ctx.age~=math.min(age,TTL) then
            ctx.age,ctx.dirty=math.min(age,TTL),nil
            U.Draw(ctx.notice)
        end
    else
        local entry=U.controls.boardPlace
        local updated=signature(hint,ctx.driver and readiness(),now)
        if entry and (entry:HasFocus() or entry:GetText()~=(ctx.place and ctx.place.name or "")) then return end
        if (ctx.signature and updated~=ctx.signature) or (U.controls.joinBoard~=nil)==connected then U.Draw() end
    end
end)
