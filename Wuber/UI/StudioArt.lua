-- SPDX-License-Identifier: GPL-3.0-only
-- Module: UI.StudioArt
-- Purpose: Optional, rounded wallpapers on the phone glass below all controls and text shading.
-- API: UI.StudioArt.Build, Layout, LocalStatus
-- Internals: layers, load, pulse, motion, refresh
-- Uses: UI.Kit, UI.Pickup, Theme.Studio (sets T.Studio.ArtLayers)
-- Later: UI.Phone (provides the pane)
-- Events: On PLAYER_REGEN_DISABLED, PLAYER_REGEN_ENABLED; listens THEME, SETTINGS; fires SETTINGS
-- Saved: none
-- Standalone: no
-- Test: tests/rx3/studio_art_test.lua
-- From: RX3 4.3.0
local _, W = ...
local Mod = W.Module("UI.StudioArt", { "UI.Kit", "UI.Pickup", "Theme.Studio" })
local Kit, UI, T = W.Mod("UI.Kit"), W.UI, W.Theme
UI.StudioArt = Mod

local LOCAL = "Interface\\AddOns\\WuberMedia\\Wallpaper.tga"
local V3 = T.MEDIA .. "v3\\"
local glass, status

-- A cool or warm sky, a silhouette, and a single breathing highlight. Only bundled
-- assets are selected by the style key. The last stage of the phone's legibility
-- treatment (its halo and shade) still sits above all three layers.
local art = {
	aurora = {
		top = { 0.12, 0.14, 0.54, 0.29 }, low = { 0.02, 0.36, 0.42, 0.22 },
		back = "layer_arcane_plasma_2", tint = { 0.51, 0.35, 1, 0.34 },
		front = "layer_fel_fire_3", light = { 0.25, 1, 0.80, 0.43 },
	},
	sunset = {
		top = { 0.38, 0.09, 0.46, 0.34 }, low = { 0.90, 0.21, 0.10, 0.20 },
		back = "layer_molten_1", tint = { 1, 0.29, 0.17, 0.41 },
		front = "fall", light = { 1, 0.69, 0.26, 0.28 },
	},
	stars = {
		top = { 0.11, 0.14, 0.56, 0.28 }, low = { 0.07, 0.12, 0.30, 0.21 },
		back = "layer_shadow_2", tint = { 0.56, 0.42, 1, 0.29 },
		front = "dust", light = { 0.79, 0.90, 1, 0.52 },
	},
	["local"] = { light = { 1, 1, 1, 0.29 } },
}

-- The theme's contrast pass uses these same layer colours and peak alpha.
if T.Studio then T.Studio.ArtLayers = art end

-- SetTexture alone returns true for missing files on Classic. The client indexes
-- files at startup. Probe on explicit selection and only once, using a hidden region.
local function probe(t)
	if W.Plain(t:SetTexture(LOCAL)) == false then return false end
	local id = W.Num(t:GetTextureFileID())
	return id ~= nil and id ~= 0
end

local function check(t, left)
	local ok, ready = true, true
	if type(t.IsObjectLoaded) == "function" then ok, ready = pcall(t.IsObjectLoaded, t) end
	if ok and W.Plain(ready) == false and left > 0 then
		status = "loading"
		W.After(0.25, function() check(t, left - 1) end)
		return
	end
	local waiting = status == "loading"
	status = ok and W.Plain(ready) == true and "ready" or "missing"
	t:SetTexture(nil)
	if waiting then W.Fire("SETTINGS", "studioWallpaper") end
end

function Mod.LocalStatus()
	if W.StreamOn() or (W.db and W.db.streamMark) then return "hidden" end
	if not status then
		local t = UIParent:CreateTexture()
		t:Hide()
		local ok, found = pcall(probe, t)
		if ok and found then
			check(t, 8)
		else
			status = "missing"
			t:SetTexture(nil)
		end
	end
	return status
end

-- Reuse the phone's own corner masks. A stock theme never creates these 21 regions.
local function layers(g)
	local pane = g.pane
	local a = {
		wash = pane:Picture("BORDER", 4),
		back = pane:Picture("BORDER", 5, "fall"),
		picture = pane:Picture("BORDER", 6, "fall"),
		clock = CreateFrame("Frame", nil, pane.on),
		phase = 0, elapsed = 0, visible = true,
	}
	a.clock:EnableMouse(false)
	pane:Shape(pane.x, pane.y, pane.w, pane.h, pane.R)
	g.studioArt = a
	return a
end

local function load(sheet, file)
	if sheet.source == file then return true end
	-- One failed tile must invalidate the whole source before a previous look can return.
	sheet.source, sheet.x0 = nil, nil
	for i = 1, 7 do
		if W.Plain(sheet[i]:SetTexture(file, "CLAMP", "CLAMP")) == false then return false end
	end
	sheet.source = file
	return true
end

local function stop(a)
	if a.running then
		a.clock:SetScript("OnUpdate", nil)
		a.running = nil
	end
end

