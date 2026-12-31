-- SPDX-License-Identifier: GPL-3.0-only
-- RX3 payment history and disclosure. Use the game's trade events and the actual Trips view.
local T = ...
local P = dofile(T.dir .. "/oldnew/lib.lua")(T)
local Rides = dofile(T.dir .. "/v3_slots_riding/setup.lua")(T).Rides
local function landed()
	local w = T.newWorld()
	local d, r = P.driver(w), P.rider(w)
	T.settle(w)
	d.W.Drive.SetOpt("autoTrade", false)
	Rides.tradeWindow(r)
	r.W.db.tipPct, r.W.db.autoLeave = 0, false
	P.open(w, d)
	P.knows(w, r, P.DRIVER)
	P.request(w, r, P.DRIVER)
	P.reach(w, r, "ingroup")
	P.cast(w, d, P.RIDER)
	P.portal(w, P.CLICK1, P.CLICK2)
	P.takeSummon(w, r)
	P.reach(w, r, "arrived")
	return w, d, r
end

local function check(w, r, status, amount)
	local W = r.W
	T.eq(#W.db.rides, 1, "single saved record")
	local trip = W.db.rides[1]
	T.eq(trip.receipt, status, "source of payment")
	T.eq(trip.observedGold, amount, "local amount")
	T.eq(trip.price, 10000, "fare preserved")
	T.eq(trip.moneyBefore, nil, "no purse in trip")
	T.eq(trip.crew, nil, "no crew names in trip")
	local data = W.Mod("UI.Rider.Trips").Data()
	T.eq(#data.trips, 1, "single visible record")
	T.eq(data.trips[1].receipt, status, "visible receipt")
	T.ok(data.trips[1].tip():find("1g", 1, true), "tooltip includes the quoted fare")
	T.clean(w)
	return data.trips[1]
end

T.test("RX3 history distinguishes the observed trade including a tip from the fare", function()
	local w, d, r = landed()
	P.pay(w, d, r, 12500, true)
	local row = check(w, r, "trade", 12500)
	T.ok(row.tip():find("1g 25s", 1, true), "observed amount")
	T.eq(r.W.Stats().spent, 10000, "legacy fare total stays compatible")
	r.W.UI.Show("trips")
	w:advance(1)
	local first = r.W.UI.trips.rows[1]
	T.ok(first and first:IsShown(), "first trip visible")
	T.ok(first.sub:GetText():find("Trade", 1, true), "label visible without a tooltip")
	T.clean(w)
end)

T.test("RX3 history makes a purse-only receipt an estimate", function()
	local w, d, r = landed()
	rawset(r.env, "GetPlayerTradeMoney", false)
	P.pay(w, d, r, 10000, true)
	local row = check(w, r, "estimate", 10000)
	T.ok(row.sub:find("Estimated", 1, true), "estimated amount label")
end)

T.test("RX3 history keeps an estimated leg when the next split trade is observed", function()
	local w, d, r = landed()
	local reader = r.env.GetPlayerTradeMoney
	rawset(r.env, "GetPlayerTradeMoney", false)
	P.pay(w, d, r, 5000, true)
	T.eq(r.W.ride.paidSoFar, 5000, "first fallback amount")
	rawset(r.env, "GetPlayerTradeMoney", reader)
	P.pay(w, d, r, 5000, true)
	check(w, r, "estimate", 10000)
end)

T.test("RX3 history shows a partial trade, then replaces it with one complete receipt", function()
	local w, d, r = landed()
	P.pay(w, d, r, 4000, true)
	T.ok(r.W.EndRide("rider"), "end ride early")
	local row = check(w, r, "trade", 4000)
	T.ok(row.sub:find("Partial", 1, true), "partial amount label")
	T.eq(r.W.Stats().rides, 0, "no completed trip yet")
	P.pay(w, d, r, 6000, true)
	row = check(w, r, "trade", 10000)
	T.eq(r.W.Stats().rides, 1, "counted once")
	T.ok(not row.sub:find("Partial", 1, true), "partial label cleared")
end)

T.test("RX3 history retains a visible unconfirmed ride without claiming it was paid", function()
	local w, d, r = landed()
	P.pay(w, d, r, 0, true)
	T.ok(r.W.EndRide("rider"), "end ride")
	local row = check(w, r, "unconfirmed", nil)
	T.ok(row.sub:find("Unconfirmed", 1, true), "visible warning")
	T.eq(r.W.Stats().rides, 0, "not a completed ride")
	T.eq(r.W.Stats().spent, 0, "not a settled fare")
end)

T.test("RX3 old history, gifts and unknown prices cannot become verified receipts", function()
	local w = T.newWorld()
	local r = P.rider(w)
	T.settle(w)
	local W = r.W
	W.AddTrip({at=11, price=10000, dest="Ratchet"})
	W.AddTrip({at=12, price=0, gift=true, dest="Ratchet"})
	W.AddTrip({at=13, price=0, guild=true, dest="Ratchet"})
	W.AddTrip({at=14, dest="Ratchet"})
	local rows = W.Mod("UI.Rider.Trips").Data().trips
	T.eq(rows[1].price, "—", "unknown is not free")
	T.eq(rows[2].price, "On the house", "guild")
	T.eq(rows[3].price, "Gift", "gift")
	T.ok(rows[4].sub:find("Fare", 1, true), "historic quote only")
	T.eq(W.db.rides[1].observedGold, nil, "no history backfill")
	T.clean(w)
end)

T.test("RX3 network disclosure is available from Help, without retired Helper feedback", function()
	local w = T.newWorld()
	local r = P.rider(w)
	T.settle(w)
	local W = r.W
	r.env.WuberHelperData = {}
	local data = W.Mod("UI.Settings.Panel").Data("help")
	local copy = W.RX3Privacy()
	T.ok(#copy > 0 and #copy <= 170, "small onboarding text")
	T.ok(table.concat(data.lines, " "):find(copy, 1, true), "visible under Help")
	for _, row in ipairs(data.rows) do T.ok(row.id ~= "feedback", "no Helper feedback prompt") end
	T.eq(W.Mod("UI.Bug").Acts.send("test text"), false, "retired delivery disabled")
	T.eq(#(W.db.feedback or {}), 0, "no queued feedback")
	local report = W.Mod("UI.Bug").Data({mode="bug", report="sample"})
	T.ok(not report.step2:find("wuber.io", 1, true), "no old report address")
	T.clean(w)
end)


T.test("RX3 setup replay remains player initiated and unavailable during combat", function()
	local w = T.newWorld()
	local r = P.rider(w)
	T.settle(w)
	local W = r.W
	local panel = W.Mod("UI.Settings.Panel")
	local data = panel.Data("help")
	local setup
	for _, line in ipairs(data.rows) do if line.id == "setupRX3" then setup = line end end
	T.ok(setup, "setup is discoverable")
	T.eq(setup.label, "Set up", "visible setup control")
	local called = 0
	local prior = W.UI.RX3Welcome
	W.UI.RX3Welcome = { Open = function(force)
		T.ok(force, "requested replay")
		called = called + 1
		return true
	end }
	w:enterCombat(r)
	T.eq(panel.Acts[setup.act](), false, "combat blocked")
	T.eq(called, 0, "no automatic changes in combat")
	w:leaveCombat(r)
	T.eq(panel.Acts[setup.act](), true, "outside combat")
	T.eq(called, 1, "one explicit replay")
	W.UI.RX3Welcome = prior
	T.clean(w)
end)

T.test("RX3 signal bars open in-game Help without Helper, including on stale data", function()
	local w = T.newWorld()
	local r = P.rider(w)
	T.settle(w)
	local W = r.W
	W.UI.Show("home")
	w:advance(1)
	T.ok(W.UI.ShowHelperCopy(), "show Help")
	w:advance(1)
	T.ok(W.UI.HelpShown(), "in-game network guide")
	T.eq(W.UI.HelperCopyBox(), nil, "no external download dialog")
	T.eq(W.UI.Bug.OpenFeedback(), false, "retired feedback queue")
	T.clean(w)
end)

T.test("RX3 trip history refreshes the receipt after late payment without a second row", function()
	local w, d, r = landed()
	P.pay(w, d, r, 0, true)
	T.ok(r.W.EndRide("rider"), "end while unsettled")
	local page = r.W.Mod("UI.Rider.Trips")
	local out = page.Data()
	T.eq(out.trips[1].receipt, "unconfirmed", "unsettled")
	P.pay(w, d, r, 10000, true)
	page.Data(nil, out)
	T.eq(#out.trips, 1, "same row")
	T.eq(out.trips[1].receipt, "trade", "updated source")
	T.eq(out.trips[1].observedGold, 10000, "late amount")
	T.ok(not out.trips[1].tip():find("unconfirmed", 1, true), "stale warning gone")
	T.clean(w)
end)

T.test("RX3 keeps retired claims closed and identifies the recap as a test build", function()
	local w = T.newWorld()
	local r = P.rider(w)
	T.settle(w)
	local W = r.W
	T.eq(W.Drive.ClaimDue(), nil, "no former Pioneer award")
	local came = false
	W.Drive.ClaimText = function() came = true return "private" end
	T.eq(W.UI.Bug.OpenClaim(), false, "old claim closed")
	T.eq(came, false, "no character report prepared")
	local brand = W.Mod("UI.Rider.Wrapped").Brand(r.env.UIParent)
	T.eq(brand.site:GetText(), "RX3 Test", "no old web link")
	T.clean(w)
end)
