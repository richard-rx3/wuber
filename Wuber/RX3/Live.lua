-- SPDX-License-Identifier: GPL-3.0-only
-- Only the Request module can compose a whisper. The local, opt-in chat
-- filter is independent of live discovery and never contributes offers.
local _,W=...
local L=W.Module("RX3.Live",{"RX3.Request","RX3.Services","RX3.Pages"})
W.Live=L
local S,R,U,A,T=W.Services,W.Request,W.UI,W.view,W.Travel
local K,M,Art=W.Kit,W.Motion,W.Art
local text,btn,pic,card,draw,tell=K.Text,K.Btn,K.Pic,K.Card,U.Draw,U.Message
local BOLD,BOLDC,HEAD,HEADC,WRAP,WRAPC={b=true},{b=true,al="c"},{d=true},{d=true,al="c"},{wrap=true},{wrap=true,al="c"}
local came={} -- when each row arrived, so it slides in once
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
local function square() return U.Square() end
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
    page,seen,clocks,came,duty=1,{},{},{},"Offline"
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
    page,seen,clocks,came=1,{},{},{}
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
    U.dir=inInbox() and -1 or 1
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
-- Two sources, one at a time. Neither listens until you turn it on.
local function pick(wanted)
    return function()
        choice=T.Find(U.controls.livePlace:GetText())
        private=wanted
        draw()
    end
end
local FACTS={
    {"Nothing is sent by turning it on","Request sends one real whisper. Draft lets you read it first."},
    {"Offers last 90 seconds","Leaving clears them. Ignored names come back when you reload."},
}
local function preview()
    local square=U.Square()
    local x,y,w=U.Area(true)
    U.Title(private and "Private offers" or "Live Services",function() W.Show("Drivers") end)
    local fh=square and 36 or 42
    K.Field("livePlace",x,y,w,fh,choice and choice.name or "",{max=70,icon="pin",pad=62,empty="Type a place",submit=resolve,
        hint="Enter SM or a full destination, then press Enter."})
    btn("resolve",x+w-60,y+5,54,fh-10,"Find","hover",{r=10,size=12,act=resolve,hint="Look up this place. Nothing is searched in game."})
    local sy=y+fh+10
    K.Segment("source",x,sy,w,40,{{"fromWhispers","Whispers","Offers people whisper to you.",not private and pick(true) or nil},
        {"fromServices","Services channel","Offers in the built-in English Services channel.",private and pick(false) or nil}},private and 1 or 2)
    U.controls.source=U.controls[private and "fromServices" or "fromWhispers"] -- the one that changes something
    local rows={private and {"Whispers only","Shows summon offers that people whisper straight to you."}
        or {"The Services channel","Shows new summon offers there. Join it in WoW first."},FACTS[1],FACTS[2]}
    local ry,h=sy+50,square and 48 or 58
    for i,q in ipairs(rows) do
        local top=ry+(i-1)*(h+8)
        card(x,top,w,h,{r=14})
        K.Fill(x+12,top+h/2-15,30,30,square and 3 or 15,"pick")
        text(i,x+12,top+h/2-15,30,30,17,"accent",HEADC)
        text(q[1],x+54,top+h/2-(square and 19 or 25),w-64,20,14,"text",BOLD)
        text(q[2],x+54,top+h/2-(square and 1 or 6),w-62,square and 18 or 30,12,"muted",square and nil or WRAP)
    end
    local iy=ry+3*(h+8)
    if not square then
    Art.Imp("impW",x+46,iy+(square and 72 or 68),.64,"sleep",{hit=false})
    local tx=Art.ImpOn() and x+98 or x
    text("Not listening",tx,iy+10,w-98,28,20,"text",HEAD)
    text("Your familiar wakes when you turn it on.",tx,iy+36,w-98,20,12,"muted",{min=11})
    end
    local by,bh=square and 454 or 466,square and 34 or 46
    btn("quietTools",x+94,by,90,bh,"Quiet tools","card",{size=12,act=function() U.Sheet("Quiet") end,
        hint="Do not disturb, quiet mode and ignored players. Opens on top."})
    btn("offline",x,by,86,bh,"Simulation","card",{size=12,act=function() W.Show("Drivers") end,hint="Made-up drivers. Nobody is contacted."})
    if choice then btn("enableLive",x+192,by,w-192,bh,"Start listening","gold",{act=start,hint="Listens for this destination until you leave. Nothing is sent."})
    else btn("pickLive",x+192,by,w-192,bh,"Choose a place","accent",{act=function() W.Show("Ride") end,hint="Opens the list of places."}) end
    tell("Off by default. Only your own click can send a request.")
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
-- A row that was just taken away fades out where it stood.
local function gone(who)
    for i,name in ipairs(seen) do
        if name==who then leftRow={slot=i,label=(who:gsub("-"," ")),at=GetTime()} end
    end
