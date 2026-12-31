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
-- Online shifts share the inbox controls. Only Network may answer a matching query.
local quiet,dnd,duty=true,false,"Offline"
local function inInbox() return duty~="Offline" end
function L.Duty()
    if dnd then return "Do not disturb" end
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
local function toggleFilter()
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

local function clearReply()
    if pendingReply then
        events:UnregisterEvent(outgoing)
        pendingReply=nil
    end
end
local function subscribe(event)
    clearReply()
    events:UnregisterEvent(channel)
    events:UnregisterEvent(whisper)
    if event then events:RegisterEvent(event) end
end
local choice,me,draft,dirty,notice,untilTime
local page,seen,clocks=1,{},{}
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
    button("quietTools",352,157,136,28,"Quiet tools",function() W.Show("Quiet") end,false,
        "Open local spam controls. Leaving this view stops Live.")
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
    page,seen,clocks,duty=1,{},{},"Offline"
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
    notice,untilTime=nil,nil
end
function L.Open(query,whispersOnly)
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
    if dnd then return false,"Turn off Do not disturb in Quiet tools first." end
    me=playerName()
    if not me or not S.Start(place) then
        return false,"Check your full name and destination."
    end
    private,choice,A.place,duty=true,place,place,"Available"
    resetList()
    S.InboxOn(true)
    subscribe(whisper)
    return true
end
local function setDuty(value)
    if not current() or not S.Route() then return end
    if value==duty then return end
    duty=value
    S.Start(choice)
    local listening=inInbox() and duty=="Available" and not dnd
    S.InboxOn(listening)
    if inInbox() then subscribe(listening and whisper or nil)
    else subscribe(private and whisper or channel) end
    resetList()
    draw()
end
local function inbox()
    setDuty(inInbox() and "Offline" or "Available")
end
local function toggleDnd()
    dnd=not dnd
    if current() and inInbox() then
        local listening=duty=="Available" and not dnd
        S.InboxOn(listening)
        subscribe(listening and whisper or nil)
        resetList()
    end
    draw()
end
local function notify(msg)
    if not quiet then status(msg) end
