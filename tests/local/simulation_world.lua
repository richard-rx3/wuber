-- SPDX-License-Identifier: GPL-3.0-only
-- From the repository root run lua5.1 tests/local/simulation_world.lua
-- Two independent game windows exercise the installed addon through real buttons.
local path = arg[0]
arg[0] = "tests/run.lua"
local H = dofile("tests/harness.lua")
dofile("tests/local/helpers.lua")(H)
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
        IsInGroup IsInRaid GetNumGroupMembers GetNumSubgroupMembers
        UnitName UnitFullName UnitGUID GetUnitName GetRaidRosterInfo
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
local a, b = "Mira Water", "Emil Rider"
local first = add(a, "WARLOCK", "Ratchet", {autoInvite=true, autoTrade=true, groupShare=true,
    autoPublic=true, autoReply=true, autoAccept=true, watchPublic=true, autoLeave=true})
local second = add(b, "ROGUE", "Orgrimmar")
w:advance(8)
clean()
local W, V = first.W, second.W
local A, B = W.Discovery, V.Discovery
-- Observe the real inline renderer. It must only follow a local driver booking.
local render,frames,last=W.PickupScene.Booking,0
W.PickupScene.Booking=function(scene,place,driver,t,height,calm)
    assert(W.UI.Visible() and W.UI.tab=="Drivers" and A.Active())
    assert(scene.map:IsVisible() and scene.map:GetParent()==W.UI.page.f)
    assert(place==A.Current().place.name and driver=="Ember" and t>=0 and t<=24)
    frames,last=frames+1,t
    render(scene,place,driver,t,height,calm)
    assert(scene.drake:IsVisible() and scene.driver.label:GetText()==driver)
    assert(not scene.you:IsVisible(), "No player position in simulated driver bookings")
end
local function noFlight()
    local scene=W.UI.bookingScene
    assert(not scene or (not scene.map:IsShown() and not scene.map:GetScript("OnUpdate")))
end
assert(not W.Party and not W.UI.Visible() and not V.UI.Visible())
assert(not first.player.group and not second.player.group)
local function click(client, id)
    local target = assert(client.W.UI.controls[id], "Missing " .. id .. " on " .. client.W.UI.tab)
    assert(client:clickOn(target) == target, id)
    clean()
end
local function drivers(client, command)
    client:slash(command)
    clean()
    local ui = client.W.UI
    assert(ui.Visible() and ui.tab == "Drivers", command)
    assert(ui.controls.book1 and ui.controls.book2 and ui.controls.book3)
    assert(not ui.controls.book4 and not ui.controls.Party)
    assert(not client.W.Discovery.Current())
