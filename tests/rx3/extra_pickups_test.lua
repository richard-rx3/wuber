-- SPDX-License-Identifier: GPL-3.0-only
-- Alternate ways of asking a Warlock must also wait for pickup approval.
local T = ...
local function scene()
	local w = T.newWorld()
	local d = T.driver(w, T.ANITA)
	local r = T.rider(w, T.TESTCHAR)
	T.settle(w)
	r.W.db.coach, r.W.db.sizeAsked, r.W.Char().wizard = true, true, true
	return w, r, d
end

local function press(w, r, button, secure, delay)
	T.ok(button and button:IsVisible(), "visible pickup control")
	local p = T.H.rect(button)
	local x, y = p.l + p.w / 2, p.b + p.h / 2
	r:moveMouse(x, y)
	local clicked = r:clickAt(x, y)
	T.ok(clicked, "the control took the click")
	if secure then T.eq(clicked, r.env[secure], "the secure button took the click") end
	w:advance(delay or 1.5)
end

local function pickup(r)
	local f = r.env.WuberRX3Pickup
	T.ok(f and f:IsVisible(), "review pickup before asking anyone")
	return f
end

local function sent(w, r, prefix, kind)
	local count = 0
	for _, e in ipairs(w.addonLog) do
		if e.from == r.player.name and e.prefix == prefix and T.fields(e)[1] == kind then count = count + 1 end
	end
	return count
end

