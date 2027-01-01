-- SPDX-License-Identifier: GPL-3.0-only
-- Only the Request module can compose a whisper. The local, opt-in chat
-- filter is independent of live discovery and never contributes offers.
local _,W=...
local L=W.Module("RX3.Live",{"RX3.Request","RX3.Services","RX3.Pages"})
W.Live=L
local S,R,U,A,T=W.Services,W.Request,W.UI,W.view,W.Travel
local text,button,draw,tell=U.Text,U.Button,U.Draw,U.Message
local events=CreateFrame("Frame")
local private=false
local channel,whisper="CHAT_MSG_CHANNEL","CHAT_MSG_WHISPER"
local outgoing,pendingReply="CHAT_MSG_WHISPER_INFORM",nil
-- Only inspect the next outgoing whisper after an explicit inbox action.
-- The memo is the request's row (recipient, route and receipt time), never chat.
-- Online shifts share the inbox. Only Network may answer a matching query.
-- Do not disturb and Quiet mode are the player's settings and stay on next time.
local duty="Offline"
local function inInbox() return duty~="Offline" end
function L.Dnd() return W.db.dnd==true end
function L.Duty()
    if W.db.dnd then return "Do not disturb" end
    return duty
end

-- Keep one decision for a shared chat line ID. WoW can deliver the same
-- line to several chat windows. Never suppress the first copy in any tab.
local filterOff,filterOwner
local recent={}
local function expireAds(now)
    for i=#recent,1,-1 do
        local age=now-recent[i].time
        if age<0 or age>=45 then table.remove(recent,i) end
    end
