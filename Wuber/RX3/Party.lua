-- SPDX-License-Identifier: GPL-3.0-only
-- Two people in an existing party can compare the same short-lived plan.
-- Each person chooses their partner and enters the other person's digits.
-- No traffic, persisted identities or gameplay operations. The check digits
-- catch transcription errors only. Always verify details with the other person.
local _, W = ...
local P = W.Module("RX3.Party", {"RX3.Places"})
W.Party = P
local TTL, floor = 180, math.floor
local current, reason
local spent = {}

local function plain(value)
    if issecretvalue and issecretvalue(value) then error("restricted unit data") end
    return value
end

-- Forever supplies a surname as UnitName's second result. Realm names can
-- be empty. Use the numeric server component and reject ambiguous groups.
local function roster()
    if not plain(IsInGroup()) or plain(IsInRaid()) then
        return nil, "Join a party of 2 to 5 players first."
    end
    if InCombatLockdown and plain(InCombatLockdown()) then
        return nil, "Leave combat before planning."
    end
    local n = plain(GetNumSubgroupMembers())
    if n < 1 or n > 4 then return nil, "Use a party of 2 to 5 players." end
    local r = {names = {}, byName = {}, ids = {}, count = n + 1}
    local realm, faction
    for i = 0, n do
        local unit = i == 0 and "player" or "party" .. i
        if not plain(UnitIsConnected(unit)) or plain(UnitIsDeadOrGhost(unit)) or plain(UnitIsAFK(unit)) then
            return nil, "All party members must be online, alive and present."
        end
        local guid = plain(UnitGUID(unit))
        local id = type(guid) == "string" and guid:match("^Player%-(%d+)%-.+$")
        local side = plain(UnitFactionGroup(unit))
        if not id or id == "0" or (side ~= "Alliance" and side ~= "Horde") then
            return nil, "Cannot verify the current party."
        end
        if realm and (realm ~= id or faction ~= side) then
            return nil, "Use a party on one server and faction."
        end
        realm, faction = id, side
        local first, last = UnitName(unit)
        first, last = plain(first), plain(last)
        local _, class = UnitClass(unit)
        class = plain(class)
        if type(first) ~= "string" or first == "" or first == UNKNOWN or first == UNKNOWNOBJECT
            or first == "Unknown" or type(class) ~= "string" then
            return nil, "Wait for party details to load."
        end
        local name = first
        if type(last) == "string" and last ~= "" and not first:find(" ",1,true) then
            name = first .. " " .. last
        end
        if name:find("[%c|]") or r.byName[name] or r.ids[guid] then
            return nil, "Cannot distinguish the party members."
        end
        local member = {name = name, guid = guid, class = class}
        r.byName[name], r.ids[guid] = member, member
        r[i + 1] = guid
        if i == 0 then r.me = member else r.names[i] = name end
    end
    table.sort(r.names)
    table.sort(r)
    for i = 1, #r do r.ids[r[i]].slot = i - 1 end
    r.key = table.concat(r, "/")
    return r
end

local function read()
    local ok, r, why = pcall(roster)
    if not ok then return nil, "Party details are unavailable." end
    return r, why
end

function P.Members()
    local r, why = read()
    return r and r.names or {}, why
end

local function times()
    local server, mono = plain(GetServerTime()), plain(GetTime())
    if server > 0 and mono >= 0 then return floor(server), mono end
end
local function clock()
    local ok, server, mono = pcall(times)
    if ok then return server, mono end
end

local function recent(code, time)
    for key, deadline in pairs(spent) do
        if deadline <= time then spent[key] = nil end
    end
    return spent[code]
end

function P.Cancel(why)
    if current then spent[current.code] = current.deadline end
    current, reason = nil, why or "Plan closed here. Tell your partner."
    return nil, reason
end

local function view(left)
    local s = current
    return {role = s.role, stage = s.stage, name = s.name, kind = s.kind,
            place = s.place, stacks = s.stacks, code = s.code, response = s.response,
            remaining = left}
end

function P.State()
    if not current then return nil, reason end
    local now, time = clock()
    if not now then return P.Cancel("Party time is unavailable.") end
    local s = current
    local left = math.min(s.started + TTL - now, math.ceil(s.deadline - time))
    if left <= 0 or now < s.lastTime or time < s.lastTick then return P.Cancel("Plan expired.") end
    s.lastTime, s.lastTick = now, time
    local r, why = read()
    if not r then return P.Cancel(why) end
    local partner = r.byName[s.name]
    if r.key ~= s.key or not partner or partner.guid ~= s.partner or r.me.guid ~= s.me then
        return P.Cancel("The party changed. Make a new plan.")
    end
    return view(left)
