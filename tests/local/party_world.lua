-- SPDX-License-Identifier: GPL-3.0-only
-- From the repository root: lua5.1 tests/local/party_world.lua
-- Four independent clients load the complete, unmodified Wuber.toc.
-- The test hands digits from one player to another, as players would by voice.
local path = arg[0]
arg[0] = "tests/run.lua"
local H = dofile("tests/harness.lua")
arg[0] = path
local w = H.NewWorld({frameStep=0.25})
local attempted = {}

-- Observe the actual game API surface before loading the addon. Keep the
-- simulator's normal implementations, including its rejected-action checks.
local function observe(api, keys)
    for key in keys:gmatch("%S+") do
        local original = api and api[key]
        if type(original) == "function" then
            local label = key
            api[key] = function(...)
                attempted[#attempted+1] = label
                return original(...)
            end
        end
    end
end
local function prepare(env)
    observe(env, [[SendChatMessage SendAddonMessage RegisterAddonMessagePrefix
        ChatFrame_OpenChat ChatFrame_AddMessageEventFilter JoinChannelByName
        JoinTemporaryChannel LeaveChannelByName SetChannelPassword SendMail
        InviteUnit AcceptGroup DeclineGroup LeaveParty UninviteUnit
        ConfirmSummon CancelSummon CastSpellByName TargetUnit FollowUnit
        InitiateTrade AcceptTrade CancelTrade SetTradeMoney PickupContainerItem]])
    observe(env.C_ChatInfo, [[SendAddonMessage SendAddonMessageLogged
        SendChatMessage RegisterAddonMessagePrefix RequestCanLocalWhisperTarget]])
    observe(env.C_PartyInfo, "InviteUnit LeaveParty ConvertToRaid PromoteToLeader")
    observe(env.C_Container, "PickupContainerItem UseContainerItem")
end

local function clean()
    assert(#w.errors == 0, table.concat(w.errors, "\n"))
    assert(#w.violations == 0, table.concat(w.violations, "\n"))
    assert(#attempted == 0, "Unexpected API activity: " .. table.concat(attempted, ", "))
    assert(#w.blocked == 0 and #w.addonLog == 0 and #w.whispers == 0 and #w.macros == 0)
    assert(#w.invites == 0 and #w.summons == 0 and w.casts == 0)
    assert((w.tradeOpens or 0) == 0 and w.trades == 0)
    for asset in pairs(w.missingFiles) do error("Missing asset " .. asset) end
    for _, c in ipairs(w.clients) do
        assert(next(c.prefixes) == nil and next(c.chatFilters) == nil)
        assert(c.player.money == 12345 and c.player.shards == 10 and not c.chatBox)
        assert(not c.skipped and #c.notLoaded == 0)
    end
end
local function add(name, class, spot, old)
    return w:addClient(name, {class=class, spot=spot, faction="Horde", prepare=prepare,
        money=12345, shards=10, savedAfterFiles=true, saved={Wuber=old}})
end
local a, b, c, d = "Ash Ember", "Emil Rider", "Mira Water", "Elly Dawn"
local warlock = add(a,"WARLOCK","Ratchet", {autoInvite=true, autoTrade=true, groupShare=true,
    autoPublic=true, autoReply=true, autoAccept=true, watchPublic=true, autoLeave=true})
local rider = add(b,"ROGUE","Orgrimmar")
local mage = add(c,"MAGE","Ratchet")
local helper = add(d,"HUNTER","Ratchet")
w:group({a,b,c,d})
w:advance(8)
clean()
local A, B, C, D = warlock.W.Party, rider.W.Party, mage.W.Party, helper.W.Party
local function party(client)
    client.W.Show("Party")
    assert(client.W.UI.Visible() and client.W.UI.tab == "Party")
end
for _, client in ipairs(w.clients) do party(client) end
-- Neither party member identities, confirmation digits, nor the plan itself
-- should enter saved data. Capture the complete DB after initial setup.
local function snapshot(data)
    if type(data) ~= "table" then return type(data) .. ":" .. tostring(data) end
    local fields = {}
    for key, value in pairs(data) do
        fields[#fields+1] = snapshot(key) .. "=" .. snapshot(value)
    end
    table.sort(fields)
    return "{" .. table.concat(fields, ",") .. "}"
end
local before = {}
for _, client in ipairs(w.clients) do
    before[client] = snapshot(assert(client.env.WuberDB))
end
local function unchanged()
    for _, client in ipairs(w.clients) do
        assert(snapshot(client.env.WuberDB) == before[client], "Plan changed saved data")
    end
end
assert(#A.Members() == 3)
local ratchet = assert(warlock.W.Travel.Find("Ratchet"))
local offer = assert(A.Offer(b, "summon", ratchet))
assert(offer.stage == "offer" and offer.name == b)
warlock.W.UI.Draw()
assert(not B.State() and not C.State() and not D.State())
assert(not D.Review(a, offer.code), "A different party member must not use this code")
local pending = assert(B.Review(a, offer.code))
assert(pending.place == rider.W.Travel.Find("Ratchet") and pending.stage == "review")
assert(not pending.response)
rider.W.UI.Draw()
w:advance(2)
local agreed = assert(B.Accept())
assert(agreed.stage == "accepted" and A.State().stage == "offer")
assert(not A.Confirm(""), "An explicit reply is required")
assert(A.Confirm(agreed.response).stage == "confirmed")
warlock.W.UI.Draw()
rider.W.UI.Draw()
-- Public chatter, group events and a failed invite message must have no effect.
w:addBot("Other Player",{spot="Ratchet"})
w:chatFrom("Other Player","Can Wuber help me?","SAY")
w:chatFrom("Other Player","LF summon Ratchet","CHANNEL","General")
warlock:fire("CHAT_MSG_SYSTEM", b .. " is already in a group.")
w:advance(40)
assert(A.State().stage == "confirmed" and B.State().stage == "accepted")
assert(not C.State() and not D.State())
for _, client in ipairs(w.clients) do
    assert(#client.W.journal == 0, "An agreement is not a completed trip")
end
unchanged()
clean()
-- Confirmation cannot extend the original 180-second window.
-- One user browses a different page while the other's timer is visible.
warlock.W.Show("Ride")
w:advance(137)
local left = assert(A.State()).remaining
assert(left > 0 and left <= 2 and left == B.State().remaining)
assert(rider.W.UI.timer and warlock.W.view.active and rider.W.view.active)
w:advance(3)
assert(not rider.W.UI.timer and not warlock.W.view.active and not rider.W.view.active)
assert(not A.State() and not B.State())
assert(not B.Review(a,offer.code) and not A.Confirm(agreed.response))
party(warlock)
clean()
-- Mage handoff in the same clients. Closing is local, including after consent.
local delivery = assert(C.Offer(b,"water",mage.W.Travel.Find("Ratchet"),3))
assert(B.Review(c,delivery.code).stacks == 3)
local reply = assert(B.Accept())
assert(C.Confirm(reply.response).kind == "water")
mage.W.UI.Draw()
rider.W.UI.Draw()
rider.W.UI.Close()
assert(not B.State() and C.State().stage == "confirmed")
mage.W.UI.Close()
assert(not C.State())
party(rider)
-- Local invalidation must fail closed when unit details are unavailable.
local retry = assert(A.Offer(b,"summon",ratchet))
assert(B.Review(a,retry.code))
warlock.W.UI.Draw()
rider.W.UI.Draw()
warlock:secret("guid")
warlock:fire("GROUP_ROSTER_UPDATE")
assert(not warlock.W.view.active and not A.State())
warlock:unsecret()
assert(not A.State(), "A stale offer came back")
-- A lesson cannot coexist with a pending live plan, even during review.
rider:slash("/wuber practice")
assert(rider.W.Practice.IsShown() and not B.State() and not rider.W.view.active)
w:chatFrom("Other Player","Is Wuber any good?","SAY")
w:advance(20)
party(rider)
assert(not rider.W.Practice.IsShown())
clean()
-- Closing the game UI, changing zones or starting combat cancels locally.
for _,event in ipairs({"ZONE_CHANGED_NEW_AREA","PLAYER_REGEN_DISABLED","PLAYER_LEAVING_WORLD"}) do
    assert(A.Offer(b,"summon",ratchet))
    warlock.W.UI.Draw()
    warlock:fire(event)
    assert(not warlock.W.view.active and not A.State(),event)
    w:advance(2)
    party(warlock)
end
w:advance(2)
-- The game removing a helper must invalidate the handoff on both sides.
local final = assert(A.Offer(b,"summon",ratchet))
assert(B.Review(a,final.code))
warlock.W.UI.Draw()
rider.W.UI.Draw()
w:leave(d)
w:advance(2)
assert(not warlock.W.view.active and not rider.W.view.active)
assert(not B.Accept() and not A.State() and not B.State())
assert(not A.Offer(b,"summon",ratchet))
unchanged()
clean()
print("PASS full addon, four players, summon and Mage handoffs, expiry, cancellation, lost helper and zero outbound actions")
