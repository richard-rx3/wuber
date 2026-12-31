-- SPDX-License-Identifier: GPL-3.0-only
-- Opt-in public chat and compact world map pins. Use the real saved variables,
-- settings actions, chat events and the same ride helpers as old/new compatibility.
local T = ...
local P = dofile(T.dir .. "/oldnew/lib.lua")(T)
local function row(mod, page, id)
	for _, group in ipairs(mod.Data(page).groups) do
		for _, r in ipairs(group.rows) do if r.id == id then return r end end
	end
	error("missing setting " .. id)
end

T.test("RX3 new account has no automatic advert or answer", function()
	local w = T.newWorld()
	local d = T.driver(w, T.ANITA, { simple = true })
	T.settle(w)
	local W, o = d.W, d.W.Drive.opts()
	T.eq(W.db.advertOnline, false, "opening will not post")
	T.eq(o.autoReply, false, "public requests stay leads")
	T.eq(o.autoPublic, false, "no automated public invitations")
	T.ok(o.autoInvite, "in-app requests still enabled")
	T.ok(W.RX3IsQuiet(), "quiet by default")
	T.clean(w)
end)

T.test("RX3 legacy default on is not consent and a new explicit choice survives reload", function()
	local w = T.newWorld()
	local db = { advertOnline = true, theme = "fel", mapPins = false, drive = { opts = { autoReply = true, autoInvite = false } } }
	local d = T.driver(w, T.ANITA, { saved = { Wuber = db } })
	T.settle(w)
	local W = d.W
	T.eq(W.db.advertOnline, false, "old default on requires new opt-in")
	T.eq(W.Drive.opts().autoReply, false, "old replies require opt-in")
	T.eq(W.Drive.opts().autoInvite, false, "personal settings kept")
	T.eq(W.db.theme, "fel", "existing colour kept")
	T.eq(W.RX3Pins(), "off", "hidden map stays hidden")
	local pages = W.Mod("UI.Settings.Pages")
	T.ok(row(pages, "driving", "rx3Quiet").on, "driving shows quiet mode")
	pages.Acts.set({ id = "rx3Quiet", on = false })
	T.eq(W.db.advertOnline, true, "post on open requested")
	T.eq(W.Drive.opts().autoReply, true, "reply requested")
	T.eq(W.Drive.opts().autoPublic, false, "no public auto-invites granted")
	pages.Acts.set({ id = "advertOnline", on = false })
	W = w:reload(d).W
	T.settle(w)
	T.eq(W.db.advertOnline, false, "individual advert preference preserved")
	T.eq(W.Drive.opts().autoReply, true, "explicit reply choice kept")
	T.eq(W.RX3IsQuiet(), false, "one response still on")
	W.RX3SetQuiet(true)
	T.eq(W.Drive.opts().autoReply, false, "quiet disables replies again")
	T.eq(W.Drive.opts().autoInvite, false, "own invitation choice preserved")
	T.clean(w)
end)

T.test("RX3 compact map size is independent from visibility, zoom and minimap", function()
	local w = T.newWorld()
	local d = T.rider(w, T.TESTCHAR, { simple = true })
	T.settle(w)
	local W = d.W
	local rows, m = W.Mod("UI.Settings.Rows"), W.Mod("UI.Map.Base")
	w:openMap(d, 1413)
	T.eq(W.RX3Pins(), "small", "compact by default")
	local small, k = m.MapFit()
	T.ok(row(rows, "map", "rx3SmallPins").on, "compact row selected")
	rows.Acts.set({id = "rx3SmallPins", on = false})
	local normal, k2 = m.MapFit()
	T.eq(W.RX3Pins(), "standard", "regular size")
	T.ok(small < normal and k == k2, "only map pins shrank")
	W.RX3SetPins("off")
	T.eq(m.PinsOn(), false, "hidden instantly")
	T.eq(W.db.minimapHidden, false, "minimap setting unaffected")
	W.RX3SetPins("bad")
	T.eq(W.RX3Pins(), "off", "unrecognised choice ignored")
	W.Map.SetShown(true)
	T.eq(W.RX3Pins(), "standard", "size retained when pins shown again")
	W.RX3SetPins("small")
	T.eq(m.MapFit(), small, "small restored")
	W = w:reload(d).W
	T.eq(W.RX3Pins(), "small", "compact survives reload")
	T.clean(w)
end)

