-- SPDX-License-Identifier: GPL-3.0-only
-- A late purse change without a matching trade amount is a local observation, never a receipt.
local T = ...
local P = dofile(T.dir .. "/oldnew/lib.lua")(T)
local Rides = dofile(T.dir .. "/v3_slots_riding/setup.lua")(T).Rides
local NOTICE = "Payment unconfirmed"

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
	T.eq(r.W.ride.price, 10000, "1g fare")
	return w, d, r
end

local function trade(w, from, to, gold)
	T.ok(w:openTrade(from, to), "trade opens")
	w:advance(1)
	if gold > 0 then w:typeTradeMoney(from.player or from, gold, 0, 0) end
	w:advance(0.2)
	w:tradeAccept(to)
	w:tradeAccept(from)
	T.ok(not (from.player or from).trade, "both accepted and the window closed")
end

local function notices(client)
	local n = 0
	for _, line in ipairs(client.chatLines) do
		if line:find(NOTICE, 1, true) then n = n + 1 end
	end
	return n
end

local function localOnly(w)
	for _, log in ipairs({w.whispers, w.addonLog}) do
		for _, entry in ipairs(log) do
			T.ok(not entry.text:find(NOTICE, 1, true), "the warning never leaves the client")
		end
	end
	T.clean(w)
end

local function unpaid(d, r)
	T.eq(r.W.ride.paid, nil, "rider has no receipt")
	T.eq(r.W.ride.paidSoFar or 0, 0, "no partial payment")
	T.eq(P.row(d, P.RIDER).paid or 0, 0, "driver has no payment")
	T.eq(d.W.Drive.session.copper, 0, "driver has no earnings")
end

for _, side in ipairs({"rider", "driver"}) do
	T.test("RX3 " .. side .. ": one notice per client even with late purse movement", function()
		local w, d, r = landed()
		local c = side == "rider" and r or d
		trade(w, r, d, 0)
		w:advance(1)
		c.player.money = c.player.money + (side == "rider" and -10000 or 10000)
		c:fire("PLAYER_MONEY")
		w:advance(0.1)
		c:fire("PLAYER_MONEY") -- duplicate event, same balance
		w:advance(3.4)
		unpaid(d, r)
		T.eq(notices(r), 1, "one local warning for the rider")
		T.eq(notices(d), 1, "one local warning for the driver")
		localOnly(w)
	end)
end

T.test("RX3 no automatic second request while checking a completed empty trade", function()
	local w, d, r = landed()
	local dr = d.W.Drive
	local calls, open = 0, d.env.InitiateTrade
	d.env.InitiateTrade = function(...)
		calls = calls + 1
		return open(...)
	end
	dr.SetOpt("autoTrade", true)
	dr.SetOpt("remindPay", true)
	P.wait(w, 5, "first automatic trade opens", function() return r.player.trade ~= nil end)
	T.eq(calls, 1, "control: an automatic request worked")
	w:advance(0.5)
	w:tradeAccept(d)
	w:tradeAccept(r)
	T.ok(not r.player.trade, "empty trade closed")
	w:advance(25)
	unpaid(d, r)
	T.eq(calls, 1, "no automatic second request")
	T.ok(not r.player.trade and not d.player.trade, "trade remains closed")
	T.ok(not d.env.WuberDriveButton.title:GetText():find("Remind", 1, true), "no reminder offered")
	T.eq(notices(d), 1, "driver warned once without a purse change")
	T.eq(notices(r), 1, "rider warned once without a purse change")
	trade(w, r, d, 1)
	w:advance(4)
	T.eq(r.W.ride.paid, 10000, "manual payment still works")
	T.eq(dr.session.copper, 10000, "manual payment counted once")
	T.eq(notices(r) + notices(d), 2, "no new warning after a manual payment")
	localOnly(w)
end)

for _, reader in ipairs({"normal", "missing"}) do
	T.test("RX3 prompt payment settles once without an uncertainty notice / " .. reader, function()
		local w, d, r = landed()
		if reader == "missing" then
			rawset(r.env, "GetPlayerTradeMoney", false)
			rawset(d.env, "GetTargetTradeMoney", false)
		end
		trade(w, r, d, 1)
		w:advance(4)
		T.eq(r.W.ride.paid, 10000, "rider paid the fare")
		T.eq(d.W.Drive.session.copper, 10000, "driver recorded the fare")
		T.eq(notices(r) + notices(d), 0, "no warnings for an ordinary trade")
		localOnly(w)
	end)
end

T.test("RX3 a separate trade with a stranger is not an uncertain ride payment", function()
	local w, d, r = landed()
	local stranger = w:addBot("Other Player", {spot = P.SPOT, class = "MAGE", money = 100000})
	trade(w, r, stranger, 1)
	w:advance(1)
	trade(w, stranger, d, 0)
	w:advance(1)
	d.player.money = d.player.money + 10000
	d:fire("PLAYER_MONEY")
	w:advance(3.5)
	unpaid(d, r)
	T.eq(notices(r) + notices(d), 0, "neither trade involved a fare")
	localOnly(w)
end)

-- Simulate a real payment whose wallet callbacks miss the fallback window.
-- Exercise the solo driver's policy too, without the usual manual-review rule for clickers.
T.test("RX3 uncertain payment cannot trigger an automatic block or a collection letter", function()
	local w, d, r = landed()
	local before, after = d.player.money, w.after
	function w:after(t, fn, c, name, ...)
		if name == "trade money" then t = 1 end
		return after(self, t, fn, c, name, ...)
	end
	rawset(r.env, "GetPlayerTradeMoney", false)
	rawset(d.env, "GetTargetTradeMoney", false)
	local dr = d.W.Drive
	dr.SetOpt("autoBlock", true)
	dr.DriverDecides = function() return false end
	local mail = 0
	dr.MailOwes = function() mail = mail + 1 end
	trade(w, r, d, 1)
	w:advance(5)
	T.eq(d.player.money - before, 10000, "game transferred actual gold")
	T.eq(notices(d), 1, "manual confirmation needed")
	T.eq(notices(r), 1, "rider knows to verify before paying again")
	local c = P.row(d, P.RIDER)
	T.ok(c.paymentUnconfirmed, "driver has no conclusive amount")
	dr.NonPayer(c)
	T.eq(dr.BlockEntry(P.key(P.RIDER)), nil, "no automatic block")
	T.eq(mail, 0, "no automatic request for payment by mail")
	localOnly(w)
end)