local function clear(a)
	if not a or not a.visible then return end
	stop(a)
	a.wash:SetShown(false)
	a.back:SetShown(false)
	a.picture:SetShown(false)
	a.visible = nil
	if a.key == "local" then
		a.picture.source = nil
		for i = 1, 7 do a.picture[i]:SetTexture(nil) end
	end
end

-- Pickup creates its frame lazily. As soon as the first review appears,
-- listen to the frame itself so no polling is needed while the player decides.
local motion
local function pauseReview(a)
	local f = rawget(_G, "WuberRX3Pickup")
	if not f then return end
	if not a.reviewHook then
		f:HookScript("OnShow", function() stop(a) end)
		f:HookScript("OnHide", function() W.Safe("studio motion", motion) end)
		a.reviewHook = true
	end
	stop(a)
end

-- Change alpha at most 10 times per second. No layout, file lookups or table
-- allocations while the phone is moving. A review freezes it on the current frame.
local function pulse(_, elapsed)
	local a = glass.studioArt
	a.elapsed = a.elapsed + elapsed
	if a.elapsed < 0.1 then return end
	local dt = a.elapsed
	a.elapsed = 0
	if not a.reviewHook and UI.Pickup.IsShown() then return pauseReview(a) end
	a.phase = (a.phase + math.min(0.2, dt) * 0.60) % (math.pi * 2)
	a.picture:Paint(a.light, a.alpha * (0.88 + 0.12 * math.cos(a.phase)))
end

motion = function()
	local a = glass and glass.studioArt
	if not a then return end
	if a.visible and a.animate and T.MayMove(a.clock) == "full" and not (W.db and W.db.particleIntensity == "off") then
		if UI.Pickup.IsShown() then return pauseReview(a) end
		if not a.running then
			a.running = true
			Kit.safeScript(a.clock, "OnUpdate", pulse)
		end
	else
		stop(a)
	end
end

local function dim(c, k) return { c[1], c[2], c[3], c[4] * k } end

function Mod.Layout(g)
	local p = g and g.pane
	if not p or not p.w then return end
	local draft = T.Studio and T.Studio.Effective and T.Studio.Effective()
	local key = draft and draft.variant == "full" and draft.art
	local style = art[key]
	local k = style and 1 - math.max(0, math.min(100, W.Num(draft.dim) or 0)) / 100 or 0
	if k <= 0 or (key == "local" and Mod.LocalStatus() ~= "ready") then return clear(g.studioArt) end
	local a = g.studioArt or layers(g)
	-- A preview repaints the glass and fires several notifications. Reuse that
	-- paint until the selection changes or Pane:Shape invalidates its coordinates.
	if a.visible and a.picture.x0 and key == a.key and a.k == k and draft.motion == a.mode then
		return motion()
	end
	a.key, a.k, a.mode = key, k, draft.motion
	local x, y, w, h = p.x, p.y, p.w, p.h
	local cx, cy = x + w / 2, y + h / 2
	if key == "local" then
		-- Centre-crop a portrait 512 x 1024 original on every phone height.
		local ok, loaded = pcall(load, a.picture, LOCAL)
		if not ok or not loaded then
			status = "missing"
			return clear(a)
		end
		a.wash:SetShown(false)
		a.back:SetShown(false)
		local width = math.max(w, h / 2)
		a.picture:Lay(cx - width / 2, cy - width, cx + width / 2, cy + width)
	else
		if not load(a.back, V3 .. style.back) or not load(a.picture, V3 .. style.front) then return clear(a) end
		a.wash:Fade(dim(style.top, k), dim(style.low, k))
		a.wash:SetShown(true)
		a.back:Lay(x, y, x + w, y + h)
		a.back:Paint(style.tint, style.tint[4] * k)
		a.back:SetShown(true)
		if key == "sunset" then
			local radius, sunX, sunY = w * 0.55, x + w * 0.69, y + h * 0.53
			a.picture:Lay(sunX - radius, sunY - radius, sunX + radius, sunY + radius)
		elseif key == "stars" then
			local edge = math.max(w, h) / 2
			a.picture:Lay(cx - edge, cy - edge, cx + edge, cy + edge)
		else
			a.picture:Lay(x, y, x + w, y + h)
		end
	end
	a.light, a.alpha = style.light, style.light[4] * k
	a.picture:Paint(a.light, a.alpha)
	a.picture:SetShown(true)
	a.visible, a.animate = true, key ~= "local" and draft.motion == "normal"
	motion()
end

local function refresh() W.Safe("studio art", Mod.Layout, glass) end

function Mod.Build(win, g)
	glass = g
	win:HookScript("OnShow", refresh)
	win:HookScript("OnHide", function() if g.studioArt then stop(g.studioArt) end end)
end

W.Listen("THEME", refresh)
W.Listen("SETTINGS", refresh)
W.On("PLAYER_REGEN_DISABLED", function()
	if glass and glass.studioArt then stop(glass.studioArt) end
end)
W.On("PLAYER_REGEN_ENABLED", function() W.After(0, motion) end)
