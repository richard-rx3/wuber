-- SPDX-License-Identifier: GPL-3.0-only
-- Module: RX3.Services
-- Purpose: One opt-in, in-memory view of recent English summon offers and requests.
-- API: Start, Stop, Route, Name, Line, Reply, Feed, PrivateOffer, List, InboxOn, Listening, Incoming, Inbox, CanReply, NoteReply, Dismiss.
-- Uses: RX3.Local, RX3.Travel. Later: none. Events: caller supplies original chat arguments.
-- No communications, saved state, stored message bodies, GUIDs, prices or group access.
-- Test: tests/local/services.lua
local _, W = ...
local S = W.Module("RX3.Services", {"RX3.Local","RX3.Travel"})
W.Services = S
local T = W.Travel
local route, listening, offers, requests = nil, false, {}, {}
local LIMIT, TTL = 20, 90

-- Forever uses first name and surname. Accept English-client letters plus
-- precomposed Latin-1 and Latin Extended A. No guess for a partial name.
local function letters(word)
    if not word or #word > 32 then return false end
    local cleaned = word:gsub("\195[\128-\150\152-\182\184-\191]", "a")
        :gsub("[\196\197][\128-\191]", "a")
    return #cleaned <= 16 and cleaned:match("^[a-zA-Z]+$") ~= nil
end

function S.Name(raw)
    raw = W.Plain(raw)
    if type(raw) ~= "string" or #raw > 65 then return nil end
    local first, last = raw:match("^([^ %-]+)[ %-]([^ %-]+)$")
    if letters(first) and letters(last) then return first .. "-" .. last end
    return nil
end

local function canonical(p)
    p = W.Plain(p)
    return type(p) == "table" and T.Find(p) or nil
end

function S.Line(place)
    local p = canonical(place)
    if p then return "Hi, still summoning to " .. p.name .. "?" end
end
function S.Reply(place)
    local p = canonical(place)
    if p then return "Yes, I can summon to " .. p.name .. ". I will invite you manually." end
end

local function words(s)
    return (s:lower():gsub("’",""):gsub("['`]",""):gsub("[^a-z0-9]+"," ")
        :gsub("^ +",""):gsub(" +$",""))
end

-- Build from the same canonical names and unambiguous aliases as Ride.
-- Longest phrase first prevents "Stormwind Stockade" matching "Stormwind".
local names, longest
local tooBroad = {live=true,living=true,hot=true,tribute=true,arena=true,main=true,service=true}
local function add(place, phrase)
    local key = words(phrase)
    if key == "" or tooBroad[key] or T.Find(key) ~= place then return end
    local _, spaces = key:gsub(" ", "")
    longest = math.max(longest, spaces + 1)
    names[key] = place
end

local function indexPlaces()
    if names then return end
    names, longest = {}, 1
    for _,p in ipairs(T.places) do
        add(p, p.name)
        for alias in p.aliases:gmatch("[^;]+") do add(p, alias) end
        if p.name:sub(1,4) == "The " then
            local short = words(p.name:sub(5))
            if not T.Find(short) then names[short] = p end
        end
    end
end

function S.Stop()
    route, listening, offers, requests = nil, false, {}, {}
end
function S.Start(place)
    S.Stop()
    route = canonical(place)
    if not route then return false end
    indexPlaces()
    return true
end
function S.Route() return route end
function S.InboxOn(value)
    listening = route ~= nil and value == true
    if not listening then requests = {} end
    return listening
end
function S.Listening() return listening end

-- Channel index varies by player. Require a nonzero built-in zone channel
-- ID and a precise Services label. Never treat a custom channel as a source.
local excluded = {[1]=true,[2]=true,[22]=true,[23]=true,[26]=true}
local labels = {services=true,["trade (services)"]=true,
    ["services - city"]=true,["trade (services) - city"]=true}
local function positive(v)
    return type(v) == "number" and v > 0 and v < math.huge and v == math.floor(v)
end
local function services(zone, slot, label)
    zone, slot, label = W.Plain(zone), W.Plain(slot), W.Plain(label)
    return positive(zone) and not excluded[zone] and positive(slot)
        and type(label) == "string" and #label <= 40 and labels[label:lower()]
end

local refuse = {lf=true,lfm=true,lfg=true,lfp=true,looking=true,wtb=true,buy=true,buying=true,
    pay=true,willing=true,request=true,requesting=true,seeking=true,would=true,anyone=true,
    want=true,wants=true,need=true,needs=true,needed=true,please=true,pls=true,plz=true,paying=true,
    anybody=true,can=true,could=true,who=true,where=true,how=true,when=true,
    no=true,["not"]=true,none=true,closed=true,offline=true,stopped=true,scam=true,
    boost=true,boosts=true,boosting=true,carry=true,carries=true,portal=true,portals=true,
    unavailable=true,cancelled=true,canceled=true,never=true,finished=true,
    discord=true,www=true,http=true,https=true,vip=true,usd=true,cash=true,paypal=true}
local summon = {summon=true,summons=true,summoning=true,summ=true,summs=true,sum=true,sums=true}
local seller = {wts=true,selling=true,offering=true,available=true,summoning=true,ready=true,
    whisper=true,pst=true,pm=true,free=true,tips=true,inv=true}

