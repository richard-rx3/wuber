-- SPDX-License-Identifier: GPL-3.0-only
-- Session-only reader. Every chat subscription is tied to explicit consent
-- on the separate Live page. Only the Request module can compose a whisper.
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
local page,seen,blocked,clocks=1,{},{},{}
local nextClick=0
local function info(y,msg)
    text(22,y,466,42,msg,13,"muted")
end
local function title(label)
    text(22,128,466,27,label,17,"text",true)
end
local function status(msg)
    notice,untilTime=msg,GetTime()+6
    tell(msg)
end
local function stop()
    if S.Route() then subscribe(nil) end
    S.Stop()
    R.Clear()
    page,seen,blocked,clocks=1,{},{},{}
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
    local first,last=UnitName("player")
    first,last=W.Plain(first),W.Plain(last)
    if type(first)~="string" or type(last)~="string" then
        tell("Your full character name is unavailable. Try again after loading.")
        return
    end
    me=S.Name(first.." "..last)
    if not me or not S.Start(choice) then
        tell("Could not verify your own name or destination. Live mode is off.")
        return
    end
    A.place=choice
    draft=not R.Available()
    subscribe(private and whisper or channel)
    draw()
end
local function inbox()
    if not S.Route() then return end
    local enable=not S.Listening()
    S.Start(choice)
    S.InboxOn(enable)
    subscribe((enable or private) and whisper or channel)
    resetList()
    draw()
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
    local now=GetTime()
    if event==channel and not private and not S.Listening() then
        if S.Feed(now,false,...) then
            dirty=true
            status("New Services post for "..choice.name..". Check the original offer before whispering.")
        end
    elseif event==whisper and S.Listening() then
        if S.Incoming(now,false,...) then
            dirty=true
            status("New request. Accept prepares a private reply. You control all invitations.")
        end
    elseif private and event==whisper and S.PrivateOffer(now,...) then
        dirty=true
        status("Private offer received. Check the sender before requesting a summon.")
    end
end)
local function preview()
    title(private and "Private whispers   /   Off" or "Live Services   /   Off")
    text(22,161,466,22,"DESTINATION   /   EXACT NAME OR ALIAS",11,"accent",true)
    U.Field("livePlace",22,189,322,choice and choice.name or "",70,nil,resolve,"Enter SM or a full destination, then press Enter.")
    button("resolve",350,189,138,33,"Find",resolve)
    button("source",22,236,466,33,private and "Switch to Services" or "Switch to private whispers",function()
        choice=T.Find(U.controls.livePlace:GetText())
        private=not private
        draw()
    end)
    info(280,private and "Match offers whispered directly to you. Drivers can turn on the request inbox after enabling. No public chat is read."
        or "Watch new summon offers in the built-in English Services channel. Join in WoW first. Private whispers use a separate setting.")
    info(333,"Matched names, destination and times expire after 90 seconds without a new offer. Leaving this tab clears live data.")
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
    if S.Listening() then return S.Inbox(now) end
    return S.List(now)
end
local function find(name,now)
    for _,row in ipairs(nowRows(now)) do
        if row.name==name then return row end
    end
end
local function ready(row,now)
    return current() and S.Route()==row.place and not S.Listening() and
        now>=nextClick and not blocked[row.name] and find(row.name,now)~=nil
end
local function asked(row,isDraft)
    local now=GetTime()
    nextClick=now+5
    blocked[row.name]=now+30
    status(isDraft and "Draft opened. Check the name and press Enter to send, or Escape to discard."
        or "Whisper attempted. Check chat. If it failed, choose Draft after the 30s cooldown.")
    draw()
end
local function offer(i,row,y,now)
    text(22,y+3,258,40,row.name,13,"text",true)
    local clock=text(286,y+3,72,40,"",12,"muted",false,"CENTER")
    clocks[row.name]=clock
    if blocked[row.name] or now<nextClick then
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
    text(22,y+2,205,40,row.name,12,"text",true)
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
        S.Dismiss(row,GetTime())
        status("Removed locally. No message sent.")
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
    local isInbox=S.Listening()
    local last=math.max(1,math.ceil(#seen/4))
    title(isInbox and "Driver inbox   /   Live" or private and "Private offers   /   Live" or "Heard in Services   /   Live")
    text(22,159,466,24,choice.name,15,"accent",true)
    button("inboxToggle",22,190,182,31,isInbox and "Return to offers" or "Enable driver inbox",inbox,false,
        isInbox and "Clear requests and return to offers." or "Clear offers and read matching requests for this place only.")
    if isInbox then
        text(210,189,140,32,"Inbox on",12,"accent",true,"CENTER")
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
        elseif isInbox then
            info(262,"Waiting for a rider to whisper the exact request below. Use your own in-game controls for invites and summons.")
            info(321,S.Line(choice))
        elseif private then
            info(257,"Ask a consenting driver to whisper an offer to you. Only new matching whispers appear. No Services messages are read.")
            info(316,"Example offer   /   Summons to "..choice.name..", whisper me")
        else
            info(257,"Waiting for new Services posts. Earlier chat is never imported. A local notice will appear when a matching offer arrives.")
            info(316,"Check that you joined the built-in Services channel. Only supported English summon offers appear here.")
        end
    end
    tickClocks(now,rows)
    button("older",22,417,105,29,"Previous",function() page=math.max(1,page-1) draw() end)
    text(132,417,96,29,page.." / "..last,12,"muted",true,"CENTER")
    button("newer",233,417,112,29,"Next",function() page=math.min(last,page+1) draw() end)
    button("updateRows",351,417,137,29,"Refresh",function() compact(nowRows(GetTime())) draw() end)
    text(22,452,466,39,isInbox and "Accept opens a draft. Replied requires a matching sent whisper. Check chat for edited replies."
        or draft and "Draft opens an editable whisper. Review and press Enter to send."
        or "Request attempts one whisper. Check chat for a reply before joining.",12,"muted")
    tell(notice or (isInbox and "Only matching requests are shown. Entries expire after 90 seconds."
        or "Recent posts only. No ranking, reservations, invitations or automatic retries."))
end
function W.Pages.Live()
    if S.Route() then live() else preview() end
end
local elapsed=0
events:SetScript("OnUpdate",function(_,dt)
    if not S.Route() or not current() or U.frame.moving then return end
    elapsed=elapsed+dt
    if elapsed<.2 then return end
    elapsed=0
    local now=GetTime()
    if pendingReply and not S.CanReply(pendingReply,now) then clearReply() end
    local rows=nowRows(now)
    if untilTime and now>=untilTime then notice,untilTime,dirty=nil,nil,true end
    if nextClick>0 and now>=nextClick then nextClick=0 dirty=true end
    local present={}
    for _,r in ipairs(rows) do present[r.name]=true end
    for name,expires in pairs(blocked) do
        if now>=expires or not present[name] then blocked[name]=nil dirty=true end
    end
    for _,name in ipairs(seen) do
        if name and not present[name] then dirty=true break end
    end
    if dirty then
        dirty=nil
        draw()
    else tickClocks(now,rows) end
end)
