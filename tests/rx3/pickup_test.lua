-- SPDX-License-Identifier: GPL-3.0-only
-- Use the actual request pill and click through the top frame at the player's mouse.
local T = ...
local P = dofile(T.dir .. "/oldnew/lib.lua")(T)
local key = P.key(P.DRIVER)

local function noRequest(w, r, d)
	T.eq(#w:messages("R", P.RIDER), 0, "no booking message")
	for _, line in ipairs(w.whispers) do
		T.ok(line.from ~= P.RIDER or not line.text:find("WTB", 1, true), "no rider whisper")
	end
	T.ok(not r.W.ride and not r.W.Booking.State().active, "no ride or booking")
	T.eq(P.row(d, P.RIDER), nil, "no driver queue entry")
	T.eq(#w.invites, 0, "no group invitation")
	T.eq(d.player.shards, 20, "all shards remain")
	T.eq(w.casts, 0, "no ritual")
	T.eq(#d.W.Drive.Log().rides, 0, "no driver ride logged")
	T.eq(#r.W.db.rides, 0, "no rider history")
	T.clean(w)
end

local function stage(byPlace)
	local w = T.newWorld()
	local d, r = P.driver(w), P.rider(w)
	local other = byPlace and P.driver(w, P.SECOND, { price = 20000, clickerNames = { "Second Helper", "Third Helper" } })
	T.settle(w)
	if other then P.open(w, other) end
	P.open(w, d)
	P.knows(w, r, P.DRIVER)
	if other then
		P.knows(w, r, P.SECOND)
		r.W.UI.Show("place", P.SPOT)
	else
		r.W.UI.Show("confirm", key)
	end
	w:advance(3)
	local first = P.clickWords(r, byPlace and "Summon me · up to %s" or P.REQUEST, "WuberRequestButton")
	w:advance(0.1)
	noRequest(w, r, d)
	T.eq(first:GetAttribute("macrotext"), "", "first click leaves no macro")
	local f = r.env.WuberRX3Pickup
	T.ok(f and T.H.visible(f), "pickup review is visible")
	T.ok(T.H.visible(f.live) and P.sees(r, "Confirm pickup"), "visible live option")
	T.ok(f.route:GetText():find(P.SPOT, 1, true), "review shows the destination")
	T.ok(f.driver:GetText():find(r.W.ShowName(P.DRIVER, "driver"), 1, true), "review identifies the driver")
	T.ok(f.driver:GetText():find("1g", 1, true), "review shows the named driver's exact price")
	T.ok(f.warning:GetText():find("Soul Shard", 1, true), "review explains the cost to the Warlock")
	return w, r, d, f, other
end

T.test("RX3 pickup waits for a separate secure click before asking a driver", function()
	local w, r, d, f = stage()
	w:advance(1)
	noRequest(w, r, d)
	local expected = r.W.RequestWhisper(key)
	local hit = r:clickOn(f.live)
	T.ok(hit ~= f.live and hit:IsProtected(), "secure button above the visible label took the click")
	w:advance(0.3)
	T.ok(not T.H.visible(f), "review closed")
	T.eq(#w:messages("R", P.RIDER), 1, "exactly one request")
	local count = 0
	for _, line in ipairs(w.whispers) do
		if line.from == P.RIDER and line.text:find("WTB", 1, true) then
			count = count + 1
			T.eq(line.to, P.DRIVER, "addressed to selected driver")
			T.eq(line.text, expected, "normal quoted request")
			T.eq(line.how, "macro", "whisper came from the click")
		end
	end
	T.eq(count, 1, "exactly one request whisper")
	T.ok(r.W.ride and r.W.ride.driverKey == key, "the selected ride started")
	T.eq(hit:GetAttribute("macrotext"), "", "confirmation cleared the macro")
	P.reach(w, r, "ingroup")
	T.clean(w)
end)

for _, decline in ipairs({false, true}) do
	local outcome = decline and "stops after a refusal" or "uses one driver at the agreed fare"
	T.test("RX3 pickup by destination " .. outcome, function()
		local w, r, d, f, other = stage(true)
		w:advance(1)
		noRequest(w, r, d)
		if decline then d.W.Drive.Blacklist(P.RIDER, "blocked by hand") end
		local hit = r:clickOn(f.live)
		T.ok(hit:IsProtected(), "secure confirmation")
		T.ok(not r.W.Booking.State().active, "no automatic fallback to another driver")
		local ride = r.W.ride
		T.ok(ride and ride.driverKey == key, "the named driver was asked")
		T.eq(ride.dest, P.SPOT, "same destination")
		T.eq(ride.price, 10000, "the selected driver's exact price")
		w:advance(5)
		if decline then
			T.eq(#w:messages("N", P.DRIVER), 1, "the driver replied with a refusal")
			T.eq(r.W.ride.state, "declined", "the request ended")
		else
			P.reach(w, r, "ingroup")
		end
		T.eq(#w:messages("R", P.RIDER), 1, "only the named driver asked")
		T.eq(P.row(other, P.RIDER), nil, "no second driver's queue")
		for _, line in ipairs(w.whispers) do
			T.ok(line.from ~= P.RIDER or line.to ~= P.SECOND, "no whisper to the other driver")
		end
		T.clean(w)
	end)
end

T.test("RX3 pickup cancel discards the pending request", function()
	local w, r, d, f = stage()
	w:advance(1)
	r:clickOn(f.cancel)
	w:advance(2)
	T.ok(not T.H.visible(f), "review closed")
	noRequest(w, r, d)
end)

T.test("RX3 pickup practice never sends the pending request", function()
	local w, r, d, f = stage()
	w:advance(1)
	r:clickOn(f.practice)
	w:advance(0.3)
	T.ok(T.H.visible(f) and not T.H.visible(f.live), "practice has no live confirmation")
	r:clickOn(f.simulate)
	T.eq(f.title:GetText(), "Practice complete", "sample run finished locally")
	T.ok(f.status:GetText():find("PRACTICE", 1, true), "simulation clearly marked")
	w:advance(32)
	noRequest(w, r, d)
end)

T.test("RX3 pickup rapid second click does not approve a live request", function()
	local w, r, d, f = stage()
	r:clickOn(f.live)
	w:advance(2)
	noRequest(w, r, d)
end)

for _, change in ipairs({ "price", "destination", "driver" }) do
	T.test("RX3 pickup rejects a changed " .. change .. " before the next redraw", function()
		local w, r, d, f = stage(change == "driver")
		w:advance(1)
		local driver = r.W.drivers[key]
		if change == "price" then driver.price = driver.price + 10000
		elseif change == "destination" then driver.dest = "Gadgetzan"
		else r.W.drivers[key] = nil end
		r:clickOn(f.live)
		w:advance(2)
		noRequest(w, r, d)
	end)
end

for _, event in ipairs({ "timeout", "combat", "closing the phone" }) do
	T.test("RX3 pickup dismisses a stale request on " .. event, function()
		local w, r, d, f = stage()
		w:advance(1)
		local live = r:topAt(f.live)
		local point = T.H.rect(f.live)
		T.ok(live and live:IsProtected(), "live button ready")
		if event == "combat" then w:enterCombat(r)
		elseif event == "timeout" then w:advance(30)
		else
			r.W.UI.Toggle(false)
			-- The phone can be visible for a frame while its closing animation starts.
			if T.H.visible(f.live) then r:clickOn(f.live) end
		end
		w:advance(1)
		T.ok(not T.H.visible(f) and not T.H.visible(f.live), "review closed")
		-- The secure button can move back to the request pill on the driver's card.
		T.ok(not T.H.visible(live) or live.pill ~= f.live, "no stale confirmation target")
		T.eq(live:GetAttribute("macrotext"), "", "no stale macro")
		r:clickAt(point.l + point.w / 2, point.b + point.h / 2)
		if event == "combat" then w:leaveCombat(r) end
		w:advance(1)
		noRequest(w, r, d)
	end)
end
