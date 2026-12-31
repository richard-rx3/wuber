-- SPDX-License-Identifier: GPL-3.0-only
-- Theme Studio data, native theme/skin integration and motion through the real addon.
local T = ...
local function login(w, name, saved)
	local r = T.rider(w, name or T.TESTCHAR, { simple = true, saved = saved, noPopups = true })
	local th = r.W.Theme
	T.ok(th.Studio, "studio loaded")
	return r, th, th.Studio
end

T.test("RX3 Studio code is bounded, data-only and omits names and local art", function()
	local w = T.newWorld()
	local r, th, S = login(w)
	local d = S.Default()
	d.accent, d.art, d.glass = "#ffaabb", "local", 40
	local code = S.Encode(d)
	T.ok(#code < 80 and not code:find("local"), "portable, short")
	local imported = S.Decode(code)
	T.eq(imported.art, "none")
	T.eq(imported.accent, "FFAABB")
	T.eq(imported.glass, 40)
	T.eq(d.art, "local", "export does not edit the draft")
	T.eq(S.Effective(), nil, "import is inert")
	for _, bad in ipairs({ false, {}, "", "RX3:2:" .. code:sub(7), code .. " ", code .. ":junk",
		code:gsub("none", "local"), code:gsub("none", "some/path"), code:gsub("40", "41"),
		"return os.execute('x')", ("a"):rep(20000), "|cffffff" .. code }) do
		local x, err = S.Decode(bad)
		T.ok(x == nil and type(err) == "string", "rejected malformed code")
	end
	for k, bad in pairs({ glow = 0/0, glass = 41, corner = -1, dim = 5.1, variant = "bad",
		motion = false, art = "file", base = "00000000", accent = "|||", script = "print" }) do
		local test = S.Default()
		test[k] = bad
		T.eq(S.Preview(test), nil, "reject invalid " .. k)
		T.eq(S.Encode(test), nil, "reject invalid export")
	end
	T.eq(S.Effective(), nil)
	T.clean(w)
end)

T.test("RX3 Studio live preview, compare, cancel and reset preserve the skin and look", function()
	local w = T.newWorld()
	local r, th, S = login(w)
	th.SetTheme("arcane_plasma")
	th.SetLook("glass")
	local original, corner = th.C.accent[1], th.Look("corner")
	local d = S.Default()
	d.motion, d.corner, d.glow, d.glass = "off", 8, 0, 10
	T.ok(S.Preview(d))
	T.eq(S.Current(), nil)
	T.eq(r.W.db.theme, "arcane_plasma")
	T.eq(th.Look("corner"), 8)
	T.eq(th.Look("sheet.radius"), 8)
	T.eq(th.Look("win.radius"), 8 + th.Look("frame"))
	T.eq(th.Look("win.halo")[4], 0)
	T.eq(th.Look("glass"), 10)
	T.ok(th.ReduceMotion())
	T.ok(math.abs(th.C.accent[1] - 166/255) < 0.001, "actual tokens repaint")
	T.ok(S.Cancel())
	T.eq(th.activeTheme, "arcane_plasma")
	T.eq(th.C.accent[1], original)
	T.eq(th.Look("corner"), corner)
	T.ok(S.Save("Forest", d))
	d.motion, d.accent = "normal", "AA00DD"
	T.ok(S.Preview(d))
	T.eq(S.Current().accent, "A6FF00")
	T.eq(S.Effective().accent, "AA00DD")
	T.ok(S.Cancel())
	T.eq(S.Effective().accent, "A6FF00")
	T.ok(S.Reset())
	T.eq(th.activeTheme, "arcane_plasma")
	T.eq(th.LookId(), "glass")
	T.eq(S.List()[1], "Forest")
	T.ok(S.Activate("Forest"))
	th.SetTheme("classic")
	T.eq(S.Effective(), nil)
	T.eq(S.ActiveName(), nil)
	T.eq(th.activeTheme, "classic")
	T.clean(w)
end)

T.test("RX3 Studio per-character selections survive login, saved styles are never overwritten", function()
	local w = T.newWorld()
	local a, th, S = login(w)
	local d = S.Default()
	T.ok(S.Save("Mint", d))
	d.accent = "123456"
	T.eq(S.Save(" mint ", d), nil)
	T.eq(S.Save("|Hbad", d), nil)
	T.eq(S.Save(("X"):rep(25), d), nil)
	T.eq(S.Activate("missing"), nil)
	S.Get("Mint").accent = "000000"
	T.eq(S.Current().accent, "A6FF00")
	T.ok(S.Preview(d))
	local b, _, B = login(w, "Another Rider", w:logout(a))
	T.eq(B.Current(), nil)
	T.eq(B.Get("Mint").accent, "A6FF00")
	T.ok(B.Save("Amber", d))
	T.eq(B.List()[1], "Amber")
	local c, ct, C = login(w, T.TESTCHAR, w:logout(b))
	T.eq(C.ActiveName(), "Mint")
	T.eq(C.Effective().accent, "A6FF00")
	T.ok(math.abs(ct.C.accent[1] - 166/255) < 0.001)
	T.ok(C.Delete("Mint"))
	T.eq(C.ActiveName(), nil)
	T.eq(C.Get("Mint"), nil)
	T.eq(C.List()[1], "Amber")
	T.clean(w)
end)

T.test("RX3 Studio protects text contrast on bright, middle and dark surfaces", function()
	local w = T.newWorld()
	local r, th, S = login(w)
	local d = S.Default()
	local original = th.THEMES.night.c.black[1]
	for _, base in ipairs({ "000000", "FFFFFF", "888888", "F3DF8A", "00FF22", "CC0033", "080C0B" }) do
		d.base, d.accent = base, base
		d.glass, d.glow = 40, 100
		T.ok(S.Preview(d))
		for _, bg in ipairs({ "black", "card", "hover", "raised", "panel" }) do
			for _, fg in ipairs({ "white", "muted", "accent", "red", "gold" }) do
				T.ok(th.Contrast(fg, bg) >= 4.5, base .. " " .. fg .. " on " .. bg)
			end
		end
	end
	d.variant = "quiet"
	T.ok(S.Preview(d))
	T.eq(th.Look("glass"), 0)
	T.ok(th.ReduceMotion())
	T.ok(th.Contrast("accent", "card") >= 7)
	d.variant = "colour"
	T.ok(S.Preview(d))
	T.ok(not th.ReduceMotion())
	T.eq(th.THEMES.night.c.black[1], original, "stock palette unchanged")
	r.W.db.reduceMotion = true
	d.variant, d.motion = "full", "normal"
	T.ok(S.Preview(d))
	T.ok(th.ReduceMotion(), "accessibility setting wins")
	T.clean(w)
end)

T.test("RX3 Studio leaves all nine standard and nine living palettes and a saved look intact", function()
	local w = T.newWorld()
	local r, th, S = login(w)
	th.SetLookValue("corner", 26)
	local worn = th.SaveLook("My own frame")
	local d = S.Default()
	d.motion, d.base = "normal", "FFEFD2"
	local count = 0
	for _, collection in ipairs({ th.THEME_ORDER, th.Skins.Order() }) do
		for _, id in ipairs(collection) do
			count = count + 1
			th.SetTheme(id)
			local before = {}
			for key, rgb in pairs(th.C) do before[key] = table.concat(rgb, ",") end
			T.ok(S.Preview(d))
			T.ok(th.IsLight())
			T.eq(th.Look("corner"), d.corner)
			T.eq(r.W.db.theme, id)
			T.eq(r.W.db.rx3Studio, nil, "preview writes nothing")
			T.ok(S.Cancel())
			T.eq(th.activeTheme, id)
			T.eq(th.LookId(), worn)
			T.eq(th.Look("corner"), 26)
			for key, expected in pairs(before) do
				T.eq(table.concat(th.C[key], ","), expected, "restored " .. id .. " " .. key)
			end
		end
	end
	T.eq(count, 18)
	T.clean(w)
end)

T.test("RX3 Studio off settles animations once, low retains fades, normal honours player preference", function()
	local w = T.newWorld()
	local r, th, S = login(w)
	local f = r.env.CreateFrame("Frame", nil, r.env.UIParent)
	local d, done, progress = S.Default(), 0, 0
	local function finish() done = done + 1 end
	local function step(_, k) progress = k end
	T.ok(S.Preview(d))
	T.eq(S.Motion(), "low")
	T.ok(th.Animate.FadeOut(f, 1, finish))
	th.Glide({}, 1, step, finish)
	T.eq(done, 0)
	d.motion = "off"
	T.ok(S.Preview(d))
	T.eq(S.Motion(), "off")
	T.eq(done, 2)
	T.eq(progress, 1)
	T.ok(not f:IsShown())
	th.Animate.ZoomIn(f, 30, 50)
	T.ok(f:IsShown() and f:GetAlpha() == 1)
	th.Animate.SlideOut(f, 30, 1, finish)
	T.ok(not f:IsShown())
	T.eq(done, 3)
	th.Glide({}, 1, step, finish)
	T.eq(done, 4)
	w:advance(2)
	T.eq(done, 4, "no delayed duplicate callback")
	d.motion = "normal"
	T.ok(S.Preview(d))
	T.ok(not th.ReduceMotion())
	r.W.db.reduceMotion = true
	T.eq(S.Motion(), "low")
	T.ok(th.ReduceMotion())
	T.ok(S.Cancel())
	T.ok(th.ReduceMotion())
	T.clean(w)
end)

T.test("RX3 Studio bad saved data, profile limit and explicit activation", function()
	local w = T.newWorld()
	local r, th, S = login(w, nil, { Wuber = { rx3Studio = {
		pick = "bad", profiles = { ["|H"] = {}, Broken = { base = "123456" }, [1] = false }
	} } })
	T.eq(#S.List(), 0)
	T.eq(S.Effective(), nil)
	local d = S.Default()
	for i = 1, 12 do
		d.art = i % 2 == 1 and "local" or "stars"
		T.ok(S.Save("Look " .. i, d))
	end
	T.eq(S.Save("Overflow", d), nil)
	T.eq(#S.List(), 12)
	T.ok(S.Activate("Look 1"))
	T.eq(S.Current().art, "local")
	T.ok(S.Delete("Look 12"))
	T.eq(S.ActiveName(), "Look 1")
	T.ok(S.Save("Another", d))
	T.eq(S.ActiveName(), "Another")
	T.clean(w)
end)

T.test("RX3 Studio painted Ride and Drive text stays legible during live wallpaper changes", function()
	local drawn = assert(loadfile(T.dir .. "/lib/drawn_contrast.lua"))(T)
	local w = T.newWorld()
	local r, th, S = login(w)
	T.settle(w)
	r.W.UI.Toggle(true)
	w:advance(1)
	local client = T.H.state[r.env.UIParent].client
	local bad, count = {}, { n = 0, seen = {} }
	local d = S.Default()
	d.dim, d.glass, d.glow = 0, 40, 100
	for _, pair in ipairs({
		{ "080C0B", "A6FF00", "aurora", "mix" }, { "F2E1C0", "AC533B", "sunset", "phone" },
		{ "0E2549", "FFBA84", "stars", "glass" }, { "888888", "888888", "none", "slab" },
	}) do
		d.base, d.accent, d.art = unpack(pair)
		th.SetLook(pair[4])
		T.ok(S.Preview(d))
		for _, tab in ipairs({ "Ride", "Drive" }) do
			r.W.UI.SelectTab(tab)
			w:advance(1)
			for behind = 0, 1 do
				drawn.behind(behind)
				drawn.measure(client, r.W.UI.state.win, pair[3] .. " " .. tab .. " on " .. behind, bad, count)
			end
		end
	end
	T.ok(count.n > 120, "enough visible text for contrast checks")
	T.eq(#bad, 0, table.concat(bad, ", ", 1, math.min(#bad, 20)))
	T.clean(w)
end)