local conditional = {you=true,interested=true,there=true,any=true,desired=true,possible=true}
local function matchesDestination(tokens)
    local found, i = false, 1
    while i <= #tokens do
        local best, last
        for j = math.min(#tokens, i + longest - 1), i, -1 do
            local p = names[table.concat(tokens, " ", i, j)]
            if p then best, last = p, j break end
        end
        if tokens[i] == "if" and conditional[tokens[i+1]] then
            -- "if interested" is not an offer for Ironforge.
            i = i + 1
        elseif best then
            if best ~= route then return false end
            found, i = true, last + 1
        else
            -- "DM" alone can mean Dire Maul or Deadmines. A qualified
            -- alias such as "DM East" has already matched above.
            if tokens[i] == "dm" and tokens[i+1] ~= "me" then return false end
            i = i + 1
        end
    end
    return found
end

local withdrawn = {done=true,closed=true,offline=true,finished=true,stopped=true,
    unavailable=true,canceled=true,cancelled=true}
local function isOffer(text)
    text = W.Plain(text)
    if type(text) ~= "string" or #text > 255 or text:find("[%c|?@$]") then return false end
    local lower = text:lower()
    if not lower:find("sum",1,true) or lower:find("[%w]%.%a%a") or lower:find("://",1,true) then return false end
    local tokens, service, sale, closed = {}, false, false, false
    for command in lower:gmatch("/([a-z]+)") do
        if command ~= "w" and command ~= "whisper" then return false end
        sale = true
    end
    for token in words(lower):gmatch("%S+") do
        local previous = tokens[#tokens]
        if withdrawn[token] or (previous=="sold" and token=="out") then
            closed=true
        elseif refuse[token] or token:match("^lf%d") then return false end
        if #tokens>=48 then return false end
        if (summon[previous] and token == "me") or (previous == "will" and token == "tip")
            then return false end
        if summon[token] then service = true end
        if seller[token] or token:match("^%d+[gs]$") then sale = true end
        tokens[#tokens+1] = token
    end
    if not service or not matchesDestination(tokens) then return false end
    return sale and not closed, closed
end

local function clock(v)
    v = W.Plain(v)
    if type(v) == "number" and v >= 0 and v < math.huge then return v end
end
local function expire(list, now)
    for i=#list,1,-1 do
        local age = now - list[i].at
        if age < 0 or age >= TTL then table.remove(list,i) end
    end
end
local function find(list,name)
    for i,row in ipairs(list) do
        if row.name:lower() == name:lower() then return row, i end
    end
end
local function remember(list, sender, now)
    local name = S.Name(sender)
    if not name then return false end
    expire(list, now)
    local existing = find(list, name)
    if existing then
        -- Repeated offers refresh the timestamp, never the display order.
        -- Repeated whispers do not prolong a request or undo a decision.
        if list == offers then existing.at = now end
        return false
    end
    if #list >= LIMIT then return false end
    local row = {name=name,place=route,at=now}
    if list == requests then row.replied = false end
    list[#list+1] = row
    return true
end
local function snapshot(list, now)
    local out = {}
    now = clock(now)
    if not now then return out end
    expire(list, now)
    for i,row in ipairs(list) do
        out[i] = {name=row.name,place=row.place,at=row.at,replied=row.replied}
    end
    return out
end

local function updateOffer(now,body,sender)
    local open,closed=isOffer(body)
    if open then return remember(offers,sender,now) end
    if closed then
        local name=S.Name(sender)
        if name then
            local _,index=find(offers,name)
            if index then table.remove(offers,index) end
        end
    end
    return false
end
function S.Feed(now, isSelf, body, sender, language, full, other, flags, zone, slot, label)
    now = clock(now)
    if not route or not now or W.Plain(isSelf) ~= false or not services(zone,slot,label) then return false end
    return updateOffer(now,body,sender)
end
function S.List(now) return snapshot(offers, now) end
function S.PrivateOffer(now,body,sender)
    now=clock(now)
    if not route or not now or listening then return false end
    return updateOffer(now,body,sender)
end
function S.Incoming(now, isSelf, body, sender)
    now = clock(now)
    if not listening or not now or W.Plain(isSelf) ~= false or W.Plain(body) ~= S.Line(route) then return false end
    return remember(requests, sender, now)
end
function S.Inbox(now) return snapshot(requests, now) end
-- Bind actions to the original request. A stale control must not act on a
-- later request by the same player, even if it is for the same destination.
local function activeRequest(snapshotRow, now)
    now = clock(now)
    if not listening or not now or type(snapshotRow) ~= "table" or snapshotRow.place ~= route
        or type(snapshotRow.name) ~= "string" then return end
    expire(requests, now)
    local row, index = find(requests, snapshotRow.name)
    if row and row.at == snapshotRow.at then return row, index end
end
function S.CanReply(snapshotRow, now)
    local row = activeRequest(snapshotRow, now)
    return row ~= nil and not row.replied
end
-- A matching outgoing whisper means we sent a reply. There is no delivery
-- receipt, party invitation or reservation here. Never keep the chat body.
function S.NoteReply(snapshotRow, now, body, target)
    local row = activeRequest(snapshotRow, now)
    if not row or row.replied or S.Name(target) ~= row.name or W.Plain(body) ~= S.Reply(route) then
        return false
    end
    row.replied = true
    return true
end
function S.Dismiss(snapshotRow, now)
    local row, index = activeRequest(snapshotRow, now)
    if not row then return false end
    table.remove(requests, index)
    return true
end