end
-- One row: who, how long ago, and what you can do. New rows slide in, but
-- Request itself never moves, scales or fades.
local function face(row,x,y,w,h,room,extra)
    local who=(row.name:gsub("-"," "))
    local r=h/2-11
    local g=K.Group(x,y,w,h,nil,function()
        card(x,y,w,h,{r=14})
        pic(nil,x+10,y+h/2-r-1,2*r,2*r,K.Mix("card","accent",W.palette.light and .2 or .28),{file="circle"})
        text(who:match("^[%z\1-\127\194-\244][\128-\191]*") or "?",x+10,y+h/2-r-1,2*r,2*r,16,"accent",HEADC)
        text(who,x+2*r+18,y+h/2-20,room-2*r-22,20,14,"text",{b=true,min=11,name=true})
        clocks[row.name]=text("",x+2*r+18,y+h/2-1,room-2*r-22,18,12,"muted")
        extra()
    end)
    M.Since(came[row.name],.26,function(k) g.Move(x+18*(1-M.Out(k)),y,k) end)
end
local function offer(i,row,x,y,w,h,now)
    local aw,iw=square() and 96 or 84,58
    face(row,x,y,w,h,w-aw-iw-20,function()
        btn("ignore"..i,x+w-aw-iw-14,y+h/2-17,iw,32,"Ignore","hover",{size=12,act=function()
            if not find(row.name,GetTime()) then draw("Offer expired.") return end
            if S.Ignore(row.name) then
                gone(row.name)
                status("Hidden for this login. Use Quiet tools to undo.")
            else status("Ignore list full. Unignore a driver in Quiet tools.") end
            draw()
        end,hint="Hide "..row.name.." in Wuber for this login. Chat stays visible."})
    end)
    if L.Cooling(row.name,now)>0 then
        text("Cooldown",x+w-aw-8,y,aw,h,12,"muted",BOLDC)
        return
    end
    local function check() return ready(row,GetTime()) end
    local bx,bt=x+w-aw-8,y+h/2-18
    if not draft and R.Bind(i,bx,bt,aw,35,row,check,function() asked(row,false) end,true) then return end
    btn("request"..i,bx,bt,aw,35,"Draft","accent",{size=13,act=function()
        if not check() then draw("Offer expired or unavailable. Refresh the list.") return end
        if R.Draft(row.name,row.place,false) then asked(row,true)
        else tell("Chat is unavailable. Whisper the sender manually.") end
    end,hint="Prepare a whisper to "..row.name..". Press Enter to send."})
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
    gone(row.name)
    Art.Hop("impW",90)
    if not W.Board.OnDuty() then status("Removed locally. Repeat requests from this rider pause for 30s.") end
    draw()
end
local function incoming(i,row,x,y,w,h)
    local aw,dw=80,70
    local bx,by=x+w-aw-dw-14,y+h/2-18
    face(row,x,y,w,h,w-aw-dw-20,function()
        if not row.replied then
            btn("accept"..i,bx,by,aw,35,"Accept","accent",{size=13,act=function() L.Accept(row) end,
                hint="Draft a reply. Only an exact outgoing reply marks this row Replied."})
        else text("Replied",bx+22,by,aw-20,34,12,"accent",BOLD) end
        K.Check("replied "..row.name,row.replied and true or false,bx+2,by+9,16)
        btn("dismiss"..i,x+w-dw-8,by,dw,35,row.replied and "Done" or "Dismiss","hover",{size=12,act=function() L.Dismiss(row) end,
            hint=row.replied and "Clears this row." or "Hides this request. Nothing is sent."})
    end)
end
local function tickClocks(now,rows)
    for _,r in ipairs(rows) do
        local clock=clocks[r.name]
        if clock then clock:SetText(math.max(0,math.floor(now-r.at)).."s ago") end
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
            came[r.name]=now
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
-- Nothing to show yet: what it waits for, and what such a message looks like.
local function nothing(x,y,w,h,rows,isInbox)
    local paused=isInbox and not S.Listening()
    local title,body,sample
    if #rows>0 then title,body="Older entries expired","Press Refresh to bring recent activity into view."
    elseif paused then title,body="Inbox paused","Choose Available to read new requests. WoW whispers still work."
    elseif isInbox then title,body,sample="Waiting for riders","This exact whisper opens a row here:",S.Line(choice)
    elseif private then title,body,sample="Waiting for offers","Ask a driver to whisper you something like:","Summons to "..choice.name..", whisper me"
    else title,body="Waiting for offers","Only new summon offers in the Services channel. Join it in WoW first." end
    local sh=sample and 46 or 0
    local z=square() and .56 or .84
    local ih=Art.ImpOn() and 108*z or 0
    local top=y+math.max(0,(h-ih-62-sh)/2)
    if ih>0 then
        Art.Imp("impW",x+w/2,top+100*z,z,paused and "sleep" or "sit",{hint="He’ll hop when someone writes."})
        top=top+ih
    end
    text(title,x,top,w,28,20,"text",HEADC)
    text(body,x+10,top+28,w-20,32,12,"muted",WRAPC)
    if sample then
        card(x+20,top+64,w-40,38,{r=12,flat=true})
        text(sample,x+30,top+64,w-60,38,13,"accent",{b=true,al="c",min=10})
    end