end
events:SetScript("OnEvent",function(_,event,...)
    if not current() or not S.Route() or not me then return end
    if event==outgoing then
        local row=pendingReply
        clearReply()
        if row and S.NoteReply(row,GetTime(),...) then
            dirty=true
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
local function asked(row,isDraft)
    local now=GetTime()
    nextClick=now+5
    cleanLimits=true
    blocked[row.name:lower()]=now+30
    status(isDraft and "Draft opened. Check the name and press Enter to send, or Escape to discard."
        or "Whisper attempted. Check chat. If it failed, choose Draft after the 30s cooldown.")
    draw(notice)
    return notice
end
L.Asked=asked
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
local function incoming(i,row,y)
    text(22,y+2,205,40,(row.name:gsub("-","\n")),12,"text",true)
    clocks[row.name]=text(228,y+2,52,40,"",11,"muted",false,"CENTER")
    if row.replied then
        text(281,y+4,103,35,"Replied",11,"accent",true,"CENTER")
    else
        button("accept"..i,281,y+5,103,34,"Accept",function()
            if not S.CanReply(row,GetTime()) then
                draw("Request expired or already answered.")
                return
            end
            clearReply()
            if R.Draft(row.name,row.place,true) then
                local ok,res=pcall(events.RegisterEvent,events,outgoing)
                if ok and res~=false then
                    pendingReply=row
                    status("Reply draft only. Enter sends it. Escape leaves the request open.")
                else
                    status("Press Enter to send. This client cannot verify replies. Check chat.")
                end
            else
                status("Could not open chat. Retry or reply manually. No reply confirmed.")
            end
            draw()
        end,true,"Draft a reply. Only an exact outgoing reply marks this row Replied.")
    end
    button("dismiss"..i,390,y+5,98,34,row.replied and "Done" or "Dismiss",function()
        if pendingReply and pendingReply.name==row.name then clearReply() end
        if S.Dismiss(row,GetTime()) then limitDismiss(row.name,GetTime()) end
        status("Removed locally. Repeat requests from this rider pause for 30s.")
        draw()
    end)
end
local function tickClocks(now,rows)
    for _,r in ipairs(rows) do
        local clock=clocks[r.name]
        if clock then clock:SetText(math.max(0,math.floor(now-r.at)).."s") end
    end
end
-- Keep each sender in its own slot. A disappearing offer cannot move a
-- different person's Request button under the pointer. Refresh compacts.
local function compact(rows)
    seen={}
    for i,r in ipairs(rows) do seen[i]=r.name end
    page=math.min(page,math.max(1,math.ceil(#seen/4)))
end
local function sync(rows)
    if #rows==0 then page,seen=1,{} end
    local present={}
    for _,row in ipairs(rows) do present[row.name]=row end
    local used={}
    for i,name in ipairs(seen) do
        if present[name] then used[name]=true else seen[i]=false end
    end
    for _,r in ipairs(rows) do
        if not used[r.name] then
            local slot=#seen+1
            -- At most 20 active posts and four reserved screen positions.
            -- Reuse gaps only on a page the player cannot currently click.
            for i,v in ipairs(seen) do
                if not v and math.ceil(i/4)~=page then slot=i break end
            end
            seen[slot]=r.name
        end
    end
    return present
end
local function live()
    local now=GetTime()
    local rows=nowRows(now)
    local present=sync(rows)
    local isInbox=inInbox()
    local last=math.max(1,math.ceil(#seen/4))
    local shift=W.Board.OnDuty()
    title(isInbox and "Driver inbox" or private and "Private offers" or "Services offers")
    text(22,159,322,26,choice.name,15,"accent",true)
    if shift then
        button("editShift",22,190,182,31,"Edit wait",W.Board.Edit,false,"Adjust your queue and estimate without clearing the inbox.")
    else
        button("inboxToggle",22,190,182,31,isInbox and "Off duty / Offers" or "On duty / Inbox",inbox,false,
        isInbox and "Clear requests and return to offers." or "Clear offers and open your local inbox. No status is broadcast.")
    end
    if isInbox then
        button("dnd",210,190,140,31,dnd and "DND on" or "DND off",toggleDnd,dnd,
            "Do not disturb pauses new requests and clears the inbox. It does not block WoW chat.")
    else
        button("mode",210,190,140,31,draft and "Draft mode" or "One-click mode",function()
            if not R.Available() then tell("Secure controls unavailable. Use Draft and press Enter.") return end
            draft=not draft
            draw()
        end,false,"Switch between a direct whisper and a draft you send with Enter.")
    end
    button("stopLive",356,190,132,31,"Stop live",function()
        if shift then W.Show("Drive","Discovery stopped. Inbox cleared.")
        else stop() draw("Listening stopped. Live data cleared.") end
    end)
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
                if label=="Offline" and shift then W.Show("Drive","Off duty. Discovery stopped.")
                elseif label=="Offline" then stop() draw("Off duty. Live is off.")
                else setDuty(label) end
            end,duty==label and not dnd,"Busy, Away and DND pause discovery and clear requests. Offline stops Live.")
        end
    else
        text(22,452,466,39,draft and "Draft opens an editable whisper. Press Enter to send."
            or "Request attempts one whisper. Check chat before joining.",12,"muted")
    end
    tell(notice or (shift and S.Listening() and W.Board.ShiftInfo()) or (isInbox and (S.Listening() and "Accept drafts a reply. Replied requires a matching sent whisper."
        or "Inbox paused. WoW chat is unchanged.")
        or "Only recent offers. Ignore hides a driver in Wuber for this login."))
end
function W.Pages.Live()
    if W.Board.Editing() then
        clocks={}
        W.Pages.EditWait()
    elseif S.Route() then live() else preview() end
end
-- Session controls are intentionally separate from the chat subscription.
-- Opening this page stops Live using the same path as any tab change.
local ignoredPage=1
function W.Pages.Quiet()
    text(22,128,466,27,"Quiet tools",18,"text",true)
    button("quietMode",22,165,226,32,quiet and "Quiet mode on" or "Quiet mode off",function()
        quiet=not quiet
        draw()
    end,quiet,"Hide new offer and request notices. Results still appear in the list.")
    button("dnd",256,165,232,32,dnd and "Do not disturb on" or "Do not disturb off",toggleDnd,dnd,
        "Do not disturb pauses local rider requests. Normal WoW whispers still appear.")
    text(22,201,466,43,"Quiet mode mutes notices. Do not disturb pauses the inbox. Wuber posts no public ads or automatic chat replies.",12,"muted")
    button("filterRepeats",22,250,466,33,filterOff and "Filter repeats on" or "Filter repeats off",toggleFilter,filterOff~=nil,
        "Applies to matching English summon ads in Trade, Services and LookingForGroup until disabled or reloaded.")
    text(22,286,466,45,"Hide repeat summon ads from the same seller in public chat for 45s. Stays active when closed. No whisper filtering.",12,"muted")
    local list=S.Ignored()
    local n=math.max(1,math.ceil(#list/2))
    ignoredPage=math.min(ignoredPage,n)
    text(22,331,320,22,"IGNORED IN WUBER   /   "..#list,11,"accent",true)
    text(350,331,138,22,ignoredPage.." / "..n,12,"muted",false,"RIGHT")
    if #list==0 then
        text(22,360,466,64,"No ignored drivers. Use Ignore on a live offer to hide that driver in Wuber until you undo it or reload.",13,"muted")
    end
    for i=1,2 do
        local name=list[(ignoredPage-1)*2+i]
        if name then
            local y=354+(i-1)*45
            text(22,y,321,41,(name:gsub("-","\n")),12,"text",true)
            button("unignore"..i,354,y+3,134,34,"Unignore",function()
                S.Unignore(name)
                draw("Unignored. Only new offers or requests can appear.")
            end,false,"Show future offers and requests from "..name..".")
        end
    end
    if n>1 then
        button("older",22,450,136,34,"Previous",function() ignoredPage=math.max(1,ignoredPage-1) draw() end)
        button("newer",164,450,130,34,"Next",function() ignoredPage=math.min(n,ignoredPage+1) draw() end)
    end
    button("backLive",n>1 and 300 or 22,450,n>1 and 188 or 466,34,"Private test",function() L.Open(nil,true) end,true,
        "Open the private preview. Listening remains off until enabled.")
    tell("These choices reset on reload. Leaving discovery stops data replies.")
end

local elapsed=0
events:SetScript("OnUpdate",function(_,dt)
    if not S.Route() and not cleanLimits and #recent==0 then return end
    elapsed=elapsed+dt
    if elapsed<.2 then return end
    elapsed=0
    local now=GetTime()
    if #recent>0 then expireAds(now) end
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
    else tickClocks(now,rows) end
end)
