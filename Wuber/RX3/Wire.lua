-- SPDX-License-Identifier: GPL-3.0-only
-- Module: RX3.Wire
-- A player can explicitly join the named testing channel from the phone.
-- Only typed searches and matching direct add-on data replies use it.
-- No public chat line, retry queue or background presence traffic.
local _,W=...
local N=W.Module("RX3.Wire",{"RX3.Services"})
W.Wire=N
local S,plain=W.Services,W.Plain
local ci=C_ChatInfo
local ROOM,PREFIX,EVENT="WuberRX3PvE","RX3PV460","CHAT_MSG_ADDON"
local roomKey=ROOM:lower()
local joinHint="Type /join "..ROOM.." first."
local QUERY,ANSWER="^%d+:%d+$","^%d+:%d+:%d+:%d+$"
local events=CreateFrame("Frame")
local registered=false
local findListener,replyListener,returnTo,request

local function valid(text,pattern)
    return type(text)=="string" and #text<=48 and text:match(pattern)~=nil
end
local function room(name)
    return type(name)=="string" and #name==#ROOM and name:lower()==roomKey
end
local function available()
    if not ci or type(ci.SendAddonMessage)~="function" or type(ci.RegisterAddonMessagePrefix)~="function"
        or type(GetChannelName)~="function" then return nil,"Add-on messages unavailable." end
    if InCombatLockdown() then return nil,"Wait until out of combat." end
    if type(ci.InChatMessagingLockdown)=="function" then
        local ok,locked=pcall(ci.InChatMessagingLockdown)
        if not ok or plain(locked)~=false then return nil,"Chat temporarily locked." end
    end
    -- Slots can change when channels are moved, left or joined. Re-resolve
    -- on each operation and check the exact name returned by the client.
    local ok,slot,label=pcall(GetChannelName,ROOM)
    slot,label=plain(slot),plain(label)
    if not ok or not slot then return nil,"Channel information unavailable." end
    if slot~=0 and not room(label) then return nil,"Could not verify the test channel." end
    if not room(label) or type(slot)~="number" or slot<1 or slot>100 or slot~=math.floor(slot) then
        return nil,joinHint
    end
    return slot,ROOM.." joined."
end
function N.Status()
    local slot,reason=available()
    return slot~=nil,reason
end

-- A separate Join click is required. Resolution is asynchronous, so neither
-- Find nor driver check-in is started here, even when membership is immediate.
local nextJoin=0
function N.Join()
    local slot,reason=available()
    if slot or reason~=joinHint then return reason end
    local now=GetTime()
    if now<nextJoin then return "Wait for WoW to update your channel list." end
    if type(JoinTemporaryChannel)~="function" then return joinHint end
    nextJoin=now+5
    local ok,acceptedJoin=pcall(JoinTemporaryChannel,ROOM)
    if not ok or plain(acceptedJoin)==false then return joinHint end
    return "Join requested. If it fails, type /join "..ROOM.."."
end

-- Some clients return a boolean, others a numeric result as the final
-- return value. Never turn a refusal, error or unknown result into success.
local function accepted(ok,...)
    local n=select("#",...)
    if not ok or n==0 then return false end
    local result=plain(select(n,...))
    return result==true or result==0
end
local function send(text,kind,target)
    if accepted(pcall(ci.SendAddonMessage,PREFIX,text,kind,target)) then
        return true,"Sent to WoW. Delivery unconfirmed."
    end
    return false,"WoW refused the message. No retry."
end
function N.Find(query)
    query=plain(query)
    if not replyListener or not valid(query,QUERY) then return false,"Search inactive or invalid." end
    local slot,reason=available()
    if not slot then return false,reason end
    return send(query,"CHANNEL",slot)
end
function N.Reply(sender,payload)
    sender,payload=plain(sender),plain(payload)
    if not returnTo or sender~=returnTo or not valid(payload,ANSWER)
        or payload:sub(1,#request+1)~=request..":" then return false,"No matching search." end
    returnTo,request=nil,nil
    local ok,reason=N.Status()
    if not ok then return false,reason end
    return send(payload,"WHISPER",sender)
end

events:SetScript("OnEvent",function(_,event,prefix,text,kind,sender,_,_,id,name)
    if event~=EVENT or plain(prefix)~=PREFIX then return end
    kind,sender,text=plain(kind),plain(sender),plain(text)
    if not S.Name(sender) or S.IsIgnored(sender) then return end
    if kind=="CHANNEL" and findListener and valid(text,QUERY) then
        local slot=available()
        if not slot or plain(id)~=slot or not room(plain(name)) then return end
        -- One immediate reply to the game's sender address. Never take a
        -- target from the wire. No reply authority survives the callback.
        returnTo,request=sender,text
        local ok,problem=pcall(findListener,sender,text)
        returnTo,request=nil,nil
        if not ok then error(problem) end
    elseif kind=="WHISPER" and replyListener and valid(text,ANSWER) and N.Status() then
        replyListener(sender,text)
    end
end)
function N.Stop()
    findListener,replyListener,returnTo,request=nil,nil,nil,nil
    events:UnregisterEvent(EVENT)
end
function N.Start(onFind,onReply)
    N.Stop()
    if (onFind~=nil and type(onFind)~="function") or (onReply~=nil and type(onReply)~="function")
        or not (onFind or onReply) then return false,"Choose rider or driver first." end
    local ok,reason=N.Status()
    if not ok then return false,reason end
    if not registered then
        if not accepted(pcall(ci.RegisterAddonMessagePrefix,PREFIX)) then
            return false,"Could not register discovery."
        end
        registered=true
    end
    findListener,replyListener=onFind,onReply
    events:RegisterEvent(EVENT)
    return true,reason
end