end
drivers(first, "/wuber drivers SM")
assert(W.view.place.name == "Scarlet Monastery")
drivers(second, "/ride discover SM")
-- Even with local history enabled, a simulation must leave the journal untouched.
W.HistoryPreference(true)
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
        assert(#client.W.journal == 0)
        assert(snapshot(client.env.WuberDB) == before[client], "Simulation changed saved data")
    end
end
local function state(d, wanted)
    local s = assert(d.Current(), "Missing simulation for " .. wanted)
    assert(s.state == wanted, "Expected " .. wanted .. ", got " .. tostring(s.state))
    return s
end
local function recap(client, outcome)
    local d = client.W.Discovery
    local s = state(d, outcome)
    assert(not d.Active())
    click(client, "copyRecap")
    local box = assert(client.W.UI.controls.recap)
    local text, range = box:GetText(), H.state[box].highlight
    assert(box:HasFocus() and range and range[1] == 0 and range[2] == -1)
    assert(text == d.Recap() and #text <= box:GetMaxLetters())
    assert(text:find(client.W.VERSION, 1, true) and text:lower():find("simulat", 1, true))
    assert(text:find(s.place.name, 1, true) and text:find(s.driver.name, 1, true))
    assert(text:lower():find(outcome, 1, true))
    for _, item in ipairs({a, b, "12345", "http", "@", "\n", "\r"}) do
        assert(not text:find(item, 1, true), "Unexpected recap data")
    end
    unchanged()
end
-- Plans are opt-in, editable on screen and regenerated from fixed data
-- on selection. Neither test notes nor copied text can initiate a request.
click(first,"together")
for i, name in ipairs({"Ember","Mist","Cinder"}) do
    click(first,"scenario"..i)
    local box=W.UI.controls.testPlan
    first:type(box, "@everyone " .. a .. " http://invalid",false)
    click(first,"copyPlan")
    local note=box:GetText()
    assert(box:HasFocus() and H.state[box].highlight[2]==-1)
    assert(note:find("4.7.0 simulation",1,true) and note:find("/wuber drivers Scarlet Monastery",1,true))
    assert(note:find(name,1,true) and not note:find(a,1,true))
    assert(not note:find("[@|%c]") and not note:find("http",1,true))
    assert(not A.Current() and not B.Current())
    unchanged()
end
click(first,"returnDrivers")
click(first,"change")
first:type(W.UI.controls.query,"Ratchet",true)
clean()
assert(W.UI.tab=="Drivers" and W.view.place.name=="Ratchet")
drivers(first,"/wuber drivers SM")
-- Both windows have the same destination but no booking is shared.
click(first, "book1")
local started = state(A, "requested")
-- Ember waits at the start of the route. One still picture, nothing flies yet.
assert(last==0 and W.UI.bookingScene and not W.UI.bookingScene.map:GetScript("OnUpdate"))
assert(A.Active() and started.place == W.Travel.Find("SM"))
assert(not B.Current() and V.UI.controls.book1 and not W.UI.controls.book1)
assert(not W.UI.controls.copyRecap and not W.UI.controls.recap)
click(second, "book2")
assert(state(B, "requested").driver.name ~= started.driver.name)
first:slash("/wuber drivers Ratchet")
assert(W.UI.tab == "Drivers" and A.Current().place == started.place)
assert(A.Current().started == started.started and not W.UI.controls.book1)
-- Ignore public chat and group events. The clock still runs while browsing other tabs.
w:addBot("Other Player", {spot="Ratchet"})
w:chatFrom("Other Player", "LF summon Ratchet", "CHANNEL", "General")
first:fire("GROUP_ROSTER_UPDATE")
first:fire("CHAT_MSG_SYSTEM", b .. " is already in a group.")
w:advance(2.5)
state(A, "accepted")
assert(W.UI.timer:GetText():find("2s elapsed",1,true))
local map=assert(W.UI.bookingScene).map
assert(map:IsVisible() and map:GetScript("OnUpdate") and last>0 and last<20)
assert(map:GetWidth()==324 and map:GetHeight()==188 and not V.UI.bookingScene)
assert(W.UI.bookingScene.dest.label:GetText()=="Landing")
recap(second, "declined")
click(first, "Trips")
noFlight()
local previous=frames
w:advance(3)
assert(W.UI.tab == "Trips" and frames==previous)
click(first, "Ride")
state(A, "ready")
assert(W.UI.bookingScene.map==map and map:IsVisible() and last>20 and last<24)
w:advance(2.25)
assert(map:IsVisible() and last==24 and not map:GetScript("OnUpdate"))
w:advance(.75)
recap(first, "complete")
noFlight()
state(B, "declined")
-- The tester must explicitly select any recap again after editing the field.
first:type(W.UI.controls.recap, "Private personal note", false)
recap(first, "complete")
click(first, "again")
assert(not A.Current() and not W.UI.controls.recap and W.UI.controls.book1)
-- A non-existent destination and an ambiguous alias cannot silently reuse the previous place.
for _, route in ipairs({"DM", "Unlisted Harbor"}) do
    first:slash("/wuber discover " .. route)
    assert(W.UI.tab == "Ride" and not W.view.place and not W.UI.controls.book1)
    first:type(W.UI.controls.query, route, true)
    clean()
    assert(W.UI.tab == "Ride" and not W.view.place and not A.Current())
end
first:slash("/wuber find Ratchet")
click(first, "route1")
assert(W.UI.tab == "Home" and W.view.place.name == "Ratchet")
click(first, "Drivers")
assert(W.UI.tab == "Drivers" and W.view.place.name == "Ratchet")
-- A click on the old list after editing a destination must refresh, never book.
first:type(W.UI.controls.destination, "SM", false)
click(first, "book1")
assert(not A.Current() and W.view.place.name == "Scarlet Monastery")
assert(W.UI.controls.book1)
click(first, "book1")
assert(state(A, "requested").place.name == "Scarlet Monastery")
click(first, "cancel")
click(first, "again")
first:type(W.UI.controls.destination, "DM", false)
click(first, "book1")
assert(W.UI.tab == "Ride" and not W.view.place and not A.Current())
drivers(first, "/wuber drivers Ratchet")
first:type(W.UI.controls.destination, "SM", false)
click(first, "findDrivers")
assert(W.view.place.name == "Scarlet Monastery")
first:type(W.UI.controls.destination, "Ratchet", true)
assert(W.view.place.name == "Ratchet")
click(first, "book3")
assert(state(A, "requested").place.name == "Ratchet")
w:advance(11)
state(A, "requested")
w:advance(1.5)
recap(first, "expired")
click(first, "again")
click(first, "book1")
w:advance(2.5)
state(A, "accepted")
click(first, "cancel")
noFlight()
w:advance(15)
recap(first, "cancelled")
click(first, "again")
-- Reduced motion samples the wait and each milestone once, retaining all original buttons.
local motion=W.db.theme.motion
W.db.theme.motion="off"
previous=frames
drivers(first,"/wuber drivers Ironforge")
click(first,"book1")
w:advance(2.5)
assert(map:IsVisible() and not map:GetScript("OnUpdate") and last==10)
assert(W.UI.bookingScene.dest.label:GetText()=="Ironforge")
w:advance(3)
assert(map:IsVisible() and not map:GetScript("OnUpdate") and last==24 and frames==previous+3)
assert(first:pressEscape())
noFlight()
W.db.theme.motion=motion
drivers(first,"/wuber drivers Ratchet")
-- A stale completion from the previous request must never advance a new one.
click(first, "book1")
w:advance(5.5)
state(A, "ready")
click(first, "cancel")
click(first, "again")
click(first, "book3")
w:advance(3)
state(A, "requested")
assert(first:pressEscape())
assert(not A.Current() and not W.UI.Visible())
w:advance(13)
assert(not A.Current())
state(B, "declined")
-- Interruptions clear all sessions, including a pending request in a different tab.
for _, event in ipairs({"ZONE_CHANGED_NEW_AREA", "PLAYER_LEAVING_WORLD", "PLAYER_DEAD", "CONFIRM_SUMMON"}) do
    drivers(first, "/wuber drivers Ratchet")
    click(first, "book1")
    click(first, "Studio")
    first:fire(event)
    assert(not A.Current() and not A.Active(), event)
    w:advance(10)
    assert(not A.Current(), event)
    clean()
end
drivers(first, "/wuber drivers SM")
click(first, "book1")
w:advance(2.5)
assert(map:IsVisible())
w:enterCombat(first)
noFlight()
first:slash("/wuber discover SM")
assert(not W.UI.Visible() and not A.Current())
w:leaveCombat(first)
drivers(first, "/wuber drivers Kharanos")
click(first, "book1")
w:advance(3)
assert(map:IsVisible() and W.UI.bookingScene.dest.label:GetText()=="Kharanos")
click(first, "cancel")
drivers(first, "/wuber drivers Ratchet")
click(first, "book3")
first:slash("/wuber practice")
assert(W.Practice.IsShown() and not A.Current())
w:advance(14)
drivers(first, "/wuber discover SM")
assert(not W.Practice.IsShown())
-- Real group membership must not introduce detection, identity reads or cross-client state.
w:group({a, b})
click(second, "again")
click(second, "book3")
click(first, "book1")
w:leave(b)
w:advance(9)
recap(first, "complete")
state(B, "requested")
click(first, "close")
assert(not A.Current() and B.Active())
unchanged()
clean()
local new = w:reload(second, {savedAfterFiles=true, simple=true})
assert(not B.Current() and not new.W.Discovery.Current() and not new.W.UI.Visible())
-- A reload has no delayed login area event. Its first actual area change must clear immediately.
drivers(new, "/wuber drivers SM")
click(new, "book1")
new:fire("ZONE_CHANGED_NEW_AREA")
assert(not new.W.Discovery.Current())
w:advance(15)
assert(not new.W.Discovery.Current())
assert(snapshot(new.env.WuberDB) == before[second] and #new.W.journal == 0)
clean()
print("PASS two independent windows, simulated bookings, cancellation, interruption, recap privacy and zero outbound actions")