end

-- The payload names the destination, one of 13 tasks and the two selected
-- slots in the sorted roster. Include server time so the clocks need not
-- start together. Only 4 trailing digits of the time need to be transcribed.
local function check(text, limit)
    local sum = 0
    for i = 1, #text do sum = (sum * 31 + text:byte(i)) % limit end
    return sum
end

local function digits(value, n)
    if type(value) ~= "string" or #value > 20 then return end
    value = value:gsub("[ %-]", "")
    if #value == n and value:match("^%d+$") then return value end
end

local function destination(place)
    for i, p in ipairs(W.Travel.places) do
        if place == i or place == p then return i end
    end
end

-- Task 0 = summon, 1..6 = stacks of food, 7..12 = stacks of water.
local function start(role, name, index, task, offered, original)
    if P.State() then return nil, "Close the current plan first." end
    local r, why = read()
    if not r then return nil, why end
    local member = r.byName[name]
    if not member or member == r.me then return nil, "Select a party member." end
    local provider = role == "provider" and r.me or member
    local rider = role == "provider" and member or r.me
    local place = W.Travel.places[index]
    if not place then return nil, "Select a listed destination." end
    local kind = task == 0 and "summon" or task <= 6 and "food" or "water"
    if kind == "summon" then
        if provider.class ~= "WARLOCK" then return nil, "A Warlock must offer a summon." end
        if r.count < 4 then return nil, "A summon needs two additional helpers." end
    elseif provider.class ~= "MAGE" then
        return nil, "A Mage must offer food or water."
    end

    local now, time = clock()
    if not now then return nil, "Party time is unavailable." end
    local age = offered and (now - offered) % 10000 or 0
    if age >= TTL then return nil, "Code expired or mistyped." end
    local started = now - age
    local plan = ((index - 1) * 13 + task) * 25 + provider.slot * 5 + rider.slot
    if plan >= 100000 then return nil, "Destination unavailable." end
    local payload = string.format("%05d%04d", plan, started % 10000)
    local basis = table.concat({"440", r.key, place.name, started, payload}, ":")
    local code = payload .. string.format("%03d", check(basis, 997))
    if original and original ~= code then return nil, "Check the code, partner and party." end
    code = code:sub(1,4) .. "-" .. code:sub(5,8) .. "-" .. code:sub(9)
    if recent(code, time) then return nil, "Plan already closed. Make a fresh code." end

    reason = nil
    current = {
        role = role, stage = original and "review" or "offer", name = name,
        kind = kind, place = place, stacks = task == 0 and 1 or (task - 1) % 6 + 1,
        key = r.key, me = r.me.guid, partner = member.guid, code = code,
        expected = string.format("%06d", check(basis .. "/ok", 1000000)),
        started = started, lastTime = now, lastTick = time, deadline = time + TTL - age,
    }
    return view(TTL - age)
end

function P.Offer(name, kind, place, stacks)
    if kind == "summon" then
        return start("provider", name, destination(place), 0)
    end
    if kind ~= "water" and kind ~= "food" then return nil, "Unknown task." end
    if type(stacks) ~= "number" or stacks < 1 or stacks > 6 or stacks % 1 ~= 0 then
        return nil, "Choose 1 to 6 stacks."
    end
    return start("provider", name, destination(place), stacks + (kind == "water" and 6 or 0))
end

function P.Review(name, code)
    local input = digits(code, 12)
    if not input then return nil, "Enter the 12 offer digits." end
    local plan = floor(tonumber(input:sub(1,5)) / 25)
    return start("rider", name, floor(plan / 13) + 1, plan % 13, tonumber(input:sub(6,9)), input)
end

function P.Accept()
    local state, why = P.State()
    if not state then return nil, why or "Review an offer first." end
    if state.stage ~= "review" then return nil, "Review an offer first." end
    local reply = current.expected
    current.stage, current.response = "accepted", reply:sub(1,3) .. "-" .. reply:sub(4)
    return view(state.remaining)
end

function P.Confirm(response)
    local state, why = P.State()
    if not state then return nil, why or "Make an offer first." end
    if state.stage ~= "offer" then return nil, "Make an offer first." end
    if digits(response, 6) ~= current.expected then return nil, "Check the 6 reply digits." end
    current.stage = "confirmed"
    return view(state.remaining)
end