end
local DUTY={"Available","Busy","Away","Offline"}
local DUTYHINT={"New requests come in.","Pauses requests and clears the list.","Pauses requests and clears the list.","Stops listening."}
local function live()
    local now=GetTime()
    local rows=nowRows(now)
    local present=sync(rows)
    local isInbox=inInbox()
    local last=math.max(1,math.ceil(#seen/4))
    local sq=square()
    U.View(isInbox and "Inbox" or "Offers")
    local x,y,w=U.Area(true)
    U.Title(isInbox and "Driver inbox" or private and "Private offers" or "Services offers",function() W.Show("Drivers") end)
    pic("pin",x-4,y+2,26,26,"accent")
    text(choice.name,x+24,y,w-130,30,17,"text",{d=true,min=12,name=true})
    btn("quietTools",x+w-96,y+1,96,28,"Quiet tools","card",{size=12,act=function() U.Sheet("Quiet") end,
        hint="Do not disturb, quiet mode and ignored players. Opens on top."})
    -- Where you stand
    local cy,ch=y+(sq and 32 or 38),sq and 30 or 34
    local cw=(w-16)/3
    btn("inboxToggle",x,cy,cw,ch,isInbox and "See offers" or "Open inbox","card",{size=12,act=inbox,
        hint=isInbox and "Clears requests and goes back to offers." or "Clears offers and opens your own inbox. No status is broadcast."})
    if isInbox then
        btn("dnd",x+cw+8,cy,cw,ch,W.db.dnd and "DND on" or "DND off",W.db.dnd and "pick" or "card",{size=12,on=W.db.dnd,act=L.ToggleDnd,
            hint="Pauses new requests and clears the inbox. It doesn’t block WoW chat."})
    else
        btn("mode",x+cw+8,cy,cw,ch,draft and "Draft" or "One click",draft and "pick" or "card",{size=12,on=draft,act=function()
            if not R.Available() then tell("Secure controls unavailable. Use Draft and press Enter.") return end
            draft=not draft
            draw()
        end,hint="One click whispers at once. Draft waits for your Enter."})
    end
    btn("stopLive",x+2*cw+16,cy,cw,ch,"Stop","card",{size=12,act=function() stop() U.dir=-1 draw("Listening stopped. Live data cleared.") end,
        hint="Stops listening and clears this page."})
    -- Four fixed slots
    clocks={}
    local top=cy+ch+(sq and 4 or 12)
    local rh,step=sq and 40 or 56,sq and 44 or 62
    local any=false
    for i=1,4 do
        local ry=top+(i-1)*step
        local row=present[seen[(page-1)*4+i]]
        if row then
            any=true
            if isInbox then incoming(i,row,x,ry,w,rh) else offer(i,row,x,ry,w,rh,now) end
        elseif leftRow and leftRow.slot==(page-1)*4+i and now-leftRow.at<.2 then
            any=true
            local g=K.Group(x,ry,w,rh,nil,function()
                card(x,ry,w,rh,{r=14})
                text(leftRow.label,x+14,ry,w-28,rh,14,"muted",{b=true,name=true})
            end)
            M.Since(leftRow.at,.18,function(k)
                g.Move(x+14*k,ry,1-k)
                if k>=1 and leftRow then leftRow=nil dirty=true end
            end)
        end
    end
    if not any then nothing(x,top,w,4*step-6,rows,isInbox)
    else M.Forget("impW x") M.Forget("impW y") M.Forget("impW z") end
    tickClocks(now,rows)
    -- Pages
    local py=top+4*step
    if last>1 or any then
        btn("older",x,py,76,28,"Previous","card",{size=12,off=page<=1,act=function() page=math.max(1,page-1) draw() end})
        text(page.." / "..last,x+78,py,54,28,12,"muted",BOLDC)
        btn("newer",x+134,py,76,28,"Next","card",{size=12,off=page>=last,act=function() page=math.min(last,page+1) draw() end})
    end
    btn("updateRows",x+w-92,py,92,28,"Refresh","card",{size=12,act=function() compact(nowRows(GetTime())) draw() end,hint="Closes gaps and brings recent rows up."})
    local fy=py+(sq and 34 or 42)
    if isInbox then
        local at
        for i,label in ipairs(DUTY) do if duty==label and not W.db.dnd then at=i end end
        local opts={}
        for i,label in ipairs(DUTY) do
            opts[i]={"duty"..i,label,DUTYHINT[i],function()
                if label=="Offline" then stop() U.dir=-1 draw("Off duty. Live is off.") else setDuty(label) end
            end}
        end
        K.Segment("duty",x,fy,w,sq and 34 or 44,opts,at)
    else
        text(draft and "Draft opens an editable whisper. Press Enter to send." or "Request sends one whisper. Check chat before joining.",
            x,fy,w,sq and 30 or 40,12,"muted",WRAPC)
    end
    U.Tick(function(t) tickClocks(t,nowRows(t)) end)
    tell(notice or (isInbox and (S.Listening() and "Accept drafts a reply. Replied needs a matching sent whisper."
        or "Inbox paused. WoW chat is unchanged.")
        or "Only recent offers. Ignore hides a driver in Wuber for this login."))
end
function W.Pages.Live()
    if W.Board.OnDuty() then W.Pages.Shift() return end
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
