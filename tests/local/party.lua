-- SPDX-License-Identifier: GPL-3.0-only
-- From repo root: lua5.1 tests/local/party.lua
-- Simulate independent clients with different roster ordering. No live game.
local server, second = 1899999998, 0
local function step(seconds)
    server, second = server + seconds, second + seconds
end
local group, hidden = {}, {}
local function player(name, number, class)
    return {first = name, last = "Tester", guid = "Player-6933-00" .. number, class = class, side = "Horde"}
end
local lock = player("Ash", 8, "WARLOCK")
local rider = player("Ember", 1, "ROGUE")
local mage = player("Opal", 4, "MAGE")
local helper = player("Mist", 2, "MAGE")
group = {lock, rider, mage, helper}
local function client(me)
    local W = {}
    assert(loadfile("Wuber/Core/Registry.lua"))("Wuber",W)
    local env = {math=math, table=table, string=string, type=type, pcall=pcall, pairs=pairs,
        ipairs=ipairs, error=error, tonumber=tonumber}
    -- Unknown reads are nil. Any accidental call to a gameplay or messaging API fails.
    local function unit(token)
        if token == "player" then return me end
        local i = 0
        for _,who in ipairs(group) do
            if who ~= me then
                i = i + 1
                if token == "party" .. i then return who end
            end
        end
        error("unknown unit")
    end
    function env.GetTime() return second end
    function env.GetServerTime() return server end
    function env.InCombatLockdown() return me.combat == true end
    function env.IsInGroup() return #group >= 2 end
    function env.IsInRaid() return group.raid == true end
    function env.GetNumSubgroupMembers() return #group - 1 end
    function env.UnitGUID(u) return unit(u).guid end
    function env.UnitIsConnected(u) return not unit(u).offline end
    function env.UnitIsDeadOrGhost(u) return unit(u).dead == true end
    function env.UnitIsAFK(u) return unit(u).afk == true end
    function env.UnitFactionGroup(u) return unit(u).side end
    function env.UnitClass(u) return nil, unit(u).class end
    function env.UnitName(u)
        local p = unit(u)
        if u == "player" then return p.first .. " " .. p.last end
        return p.first, p.last
    end
    function env.issecretvalue(v) return v == hidden end
    for _,path in ipairs({"Places", "Party"}) do
        local chunk = assert(loadfile("Wuber/RX3/" .. path .. ".lua"))
        setfenv(chunk, env)("Wuber", W)
    end
    return W.Party, W.Travel.places
end

local A, places = client(lock)
local B, riderPlaces = client(rider)
local C = client(mage)
local D = client(helper)
local a,b,c,d = "Ash Tester", "Ember Tester", "Opal Tester", "Mist Tester"
local function invalid(x) assert(x == nil, "unexpected success") end
local function cancel()
    for _, p in ipairs({A,B,C,D}) do p.Cancel() end
    step(1)
end
assert(#places > 0 and #places * 13 * 25 < 100000)
assert(table.concat(A.Members(), ",") == table.concat({b, d, c}, ","))
invalid(A.Offer("Unknown", "summon", 3))
invalid(A.Offer(a, "summon", 3))
invalid(C.Offer(b, "summon", 3))
invalid(A.Offer(b, "water", 3, 1))
invalid(A.Offer(b, "summon", 0))
invalid(A.Offer(b, "summon", {name = places[1].name}))
invalid(C.Offer(b, "other", 3, 2))
invalid(C.Offer(b, "food", 3, 7))
invalid(C.Offer(b, "water", 3, 1.5))
invalid(C.Offer(b, "water", 3, 0))
invalid(B.Accept())
invalid(B.Confirm(""))
local offer = assert(A.Offer(b, "summon", places[3]))
assert(offer.stage == "offer" and offer.role == "provider")
assert(#offer.code == 14 and offer.response == nil and offer.remaining == 180)
invalid(A.Accept())
invalid(A.Offer(c, "summon", 3))
invalid(C.Review(a, offer.code))
invalid(B.Review(c, offer.code))
invalid(B.Review(a, "123x-1234-1234"))
invalid(B.Review(a, string.rep("1", 1000)))
local digits = offer.code:gsub("%-", "")
for i = 1, 12 do
    local digit = (tonumber(digits:sub(i,i)) + 1) % 10
    invalid(B.Review(a, digits:sub(1,i-1) .. digit .. digits:sub(i+1)))
end
-- Crossing a timestamp rollover and reordering unit slots are both harmless.
step(5)
group = {helper, mage, lock, rider}
local review = assert(B.Review(a, digits))
assert(review.stage == "review" and review.role == "rider" and review.kind == "summon")
assert(review.place == riderPlaces[3] and review.remaining == 175 and review.response == nil)
review.stage = "accepted"
assert(B.State().stage == "review")
invalid(B.Confirm("123456"))
local accepted = assert(B.Accept())
assert(accepted.stage == "accepted" and #accepted.response == 7)
invalid(B.Accept())
invalid(A.Confirm("abc123"))
invalid(A.Confirm(accepted.response .. "1"))
local yes = assert(A.Confirm((accepted.response:gsub("%-", " "))))
assert(yes.stage == "confirmed" and yes.name == b)
invalid(A.Confirm(accepted.response))
B.Cancel()
invalid(B.Review(a, offer.code))
assert(A.State().stage == "confirmed") -- A local cancellation cannot change someone else's UI.
cancel()
for _,kind in ipairs({"food","water"}) do
    for stacks = 1,6 do
        local issued = assert(C.Offer(b, kind, #places, stacks))
        local check = assert(B.Review(c, issued.code))
        assert(check.place == riderPlaces[#places] and check.kind == kind and check.stacks == stacks)
        local reply = assert(B.Accept())
        assert(C.Confirm(reply.response))
        cancel()
    end
end
group = {lock,rider,mage}
invalid(A.Offer(b, "summon", 1))
group = {rider,mage}
local limited = assert(C.Offer(b, "food", 1, 2))
assert(B.Review(c, limited.code))
step(179)
assert(B.State().remaining == 1)
step(1)
invalid(B.Accept())
invalid(B.Review(c, limited.code))
invalid(C.State())
group = {lock, rider, mage, helper}
for _,case in ipairs({
    {lock,"afk",true}, {mage,"offline",true}, {rider,"dead",true}, {helper,"afk",true},
    {lock,"combat",true}, {rider,"side","Alliance"}, {helper,"guid","Player-6931-002"},
    {helper,"guid","Player-6933-999"}, {helper,"guid","Player-0-002"},
    {mage,"guid",hidden}, {mage,"first",hidden},
    {helper,"first","Ash"}, {group,"raid",true}, {group,5,player("New", 5, "MAGE")}
}) do
    local token = assert(A.Offer(b, "summon", 1)).code
    assert(B.Review(a,token))
    local old = case[1][case[2]]
    case[1][case[2]] = case[3]
    invalid(A.State())
    case[1][case[2]] = old
    invalid(A.State())
    cancel()
end
assert(A.Offer(b, "summon", 1))
group = {lock,rider,mage}
invalid(A.State())
group = {lock}
assert(#A.Members() == 0)
invalid(A.Offer(b, "summon", 1))
group = {lock,rider,mage,helper}
step(1)
assert(A.Offer(b, "summon", 1))
second = second + 181
invalid(A.State())
step(2)
assert(A.Offer(b, "summon", 1))
step(2)
assert(A.State().remaining == 178)
server = server - 1
invalid(A.State())
server = hidden
invalid(A.Offer(b, "summon", 1))
print("PASS party handoff, 13 task variants, code checks, expiry, roster and privacy safeguards")