local function requests(w, r)
	local messages = {}
	for _, e in ipairs(w.whispers) do
		if e.from == r.player.name and e.text:match("^WTB summon") then messages[#messages + 1] = e end
	end
	return messages
end

local function nobody(w, r)
	T.eq(sent(w, r, "WUBER", "R"), 0, "no driver requests")
	T.eq(sent(w, r, "WUBERT", "RQ"), 0, "no raid requests")
	T.eq(#requests(w, r), 0, "no summon whisper")
	T.ok(not r.W.RideActive(), "no ride started")
	T.eq(#w.invites, 0, "no invitations")
	T.eq(w.casts, 0, "no rituals")
end

local function raid()
	local w, r, d = scene()
	w:group({ d.player.name, r.player.name })
	w:advance(2)
	T.ok(d.W.Drive.SetMode("raid"), "leader selected raid summons")
	T.ok(d.W.Drive.SetRaidRun(true), "leader started raid summons")
	r.W.UI.Show("home")
	w:advance(5)
	T.ok(r.W.UI.RaidHere(), "rider sees the leader")
	return w, r, d
end

local function reviewRaid(w, r, delay)
	local main = r.W.UI.state.screens.home.main
	T.eq(main.mode, "raid", "the home button asks the raid")
	press(w, r, main, nil, delay)
	nobody(w, r)
	return pickup(r)
end

T.test("RX3 raid pickup waits for consent, then queues once and still allows immediate cancellation", function()
	local w, r, d = raid()
	local key = r.W.myKey
	local f = reviewRaid(w, r)
	T.ok(not d.W.Drive.raidRows[key], "not in the leader's queue")
	press(w, r, f.cancel)
	T.ok(not f:IsVisible(), "review closed")
	nobody(w, r)
	T.eq(sent(w, r, "WUBERT", "RN"), 0, "nothing to retract")
	f = reviewRaid(w, r)
	press(w, r, f.raid)
	T.eq(sent(w, r, "WUBERT", "RQ"), 1, "only one request")
	T.ok(d.W.Drive.raidRows[key], "the leader queued the rider")
	T.ok(not f:IsVisible(), "approval closed the review")
	r.W.Mod("UI.Rider.Confirm").Acts.raidCancel()
	w:advance(2)
	T.eq(sent(w, r, "WUBERT", "RN"), 1, "the rider can still cancel")
	T.ok(not d.W.Drive.raidRows[key], "off the leader's list")
	T.clean(w)
end)

T.test("RX3 a raid that stops during pickup review receives no request", function()
	local w, r, d = raid()
	local f = reviewRaid(w, r)
	T.ok(d.W.Drive.SetRaidRun(false), "leader stopped")
	w:advance(3)
	T.ok(not r.W.UI.RaidHere(), "rider sees that summons ended")
	if f:IsVisible() then press(w, r, f.raid) end
	nobody(w, r)
	T.clean(w)
end)

T.test("RX3 a rapid second click cannot approve a raid pickup", function()
	local w, r = raid()
	local f = reviewRaid(w, r, 0.1)
	r:clickOn(f.raid)
	w:advance(2)
	nobody(w, r)
	T.clean(w)
end)

for _, difference in ipairs({ 0, 5000 }) do
	T.test("RX3 Ask again reviews the driver before rebooking, price decrease " .. difference, function()
		local w, r, d = scene()
		T.goOnline(d)
		local W, key = r.W, d.W.myKey
		local current = W.drivers[key]
		T.ok(current, "driver online")
		W.ride = { id = "old", driver = current.name, driverKey = key, addr = current.addr,
			state = "declined", reason = "invite", price = current.price + difference, dest = current.dest,
			at = r.env.GetTime(), changed = r.env.GetTime() }
		W.UI.Show("sorry")
		w:advance(3)
		local sorry = W.UI.state.screens.sorry
		T.eq(sorry.does, "same", "Ask again is available")
		press(w, r, sorry.again)
		nobody(w, r)
		T.eq(W.UI.state.screen, "confirm", "driver card opened")
		T.eq(W.UI.state.confirmKey, key, "same driver")
		T.clean(w)
	end)
end

local function seller()
	local w, r = scene()
	w:addBot("Market Seller", { class = "WARLOCK" })
	r.W.db.heardSellers = true
	r.W.UI.Show("home")
	w:advance(3)
	w:chatFrom("Market Seller", "WTS summons to Undercity 2g", "CHANNEL", "Trade")
	w:advance(3)
	local row = r.W.UI.state.screens.home.heardPool[1]
	T.ok(row and r:scrollIntoView(row.button), "seller's Whisper button in view")
	w:advance(1.5)
	return w, r, row
end

local function reviewSeller(w, r, row, delay)
	press(w, r, row.button, "WuberHeardButton", delay)
	nobody(w, r)
	T.eq(r.env.WuberHeardButton:GetAttribute("macrotext"), "", "review holds no armed whisper")
	T.ok(not r.W.Heard.WasWhispered("market seller"), "review has not used a whisper")
	return pickup(r)
end

T.test("RX3 Heard waits for pickup approval and the hardware click sends just one whisper", function()
	local w, r, row = seller()
	local f = reviewSeller(w, r, row)
	press(w, r, f.cancel)
	nobody(w, r)
	T.ok(not f:IsVisible(), "review closed")
	f = reviewSeller(w, r, row)
	press(w, r, f.heard, "WuberHeardButton")
	local messages = requests(w, r)
	T.eq(#messages, 1, "one seller contacted")
	T.eq(messages[1].to, "Market Seller", "reviewed seller")
	T.eq(messages[1].how, "macro", "secure whisper only")
	T.eq(messages[1].text, "WTB summon to Undercity for 2g", "reviewed destination and fare")
	T.ok(r.W.Heard.WasWhispered("market seller"), "remember the actual send")
	T.ok(not f:IsVisible(), "review is closed")
	T.eq(sent(w, r, "WUBER", "R"), 0, "a seller is not a listed driver")
	T.clean(w)
end)

T.test("RX3 a rapid second click cannot approve a seller whisper", function()
	local w, r, row = seller()
	local f = reviewSeller(w, r, row, 0.1)
	r:clickOn(f.heard)
	w:advance(2)
	nobody(w, r)
	T.clean(w)
end)

T.test("RX3 a hidden seller receives no whisper after pickup review", function()
	local w, r, row = seller()
	local f = reviewSeller(w, r, row)
	r.W.Heard.Hide("market seller")
	w:advance(1)
	if f:IsVisible() and f.heard:IsVisible() then press(w, r, f.heard) end
	nobody(w, r)
	T.clean(w)
end)

T.test("RX3 a seller changing the price during review receives no whisper", function()
	local w, r, row = seller()
	local f = reviewSeller(w, r, row)
	w:chatFrom("Market Seller", "WTS summons to Undercity 3g", "CHANNEL", "Trade")
	w:advance(1.5)
	T.eq(r.W.Heard.List()[1].price, 30000, "seller now asks for 3g")
	if f:IsVisible() and f.heard:IsVisible() then press(w, r, f.heard) end
	nobody(w, r)
	T.clean(w)
end)