for _, quiet in ipairs({true, false}) do
	T.test("RX3 actual public request, quiet " .. tostring(quiet), function()
		local w = T.newWorld()
		local d = P.driver(w)
		local caller = "Other Traveller"
		w:addBot(caller, {spot = "Orgrimmar", class = "MAGE"})
		T.settle(w)
		if not quiet then d.W.RX3SetQuiet(false) end
		P.open(w, d, true)
		local adverts = 0
		for _, line in ipairs(w.chatPosts or {}) do
			if line.from == P.DRIVER and line.text:find("[Wuber]", 1, true) then adverts = adverts + 1 end
		end
		T.eq(adverts, quiet and 0 or 1, "Open click")
		w:chatFrom(caller, "WTB summon to Ratchet", "CHANNEL", "Trade")
		w:advance(5)
		local replies = 0
		for _, line in ipairs(w.whispers) do
			if line.from == P.DRIVER and line.to == caller then replies = replies + 1 end
		end
		T.eq(replies, quiet and 0 or 1, "automatic whisper count")
		T.clean(w)
	end)
end

T.test("RX3 quiet mode retains driver discovery and direct app booking", function()
	local w = T.newWorld()
	local d, r = P.driver(w), P.rider(w)
	T.settle(w)
	T.ok(d.W.RX3IsQuiet(), "quiet default")
	P.open(w, d)
	P.knows(w, r, P.DRIVER)
	P.request(w, r, P.DRIVER)
	P.reach(w, r, "ingroup")
	T.clean(w)
end)

T.test("RX3 Quiet mode and Compact pins work from the visible settings switches", function()
	local w = T.newWorld()
	local d = T.driver(w, T.BOB)
	T.settle(w)
	local W = d.W
	W.UI.Toggle(true)
	w:advance(3)
	local function tap(page, key)
		W.UI.OpenSettings(page)
		w:advance(1)
		local ctrl = W.UI.settings.controls[key]
		T.ok(ctrl, key .. " is in settings")
		d:scrollIntoView(ctrl)
		w:advance(0.25)
		d:click(ctrl)
		w:advance(0.5)
	end
	tap("driving", "rx3Quiet")
	T.eq(W.RX3IsQuiet(), false, "quiet switched off")
	T.eq(W.db.advertOnline, true, "Open now advertises")
	T.eq(W.Drive.opts().autoReply, true, "reply switch on")
	T.eq(W.Drive.opts().autoPublic, false, "no public auto-invites")
	tap("driving", "rx3Quiet")
	T.ok(W.RX3IsQuiet(), "quiet restored")
	tap("map", "rx3SmallPins")
	T.eq(W.RX3Pins(), "standard", "full pin size")
	tap("map", "mapPins")
	T.eq(W.RX3Pins(), "off", "visibility setting works too")
	T.clean(w)
end)

T.test("RX3 visible map circles are 18 pixels or 24 pixels, and can be hidden", function()
	local w = T.newWorld()
	local r = T.rider(w, T.TESTCHAR)
	T.settle(w)
	local W = r.W
	local key = W.Key("Other Driver")
	W.drivers[key] = { key = key, name = "Other Driver", dest = "Ratchet", price = 15000,
		state = "open", team = 3, seats = 4, mapID = 1413, x = 0.5, y = 0.5, heard = r.env.GetTime() }
	local wm = r.env.WorldMapFrame
	wm:SetSize(1054, 768)
	wm.ScrollContainer:SetSize(1054, 701)
	r.mapCanvas:SetScale(701 / 668)
	W.Map.Open(1413)
	w:advance(1)
	local function width()
		for _, pin in ipairs(W.Mod("UI.Map.Base").pins) do
			if pin.key == key and pin:IsShown() then return math.floor(T.H.rect(pin.edge).w + 0.5) end
		end
	end
	T.eq(width(), 18, "compact")
	W.RX3SetPins("standard")
	w:advance(0.25)
	T.eq(width(), 24, "standard")
	W.RX3SetPins("off")
	w:advance(0.25)
	T.eq(width(), nil, "hidden")
	T.clean(w)
end)
