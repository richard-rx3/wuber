-- SPDX-License-Identifier: GPL-3.0-only
-- The real seven-piece glass, the live draft entry point and the game's texture lookup boundary.
local T = ...
local wallpaper = "Interface\\AddOns\\WuberMedia\\Wallpaper.tga"

local function phone()
	local w = T.newWorld()
	local r = T.rider(w, T.TESTCHAR, { simple = true, noPopups = true })
	local W = r.W
	T.settle(w)
	W.UI.Show("home")
	w:advance(2)
	local g = W.UI.state.phone.glass
	T.ok(g and W.UI.StudioArt, "art module loaded with the phone")
	T.eq(g.studioArt, nil, "existing looks allocate no wallpaper")
	local draft = W.Theme.Studio.Default()
	draft.art, draft.dim, draft.motion = "aurora", 0, "normal"
	W.db.fx, W.db.reduceMotion, W.db.particleIntensity = "full", false, "normal"
	return w, r, W, g, draft
end

local function alpha(sheet) return select(4, sheet[6]:GetVertexColor()) end

T.test("RX3 artwork uses masked, reusable layers and follows the live draft", function()
	local w, r, W, g, d = phone()
	T.ok(W.Theme.Studio.Preview(d), "preview accepted")
	local a = g.studioArt
	T.ok(a and a.picture[6]:IsVisible(), "aurora paints the phone")
	local count = #g.pane.all
	local seen = {}
	for _, name in ipairs({ "aurora", "sunset", "stars" }) do
		d.art, d.dim, d.motion = name, 0, "off"
		T.ok(W.Theme.Studio.Preview(d), "preview accepted")
		local file = a.picture[6]:GetTextureFilePath()
		T.ok(not seen[file] and file:find("Wuber\\Media\\v3\\", 1, true), "different bundled art")
		seen[file] = true
		local full = alpha(a.picture)
		d.dim = 50
		T.ok(W.Theme.Studio.Preview(d), "dim accepted")
		T.eq(alpha(a.picture), full / 2, "half dim")
		T.eq(#g.pane.all, count, "no stacking on change")
	end
	for _, setting in ipairs({ { "dim", 100 }, { "variant", "quiet" }, { "variant", "colour" },
		{ "art", "none" } }) do
		d.variant, d.art, d.dim = "full", "aurora", 25
		d[setting[1]] = setting[2]
		T.ok(W.Theme.Studio.Preview(d), "preview accepted")
		T.ok(not a.picture[6]:IsShown() and not a.wash[6]:IsShown(), "plain glass")
	end
	d.art = "Interface\\Other.tga"
	T.ok(not W.Theme.Studio.Preview(d), "invalid wallpaper refused")
	T.eq(r.texturePaths["Interface\\Other.tga"], nil, "no player-provided paths")
	T.eq(r.texturePaths[wallpaper], nil, "no probe for bundled styles")
	T.clean(w)
end)

T.test("RX3 studio glow sleeps when hidden, reduced, off, in combat or reviewing a pickup", function()
	local w, r, W, g, d = phone()
	T.ok(W.Theme.Studio.Preview(d), "preview accepted")
	local a = g.studioArt
	local first = alpha(a.picture)
	w:advance(0.8)
	T.ok(alpha(a.picture) ~= first, "gentle pulse is live")
	W.UI.Pickup.Practice()
	local paused = alpha(a.picture)
	w:advance(1)
	T.eq(alpha(a.picture), paused, "pickup freezes motion")
	T.eq(a.clock:GetScript("OnUpdate"), nil, "no idle update during a review")
	W.UI.Pickup.Close()
	w:advance(0.5)
	T.ok(alpha(a.picture) ~= paused, "review dismissed")
	w:enterCombat(r)
	T.eq(a.clock:GetScript("OnUpdate"), nil, "fight")
	w:leaveCombat(r)
	w:advance(0.4)
	T.ok(a.clock:GetScript("OnUpdate"), "out of combat")
	for _, pair in ipairs({ { "reduceMotion", true }, { "fx", "off" }, { "particleIntensity", "off" } }) do
		local key, value = pair[1], pair[2]
		local old = W.db[key]
		W.db[key] = value
		W.Fire("SETTINGS", key)
		T.eq(a.clock:GetScript("OnUpdate"), nil, key)
		W.db[key] = old
		W.Fire("SETTINGS", key)
	end
	for _, mode in ipairs({ "off", "low" }) do
		d.motion = mode
		T.ok(W.Theme.Studio.Preview(d), "preview accepted")
		T.eq(a.clock:GetScript("OnUpdate"), nil, mode)
	end
	d.motion = "normal"
	T.ok(W.Theme.Studio.Preview(d), "preview accepted")
	T.ok(a.clock:GetScript("OnUpdate"), "normal")
	W.UI.state.win:Hide()
	T.eq(a.clock:GetScript("OnUpdate"), nil, "hidden")
	W.UI.state.win:Show()
	w:advance(0.5)
	T.ok(a.clock:GetScript("OnUpdate"), "visible again")
	T.clean(w)
end)

T.test("RX3 local wallpaper is opt-in, cropped to fill and hidden during streaming", function()
	local w, r, W, g, d = phone()
	d.art, d.path = "local", "Interface\\Other.tga"
	T.ok(not W.Theme.Studio.Preview(d), "custom path refused")
	d.path = nil
	W.db.streamHide = true
	T.ok(W.Theme.Studio.Preview(d), "preview accepted")
	T.eq(r.texturePaths[wallpaper], nil, "no local file lookup during stream")
	T.eq(W.UI.StudioArt.LocalStatus(), "hidden")
	W.db.streamHide = false
	W.Fire("SETTINGS", "streamHide")
	local a = g.studioArt
	T.eq(W.UI.StudioArt.LocalStatus(), "ready")
	T.eq(a.picture[6]:GetTextureFilePath(), wallpaper)
	T.eq(r.texturePaths["Interface\\Other.tga"], nil, "only the documented path")
	T.ok(a.picture[6]:IsVisible() and alpha(a.picture) <= 0.32, "subdued image")
	T.ok(math.abs((a.picture.x1 - a.picture.x0) * 2 - (a.picture.y1 - a.picture.y0)) < 0.001, "512 by 1024, no stretch")
	T.eq(a.clock:GetScript("OnUpdate"), nil, "local pictures never animate")
	W.db.streamHide = true
	W.Fire("SETTINGS", "streamHide")
	T.ok(not a.picture[6]:IsVisible() and not a.wash[6]:IsVisible(), "plain fallback immediately")
	T.clean(w)
end)

T.test("RX3 a missing wallpaper is a plain fallback even if SetTexture returned true", function()
	local w, r, W, g, d = phone()
	d.art = "local"
	local old = T.H.fileIdFn
	T.H.fileIdFn = function(path)
		if path == wallpaper:lower() then return 0 end
	end
	T.ok(W.Theme.Studio.Preview(d), "preview accepted")
	T.H.fileIdFn = old
	T.eq(W.UI.StudioArt.LocalStatus(), "missing")
	T.ok(not g.studioArt or not g.studioArt.picture[6]:IsShown(), "never a placeholder")
	d.art = "stars"
	T.ok(W.Theme.Studio.Preview(d), "preview accepted")
	T.ok(g.studioArt.picture[6]:IsVisible(), "bundled artwork still works")
	T.clean(w)
end)

local function pendingImage(r, state)
	local parent = r.env.UIParent
	local create = parent.CreateTexture
	parent.CreateTexture = function(self, ...)
		local t = create(self, ...)
		t.IsObjectLoaded = function()
			state.checks = state.checks + 1
			return state.ready
		end
		return t
	end
end

T.test("RX3 local wallpaper remains plain until the client finishes loading it", function()
	local w, r, W, g, d = phone()
	local state = { checks = 0, ready = false }
	pendingImage(r, state)
	d.art = "local"
	T.ok(W.Theme.Studio.Preview(d))
	T.eq(W.UI.StudioArt.LocalStatus(), "loading")
	T.ok(not g.studioArt or not g.studioArt.visible, "no incomplete texture")
	state.ready = true
	w:advance(0.5)
	T.eq(W.UI.StudioArt.LocalStatus(), "ready")
	T.ok(g.studioArt.picture[6]:IsVisible(), "ready without another click")
	T.ok(W.Theme.Studio.Cancel())
	T.ok(not g.studioArt.picture[6]:IsVisible(), "cancel restores original")
	T.clean(w)
end)

T.test("RX3 a texture that never finishes loading falls back with bounded work", function()
	local w, r, W, g, d = phone()
	local state = { checks = 0, ready = false }
	pendingImage(r, state)
	d.art = "local"
	T.ok(W.Theme.Studio.Preview(d))
	w:advance(3)
	T.eq(W.UI.StudioArt.LocalStatus(), "missing")
	T.ok(not g.studioArt or not g.studioArt.visible, "fallback")
	local checked = state.checks
	T.ok(checked <= 9 and checked >= 2, "bounded retry")
	w:advance(5)
	T.eq(state.checks, checked, "stopped probing")
	T.clean(w)
end)

T.test("RX3 a 4.2.6 client file list can still open its old phone until restart", function()
	local w = T.newWorld()
	local gone = { ["UI/StudioArt.lua"] = true, ["UI/ThemeStudio.lua"] = true, ["Theme/Studio.lua"] = true }
	local r = T.rider(w, T.TESTCHAR, { simple = true, noPopups = true, prepare = function(_, c)
		c.rewrite = function(addon, file, text)
			if addon == "Wuber" and gone[file:gsub("\\", "/")] then return "" end
			return text
		end
	end })
	T.settle(w)
	T.eq(r.W.UI.StudioArt, nil, "old file list")
	T.eq(table.concat(r.W.CheckModules(), ", "), "", "restart hint without registry errors")
	r.W.UI.Show("home")
	w:advance(1)
	T.ok(r.W.UI.IsShown(), "regular phone still opens")
	T.clean(w)
end)

T.test("RX3 switching back after a local file error never leaves partial photo tiles", function()
	local w, r, W, g, d = phone()
	local S = W.Theme.Studio
	T.ok(S.Preview(d))
	local tiles = g.studioArt.picture
	local path, original = tiles[1]:GetTextureFilePath(), tiles[4].SetTexture
	tiles[4].SetTexture = function(self, file, ...)
		if file == wallpaper then error("failed texture load") end
		return original(self, file, ...)
	end
	d.art = "local"
	T.ok(S.Preview(d))
	T.eq(W.UI.StudioArt.LocalStatus(), "missing")
	T.ok(not tiles[1]:IsShown(), "photo hidden")
	W.db.streamMark = true
	d.art = "aurora"
	T.ok(S.Preview(d))
	for i = 1, 7 do T.eq(tiles[i]:GetTextureFilePath(), path, "each tile uses the bundled source") end
	T.clean(w)
end)
