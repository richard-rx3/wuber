-- SPDX-License-Identifier: GPL-3.0-only
-- 4.2.4. Check both ends of discovery and every order a rider can see.
local T = ...
local function pair()
	local w = T.newWorld({ realm = T.H.FOUNDER_REALM })
	local r = T.rider(w, T.TESTCHAR, { spot = "Ratchet", money = 500000 })
	T.settle(w)
	local W = r.W
	for _, name in ipairs({ T.ANITA, T.BOB }) do
		w:addBot(name, { class = "WARLOCK" })
		local fields = { "Undercity", 1458, 500, 500, 30000, "", "open", 1, 2, "", W.VERSION, "", "", "", "Stormrage" }
		w:inject(name, "D~1~" .. table.concat(fields, "~"), "WHISPER", r)
		T.ok(W.drivers[W.Key(name)], "driver's own beacon heard")
	end
	local a, b = W.drivers[W.Key(T.ANITA)], W.drivers[W.Key(T.BOB)]
	if W.TieRank(b.key) < W.TieRank(a.key) then a, b = b, a end
	T.ok(W.TieRank(a.key) < W.TieRank(b.key), "distinct per-rider tie break")
	return w, W, a, b
end

for _, mode in ipairs({ "price", "ready", "best", "offer", "list" }) do
	T.test("RX3 fair ordering ignores legacy flags / " .. mode, function()
		local w, W, first, second = pair()
		local function winner() return W.DriverList.Sorted(mode)[1].key end
		T.eq(winner(), first.key, "normal tie break")
		-- Inject a stale row flag even though current clients no longer set it.
		second.creator, second.vig = true, true
		T.eq(winner(), first.key, "cosmetic flags cannot win a tie")
		first.creator, first.vig, second.creator, second.vig = true, true, nil, nil
		T.eq(winner(), first.key, "cosmetic flags do not demote either driver")
		T.clean(w)
	end)
end

T.test("RX3 fair booking and highlight ignore stale founder data", function()
	local w, W, first, second = pair()
	local function offer() return W.Booking.Plan("Undercity").drivers[1].driver.key end
	T.eq(offer(), first.key, "same destination, same price")
	second.creator = true
	T.eq(offer(), first.key, "fallback booking order stays fair")
	T.eq(W.Prominence(second), W.Prominence(first), "same brightness")
	second.state = "busy"
	T.eq(W.Prominence(second), 0.15, "busy stays dim")
	T.eq(offer(), first.key, "open before busy")
	T.clean(w)
end)

T.test("RX3 discovery respects player choices ahead of legacy names", function()
	local w = T.newWorld({ realm = T.H.FOUNDER_REALM })
	local r = T.rider(w, T.TESTCHAR)
	local W = r.W
	T.settle(w)
	T.ok(W.IsFounder(T.ANITA), "check the ruleset where the old directory ran")
	W.ToggleFav(T.BOB)
	local list = W.KnownDrivers()
	T.eq(list[1].key, W.Key(T.BOB), "favourite first")
	for _, e in ipairs(list) do T.ok(not W.IsFounder(e.key), "no unsolicited legacy directory addresses") end
	W.ToggleFav(T.ANITA)
	local found
	for _, e in ipairs(W.KnownDrivers()) do if e.key == W.Key(T.ANITA) then found = e.fav end end
	T.ok(found, "a player can still choose a former founder")
	T.clean(w)
end)

T.test("RX3 discovery advertises by channel without unsolicited directory beacons", function()
	local w = T.newWorld({ realm = T.H.FOUNDER_REALM })
	local d = T.driver(w, T.BOB, { netOnly = true })
	local r = T.rider(w, T.TESTCHAR)
	T.settle(w)
	T.ok(d.W.OnFounderRuleset(), "legacy directory ruleset")
	r.W.UI.Show("home")
	T.goOnline(d, { wait = 10, price = 10000 })
	T.ok(r.W.drivers[r.W.Key(T.BOB)], "a regular rider still sees the driver")
	T.ok(#T.msgs(w, "D", T.BOB, "CHANNEL") > 0, "channel beacon remains")
	for _, entry in ipairs(w.addonLog) do
		if entry.from == T.BOB and entry.chatType == "WHISPER" and entry.text:match("^D~") then
			T.ok(not d.W.IsFounder(entry.target), "no special directory audience")
		end
	end
	T.clean(w)
end)

T.test("RX3 fair rules are available to the player", function()
	local w, W = pair()
	local text = W.RX3Ranking()
	T.ok(type(text) == "string" and text:find("queues", 1, true) and text:find("priority", 1, true), "ranking summary")
	T.clean(w)
end)