end
local function repeats(_,event,body,sender,language,full,other,flags,zone,slot,label,unused,line)
    if not filterOff or event~=channel then return false end
    local name=S.Name(sender)
    if not name or name:lower()==filterOwner then return false end
    local key,where,ad,id=S.AdKey(body,name,zone,slot,label,line)
    if not key then return false end
    local now=GetTime()
    expireAds(now)
    for _,entry in ipairs(recent) do
        if entry.key==key and entry.where==where and entry.ad==ad then
            return entry.id~=id
        end
    end
    if #recent>=96 then table.remove(recent,1) end
    recent[#recent+1]={key=key,where=where,ad=ad,id=id,time=now}
    return false
end

local function playerName()
    local first,last=UnitName("player")
    first,last=W.Plain(first),W.Plain(last)
    if type(first)=="string" and type(last)=="string" then return S.Name(first.." "..last) end
end
L.PlayerName=playerName
function L.Filtering() return filterOff~=nil end
function L.ToggleFilter()
    if filterOff then
        local ok,result=pcall(filterOff,channel,repeats)
        if not ok or result==false then
            draw("Could not disable the chat filter. Reload the UI to reset it.")
            return
        end
        filterOff,filterOwner,recent=nil,nil,{}
        draw("Repeat filter disabled.")
        return
    end
    local util=ChatFrameUtil
    local add=ChatFrame_AddMessageEventFilter or (util and util.AddMessageEventFilter)
    local remove=ChatFrame_RemoveMessageEventFilter or (util and util.RemoveMessageEventFilter)
    local owner=playerName()
    if not owner or type(add)~="function" or type(remove)~="function" then
        draw("Chat filtering unavailable. Nothing changed.")
        return
    end
    local ok,result=pcall(add,channel,repeats)
    if ok and result~=false then
        filterOff,filterOwner=remove,owner:lower()
        draw("Filtering repeated summon ads locally for this login.")
    else draw("Could not enable the repeat filter.") end
end

-- A rider's own request, watched for up to a minute after the click. Only the
-- exact line to that driver ticks it. It means sent, never delivered or read.
local watch
local function listen()
    if pendingReply or watch then return pcall(events.RegisterEvent,events,outgoing) end
    events:UnregisterEvent(outgoing)
    return true
end
function L.Watch(ask)
    watch=ask
    if ask then ask.untilTime=GetTime()+60 end
    return listen()
end
local function clearReply()
    if pendingReply then
        pendingReply=nil
        listen()
    end
end
local function subscribe(event)
    clearReply()
    events:UnregisterEvent(channel)
    events:UnregisterEvent(whisper)
    if event then events:RegisterEvent(event) end
end
local choice,me,draft,dirty,notice,untilTime
-- A rider just asked: show it on the next frame, not the next beat.
local soon
local page,seen,clocks=1,{},{}
-- Shift only: when a place on the list came free, who is in the line, and the last row taken off.
local gaps,lined,leftRow={},{},nil
-- Do not reset cooldowns by switching destinations or reopening Live.
local blocked,dismissed,cleanLimits={},{},false
local function expireLimits(now)
    local changed=false
    cleanLimits=false
    for _,bucket in ipairs({blocked,dismissed}) do
        for name,untilTime in pairs(bucket) do
            if now>=untilTime or now+30<untilTime then bucket[name]=nil changed=true else cleanLimits=true end
        end
    end
    return changed
end
local function limitDismiss(name,now)
    expireLimits(now)
    local count=0
    local earliest,old
    for key,t in pairs(dismissed) do
        count=count+1
        if not earliest or t<earliest then earliest,old=t,key end
    end
    if count>=40 then dismissed[old]=nil end
    cleanLimits=true
    dismissed[name:lower()]=now+30
end
local nextClick=0
local function info(y,msg)
    text(22,y,466,42,msg,13,"muted")
end
local function title(label)
    text(22,128,466,27,label,17,"text",true)
    button("quietTools",352,157,136,28,"Quiet tools",function() U.Sheet("Quiet") end,false,
        "Do not disturb, quiet mode and ignored players. Opens on top.")
end
local function status(msg)
    notice,untilTime=msg,GetTime()+6
    tell(msg)
end
local function stop()
    if W.Board then W.Board.Detach() end
    if S.Route() then subscribe(nil) end
    S.Stop()
    R.Clear()
    L.Watch(nil)
    page,seen,clocks,duty=1,{},{},"Offline"
    gaps,lined,leftRow={},{},nil
    me,dirty,draft,notice,untilTime=nil,nil,nil,nil,nil
end
function L.Stop()
    stop()
    choice,private=nil,false
end
local function current()
    return U.Visible() and U.tab=="Live" and not InCombatLockdown()
end
local function resetList()
    page,seen,clocks=1,{},{}
    gaps,lined,leftRow={},{},nil
    notice,untilTime=nil,nil
end
function L.Open(query,whispersOnly)
    if W.Board.OnDuty() then W.Show("Drive","End your shift first.") return end
    if W.Discovery.Active() then
        W.Show("Drivers","Finish or cancel your simulation before starting a live test.")
        return
    end
    L.Stop()
    private=whispersOnly==true
    if query and query~="" then
        choice=T.Find(query)
    else
        choice=A.place or T.Find("Scarlet Monastery")
    end
    W.Show("Live",not choice and "Choose one exact destination. Use Ride to resolve an ambiguous name." or nil)
end
local function resolve()
    local value=U.controls.livePlace:GetText()
    choice=T.Find(value)
    if choice then draw() else draw("No exact match. Try SM or Ratchet, or pick a place under Ride.") end
end
local function start()
    if not current() or S.Route() then return end
    local p=T.Find(U.controls.livePlace:GetText())
    if not p or p~=choice then resolve() return end
    me=playerName()
    if not me then
        tell("Your full character name is unavailable. Try again after loading.")
        return
    end
    if not S.Start(choice) then
        tell("Could not verify your own name or destination. Live mode is off.")
        return
    end
    A.place=choice
    draft=not R.Available()
    subscribe(private and whisper or channel)
    draw()
end
-- Enter the same private request inbox after an explicit driver check-in.
-- No channel parser or public offers are active during a shift.
function L.StartShift(place)
    me=playerName()
    if not me or not S.Start(place) then
        return false,"Check your full name and destination."
    end
    private,choice,A.place,duty=true,place,place,"Available"
    resetList()
    local listening=not W.db.dnd
    S.InboxOn(listening)
    subscribe(listening and whisper or nil)
    return true
end
local function setDuty(value)
    if not current() or not S.Route() then return end
    if value==duty then return end
    duty=value
    S.Start(choice)
    local listening=inInbox() and duty=="Available" and not W.db.dnd
    S.InboxOn(listening)
    if inInbox() then subscribe(listening and whisper or nil)
    else subscribe(private and whisper or channel) end
    resetList()
    draw()
end
local function inbox()
    setDuty(inInbox() and "Offline" or "Available")
end
function L.ToggleDnd()
    W.db.dnd=not W.db.dnd
    if current() and inInbox() then
        local listening=duty=="Available" and not W.db.dnd
        S.InboxOn(listening)
        subscribe(listening and whisper or nil)
        resetList()
    end
    draw()
end
-- The four parts of the shift switch. DND is the player's setting, the rest are this shift's.
L.DUTIES={"Available","Busy","Away","DND"}
function L.ShiftDuty() return W.db.dnd and 4 or duty=="Busy" and 2 or duty=="Away" and 3 or 1 end
function L.SetShift(i)
    if not current() or not inInbox() or i==L.ShiftDuty() then return end
    if i==4 then L.ToggleDnd() return end
    W.db.dnd=false
    duty="" -- always a change, so the list and the whisper listener start clean
    setDuty(L.DUTIES[i])
end
-- On a shift the row itself is the notice.
local function notify(msg)
    if not W.db.quiet and not W.Board.OnDuty() then status(msg) end
end
events:SetScript("OnEvent",function(_,event,...)
    if event==outgoing and watch and not pendingReply then
        local ask,body,target=watch,...
        if W.Plain(body)==S.Line(ask.place) and S.Name(target)==ask.name then
            ask.seen=true
            L.Watch(nil)
            W.Art.Hop("impA",130)
            if U.Visible() and W.view.asked then draw() end
        end
        return
    end
    if not current() or not S.Route() or not me then return end
    if event==outgoing then
        local row=pendingReply
        clearReply()
        if row and S.NoteReply(row,GetTime(),...) then
            dirty=true
            W.Board.Note("answered",row.name)
            status("Reply sent. Check chat before inviting manually.")
        elseif row then
            status("No exact match. Check your whispers before replying again.")
        end
        return
    end
    local sender=S.Name(select(2,...))
    if not sender or sender:lower()==me:lower() then return end
    if W.Board.OnDuty() and not W.Board.CanReceive(sender) then return end
    local now=GetTime()
    if event==channel and not private and not inInbox() then
        if S.Feed(now,false,...) then
            dirty=true
            notify("New Services post for "..choice.name..". Check the original offer before whispering.")
        end
    elseif event==whisper and S.Listening() then
        if now>=(dismissed[sender:lower()] or 0) and S.Incoming(now,false,...) then
            dirty=true
            W.Board.Note("asked",sender)
            W.Art.Hop("impI",190)
            soon=true
            notify("New request. Accept prepares a private reply. You control all invitations.")
        end
    elseif private and not inInbox() and event==whisper and S.PrivateOffer(now,...) then
        dirty=true
        notify("Private offer received. Check the sender before requesting a summon.")
    end
end)
local function preview()
    title(private and "Private offers" or "Live Services")
    text(22,161,322,22,"DESTINATION OR ALIAS",11,"accent",true)
    U.Field("livePlace",22,189,322,choice and choice.name or "",70,nil,resolve,"Enter SM or a full destination, then press Enter.")
    button("resolve",350,189,138,33,"Find",resolve)
    button("source",22,236,466,33,private and "Switch to Services" or "Switch to private whispers",function()
        choice=T.Find(U.controls.livePlace:GetText())
        private=not private
        draw()
    end)
    info(280,private and "Match offers only from direct whispers. Drivers can turn on the request inbox after enabling. Chat filtering is separate."
        or "Watch new summon offers in the built-in English Services channel. Join in WoW first. Private whispers use a separate setting.")
    info(333,"Rows expire after 90s without a new offer. Leaving clears rows. Cooldowns last up to 30s. Ignored names reset on reload.")
    info(385,"Request attempts one real whisper. Draft lets you review it first. Test with consenting players while policy feedback is pending.")
    button("offline",22,453,206,35,"Simulation",function() W.Show("Drivers") end)
    if choice then
        button("enableLive",234,453,254,35,"Enable live for this view",start,true,"Listen for this destination. Nothing is sent on enable.")
    else
        button("pickLive",234,453,254,35,"Choose in Ride",function() W.Show("Ride") end,true)
    end
    tell("Off by default. Only a player click can start a request. Policy review pending.")
end
local function nowRows(now)
    if inInbox() then return S.Inbox(now) end
    return S.List(now)
end
local function find(name,now)
    for _,row in ipairs(nowRows(now)) do
        if row.name==name then return row end
    end
end
function L.Cooling(name,now)
    return math.max(0,nextClick-now,(blocked[name:lower()] or 0)-now)
end
local function ready(row,now)
    return current() and S.Route()==row.place and not inInbox() and not S.IsIgnored(row.name)
        and L.Cooling(row.name,now)==0 and find(row.name,now)~=nil
end
-- 5 s before the next request to anyone, 30 s before the same driver.
function L.Cool(name)
    local now=GetTime()
    nextClick=now+5
    cleanLimits=true
    blocked[name:lower()]=now+30
end
local function asked(row,isDraft)
    L.Cool(row.name)
    status(isDraft and "Draft opened. Check the name and press Enter to send, or Escape to discard."
        or "Whisper attempted. Check chat. If it failed, choose Draft after the 30s cooldown.")
    draw(notice)
end
local function offer(i,row,y,now)
    text(22,y+3,174,40,(row.name:gsub("-","\n")),12,"text",true)
    local clock=text(198,y+3,61,40,"",11,"muted",false,"CENTER")
    button("ignore"..i,261,y+5,96,35,"Ignore",function()
        if not find(row.name,GetTime()) then draw("Offer expired.") return end
        if S.Ignore(row.name) then
            status("Hidden for this login. Use Quiet tools to undo.")
        else status("Ignore list full. Unignore a driver in Quiet tools.") end
        draw()
    end,false,"Hide "..row.name.." in Wuber for this login. Chat stays visible.")
    clocks[row.name]=clock
    if L.Cooling(row.name,now)>0 then
        text(364,y+5,124,35,"Cooldown",12,"muted",true,"CENTER")
        return
    end
    local function check() return ready(row,GetTime()) end
    if not draft and R.Bind(i,364,y+5,124,35,row,check,function() asked(row,false) end) then return end
    button("request"..i,364,y+5,124,35,"Draft",function()
        if not check() then draw("Offer expired or unavailable. Refresh the list.") return end
        if R.Draft(row.name,row.place,false) then asked(row,true)
        else tell("Chat is unavailable. Whisper the sender manually.") end
    end,true,"Prepare a whisper to "..row.name..". Press Enter to send.")
end
-- Accept only drafts. Enter in WoW chat sends it, Escape throws it away.
function L.Accept(row)
    if not S.CanReply(row,GetTime()) then
        draw("Request expired or already answered.")
        return
    end
    clearReply()
    if R.Draft(row.name,row.place,true) then
        pendingReply=row
        local ok,res=listen()
        if ok and res~=false then
            status("Reply draft only. Enter sends it. Escape leaves the request open.")
        else
            pendingReply=nil
            status("Press Enter to send. This client cannot verify replies. Check chat.")
        end
    else
        status("Could not open chat. Retry or reply manually. No reply confirmed.")
    end
    draw()
end
function L.Dismiss(row)
    if pendingReply and pendingReply.name==row.name then clearReply() end
    if S.Dismiss(row,GetTime()) then limitDismiss(row.name,GetTime()) end
    W.Board.Note("dismissed",row.name)
    for i,name in ipairs(seen) do
        if name==row.name then leftRow={slot=i,label=(row.name:gsub("-"," ")),at=GetTime()} end
    end
    if not W.Board.OnDuty() then status("Removed locally. Repeat requests from this rider pause for 30s.") end
    draw()
end
local function incoming(i,row,y)
    text(22,y+2,205,40,(row.name:gsub("-","\n")),12,"text",true)
    clocks[row.name]=text(228,y+2,52,40,"",11,"muted",false,"CENTER")
    if row.replied then
        text(281,y+4,103,35,"Replied",11,"accent",true,"CENTER")
    else
        button("accept"..i,281,y+5,103,34,"Accept",function() L.Accept(row) end,true,
            "Draft a reply. Only an exact outgoing reply marks this row Replied.")
    end
    button("dismiss"..i,390,y+5,98,34,row.replied and "Done" or "Dismiss",function() L.Dismiss(row) end)
end
local function tickClocks(now,rows)
    for _,r in ipairs(rows) do
        local clock=clocks[r.name]
        if clock then clock:SetText(math.max(0,math.floor(now-r.at)).."s") end
    end
end
-- Keep each sender in its own slot. A disappearing offer cannot move a
-- different person's Request button under the pointer. Refresh compacts.
local function perPage()
    if not W.Board.OnDuty() then return 4 end
    return U.Square() and 5 or 3
end
local function compact(rows)
    seen,gaps={},{}
    for i,r in ipairs(rows) do seen[i]=r.name end
    page=math.min(page,math.max(1,math.ceil(#seen/perPage())))
end
local function sync(rows)
    if #rows==0 then page,seen,gaps=1,{},{} end
    local now,per,shift=GetTime(),perPage(),W.Board.OnDuty()
    local present={}
    for _,row in ipairs(rows) do present[row.name]=row end
    local used={}
    for i,name in ipairs(seen) do
        if present[name] then used[name]=true
        elseif name then seen[i],gaps[i]=false,now end
    end
    for _,r in ipairs(rows) do
        if not used[r.name] then
            local slot=#seen+1
            -- At most 20 active posts. Reuse a gap on a page the player cannot
            -- click now. On a shift a gap a second old is safe to fill as well.
            for i,v in ipairs(seen) do
                if not v and (math.ceil(i/per)~=page or shift and now-(gaps[i] or now)>=1) then slot=i break end
            end
            seen[slot],gaps[slot]=r.name,nil
        end
    end
    page=math.min(page,math.max(1,math.ceil(#seen/per)))
    return present
end
---------------------------------------------------------------------------
-- What the shift page draws
---------------------------------------------------------------------------
function L.Waiting()
    local n=0
    if inInbox() then
        for _,row in ipairs(S.Inbox(GetTime())) do if not row.replied then n=n+1 end end
    end
    return n
end
function L.Riders()
    local now=GetTime()
    local rows=S.Inbox(now)
    local present=sync(rows)
    local per=perPage()
    local out={rows={},count=#rows,page=page,pages=math.max(1,math.ceil(#seen/per)),listening=S.Listening(),gap=false}
    for i,name in ipairs(seen) do
        local row=name and present[name]
        if not row then out.gap=true
        elseif math.ceil(i/per)==page then
            out.rows[(i-1)%per+1]={row=row,label=(name:gsub("-"," ")),at=row.at,replied=row.replied,
                lined=lined[name],drafted=pendingReply~=nil and pendingReply.name==name}
        end
    end
    if leftRow and now-leftRow.at<.2 and math.ceil(leftRow.slot/per)==page then
        out.left={slot=(leftRow.slot-1)%per+1,label=leftRow.label,at=leftRow.at}
    end
    return out
end
function L.AddToLine(row)
    if not lined[row.name] and W.Board.Adjust(1,0) then lined[row.name]=true draw() end
end
function L.CloseGaps() compact(S.Inbox(GetTime())) draw() end
function L.TurnPage(d)
    local last=math.max(1,math.ceil(#seen/perPage()))
    page=(page-1+d)%last+1
    draw()
end
local function live()
    local now=GetTime()
    local rows=nowRows(now)
    local present=sync(rows)
    local isInbox=inInbox()
    local last=math.max(1,math.ceil(#seen/4))
    title(isInbox and "Driver inbox" or private and "Private offers" or "Services offers")
    text(22,159,322,26,choice.name,15,"accent",true)
    button("inboxToggle",22,190,182,31,isInbox and "Off duty / Offers" or "On duty / Inbox",inbox,false,
        isInbox and "Clear requests and return to offers." or "Clear offers and open your local inbox. No status is broadcast.")
    if isInbox then
        button("dnd",210,190,140,31,W.db.dnd and "DND on" or "DND off",L.ToggleDnd,W.db.dnd,
            "Do not disturb pauses new requests and clears the inbox. It does not block WoW chat.")
    else
        button("mode",210,190,140,31,draft and "Draft mode" or "One-click mode",function()
            if not R.Available() then tell("Secure controls unavailable. Use Draft and press Enter.") return end
            draft=not draft
            draw()
        end,false,"Switch between a direct whisper and a draft you send with Enter.")
    end
    button("stopLive",356,190,132,31,"Stop live",function() stop() draw("Listening stopped. Live data cleared.") end)
    clocks={}
    local any=false
    for i=1,4 do
        local y=229+(i-1)*46
        local row=present[seen[(page-1)*4+i]]
        if row then
            any=true
            U.Rect(22,y,466,1,"line")
            if isInbox then incoming(i,row,y) else offer(i,row,y,now) end
        end
    end
    if not any then
        if #rows>0 then info(278,"These entries expired. Press Refresh to bring recent activity into view.")
        elseif isInbox and not S.Listening() then
            info(262,L.Duty().."  /  Inbox paused. WoW whispers still work.")
            info(321,"Choose Available and turn DND off to read new requests. No automatic replies are sent.")
        elseif isInbox then
            info(262,"Waiting for the exact request below. Accept opens a reply draft. Check chat before inviting manually.")
            info(321,S.Line(choice))
        elseif private then
            info(257,"Ask a consenting driver to whisper an offer to you. Only new matching whispers appear here.")
            info(316,"Example offer   /   Summons to "..choice.name..", whisper me")
        else
            info(257,"Waiting for new Services posts. Earlier chat is never imported. Use Quiet tools to change local notices.")
            info(316,"Check that you joined the built-in Services channel. Only supported English summon offers appear here.")
        end
    end
    tickClocks(now,rows)
    button("older",22,417,105,29,"Previous",function() page=math.max(1,page-1) draw() end)
    text(132,417,96,29,page.." / "..last,12,"muted",true,"CENTER")
    button("newer",233,417,112,29,"Next",function() page=math.min(last,page+1) draw() end)
    button("updateRows",351,417,137,29,"Refresh",function() compact(nowRows(GetTime())) draw() end)
    if isInbox then
        for i,label in ipairs({"Available","Busy","Away","Offline"}) do
            button("duty"..i,22+(i-1)*118,454,112,34,label,function()
                if label=="Offline" then stop() draw("Off duty. Live is off.") else setDuty(label) end
            end,duty==label and not W.db.dnd,"Busy, Away and DND pause discovery and clear requests. Offline stops Live.")
        end
    else
        text(22,452,466,39,draft and "Draft opens an editable whisper. Press Enter to send."
            or "Request attempts one whisper. Check chat before joining.",12,"muted")
    end
    U.Tick(function(t) tickClocks(t,nowRows(t)) end)
    tell(notice or (isInbox and (S.Listening() and "Accept drafts a reply. Replied requires a matching sent whisper."
        or "Inbox paused. WoW chat is unchanged.")
        or "Only recent offers. Ignore hides a driver in Wuber for this login."))
end
function W.Pages.Live()
    if W.Board.OnDuty() then W.Pages.Shift() return end
    U.back=function() W.Show("Drivers") end
    if S.Route() then live() else preview() end
end

local elapsed=0
events:SetScript("OnUpdate",function(_,dt)
    if not S.Route() and not cleanLimits and #recent==0 and not watch then return end
    elapsed=elapsed+dt
    if elapsed<.2 and not soon then return end
    elapsed,soon=0,nil
    local now=GetTime()
    if #recent>0 then expireAds(now) end
    if watch and now>=watch.untilTime then
        L.Watch(nil)
        if U.Visible() and W.view.asked then draw() end
    end
    if expireLimits(now) then dirty=true end
    if not S.Route() or not current() or U.frame.moving then return end
    if pendingReply and not S.CanReply(pendingReply,now) then clearReply() end
    local rows=nowRows(now)
    if untilTime and now>=untilTime then notice,untilTime,dirty=nil,nil,true end
    if nextClick>0 and now>=nextClick then nextClick=0 dirty=true end
    local present={}
    for _,r in ipairs(rows) do present[r.name]=true end
    for _,name in ipairs(seen) do
        if name and not present[name] then dirty=true break end
    end
    if dirty then
        dirty=nil
        draw()
    end
end)
