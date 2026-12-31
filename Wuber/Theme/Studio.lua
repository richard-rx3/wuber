-- SPDX-License-Identifier: GPL-3.0-only
-- Module: Theme.Studio
-- Purpose: Player colours on the actual phone, saved separately from built-in themes and looks.
-- API: T.Studio.Default, Normalize, Encode, Decode, List, Get, Current, Effective, ActiveName, Save, Activate,
--   Delete, Preview, Cancel, Reset, Motion. Style, Recolour and Native are for the theme renderer.
-- Internals: store, character, show, derive, readable
-- Uses: Theme.Tokens
-- Later: UI.StudioArt (optional wallpaper colour bounds)
-- Hooks: UI.StudioArt sets T.Studio.ArtLayers
-- Events: OnLogin, On PLAYER_ENTERING_WORLD; fires THEME, SETTINGS
-- Saved: W.db.rx3Studio (profiles shared across an account, selected by character)
-- Standalone: no
-- Test: tests/rx3/studio_model_test.lua
-- From: RX3 4.3.0
local _, W = ...
local S = W.Module("Theme.Studio", { "Theme.Tokens" })
local T = W.Theme
T.Studio = S

function S.Default()
	return { accent = "A6FF00", base = "080C0B", variant = "full", art = "none", dim = 65,
		motion = "low", corner = 14, glass = 15, glow = 55 }
end

local choices = {
	variant = { colour = true, full = true, quiet = true },
	art = { none = true, aurora = true, sunset = true, stars = true, ["local"] = true },
	motion = { off = true, low = true, normal = true },
}
local limits = { corner = 20, glass = 40, glow = 100, dim = 100 }
local function hex(s)
	s = W.Str(s)
	if s and #s <= 7 then
		local h = s:match("^#?(%x%x%x%x%x%x)$")
		if h then return h:upper() end
	end
end

-- Also used at the SavedVariables boundary. Only known, scalar fields can pass.
function S.Normalize(d)
	if type(d) ~= "table" then return nil, "Invalid theme." end
	local out = { accent = hex(rawget(d, "accent")), base = hex(rawget(d, "base")) }
	if not out.accent or not out.base then return nil, "Enter six hex digits for each colour." end
	for k, options in pairs(choices) do
		local value = W.Str(rawget(d, k))
		if not options[value] then return nil, "Invalid " .. k .. " choice." end
		out[k] = value
	end
	for k, limit in pairs(limits) do
		local v = W.Plain(rawget(d, k))
		if type(v) ~= "number" or v ~= v or v < 0 or v > limit or math.floor(v) ~= v then
			return nil, "Use a whole number from 0 to " .. limit .. " for " .. k .. "."
		end
		out[k] = v == 0 and 0 or v
	end
	for k in pairs(d) do
		if out[k] == nil then return nil, "Unknown theme setting." end
	end
	return out
end

-- Codes never include a name, file, path, personal wallpaper selection or executable payload.
function S.Encode(draft)
	local d, err = S.Normalize(draft)
	if not d then return nil, err end
	return table.concat({ "RX3", "1", d.accent, d.base, d.variant, d.art == "local" and "none" or d.art,
		d.dim, d.motion, d.corner, d.glass, d.glow }, ":")
end

function S.Decode(code)
	local invalid = "Paste a complete RX3 version 1 theme code."
	if not W.Str(code) or #code > 80 then return nil, invalid end
	local accent, base, variant, art, dim, motion, corner, glass, glow = code:match(
		"^RX3:1:(%x%x%x%x%x%x):(%x%x%x%x%x%x):(%l+):(%l+):(%d%d?%d?):(%l+):(%d%d?):(%d%d?):(%d%d?%d?)$")
	if not accent or art == "local" then return nil, invalid end
	return S.Normalize({ accent = accent, base = base, variant = variant, art = art, dim = tonumber(dim),
		motion = motion, corner = tonumber(corner), glass = tonumber(glass), glow = tonumber(glow) })
end

local function store(write)
	local db = W.db
	if type(db) ~= "table" then return end
	local s = db.rx3Studio
	if type(s) ~= "table" then
		if not write then return end
		s = {}
		db.rx3Studio = s
	end
	if type(s.profiles) ~= "table" then s.profiles = {} end
	if type(s.pick) ~= "table" then s.pick = {} end
	return s
end

local function character()
	local key = W.myKey
	if not key or key == "?" then return end
	local realm = type(GetNormalizedRealmName) == "function" and W.Str(GetNormalizedRealmName())
		or type(GetRealmName) == "function" and W.Str(GetRealmName())
	return realm and key .. "@" .. realm or key
end

local function title(name)
	if not W.Str(name) or #name > 80 or name:find("[%c|]") then return end
	name = name:gsub("^%s+", ""):gsub("%s+$", "")
	if #name > 0 and #name <= 24 then return name end
end

function S.Get(name)
	local s = store()
	name = title(name)
	if s and name then
		local d = S.Normalize(s.profiles[name])
		return d
	end
	return nil
end

function S.List()
	local list, s = {}, store()
	if s then
		for name in pairs(s.profiles) do
			if title(name) == name and S.Get(name) then list[#list + 1] = name end
		end
	end
	table.sort(list, function(a, b) return a:lower() < b:lower() end)
	return list
end

function S.ActiveName()
	local s, key = store(), character()
	local name = s and key and title(s.pick[key])
	if name and S.Get(name) then return name end
	return nil
end

function S.Current() return S.Get(S.ActiveName()) end

-- Nothing in the renderer points into a saved profile or an editor draft.
local current, preview
function S.Effective()
	if current then return S.Normalize(current) end
	return nil
end

local BLACK, WHITE = { 0, 0, 0 }, { 1, 1, 1 }
local function rgb(h)
	return { tonumber(h:sub(1, 2), 16)/255, tonumber(h:sub(3, 4), 16)/255, tonumber(h:sub(5, 6), 16)/255 }
end
local function mix(a, b, k)
	return { a[1] + (b[1] - a[1])*k, a[2] + (b[2] - a[2])*k, a[3] + (b[3] - a[3])*k }
end
-- Keep the chosen hue. Move only as far toward the readable endpoint as needed.
local function readable(c, back, endpoint, need)
	if T.Contrast(c, back) >= need then return c end
	local lo, hi = 0, 1
	for _ = 1, 10 do
		local mid = (lo + hi) / 2
		if T.Contrast(mix(c, endpoint, mid), back) >= need then hi = mid else lo = mid end
	end
	return mix(c, endpoint, hi)
end

-- Upper bounds for the existing glass contrast calculation. Wallpaper layers
-- are drawn below the text shade. A local image could be pure white or black.
local function wallpaper(d, ink)
	local art = S.ArtLayers and S.ArtLayers[d.art]
	if not art or d.dim == 100 then return end
	local layers, alpha = {}, 1 - d.dim / 100
	if art.top and art.low then
		local worst = ink == WHITE and math.max or math.min
		local a, b = art.top, art.low
		layers[1] = { { worst(a[1], b[1]), worst(a[2], b[2]), worst(a[3], b[3]) }, math.max(a[4], b[4]) * alpha }
	end
	if art.tint then layers[#layers + 1] = { art.tint, art.tint[4] * alpha } end
	layers[#layers + 1] = { d.art == "local" and ink or art.light, art.light[4] * alpha }
	return layers
end

local function derive(d)
	if not d then return nil end
	local base = rgb(d.base)
	local light = T.Contrast(base, BLACK) >= T.Contrast(base, WHITE)
	local ink, paper = light and BLACK or WHITE, light and WHITE or BLACK
	local quiet = d.variant == "quiet"
	local style = {
		seed = light and "daylight" or "night", ink = ink, paper = paper,
		base = readable(base, ink, paper, quiet and 15 or 10), accent = rgb(d.accent),
		need = quiet and 7.1 or 4.7,
	}
	if d.variant == "full" then
		style.corner, style.glass, style.portal, style.motion = d.corner, d.glass, d.glow, d.motion
		style.layers = wallpaper(d, ink)
	elseif quiet then
		style.glass, style.portal, style.motion = 0, 0, "off"
	end
	return style
end

-- Called by takeColours after the base palette (including colourblind choices)
-- and before derived aliases, text roles, the glass contrast pass and widgets.
local function set(name, c)
	local t = T.C[name]
	t[1], t[2], t[3] = c[1], c[2], c[3]
end
function S.Recolour()
	local s = S.Style
	local ink, paper, base = s.ink, s.paper, s.base
	local hover = mix(base, ink, 0.105)
	local accent = readable(s.accent, hover, ink, s.need)
	set("black", base)
	set("nightTop", mix(base, ink, 0.035))
	set("panel", mix(base, ink, 0.045))
	set("card", mix(base, ink, 0.068))
	set("hover", hover)
	set("raised", hover)
	set("well", mix(base, paper, 0.18))
	set("line", mix(base, ink, 0.26))
	set("white", mix(ink, base, 0.025))
	set("ink", paper)
	set("accent", accent)
	set("glow", accent)
	set("magenta", accent)
	local muted = readable(mix(ink, base, 0.30), hover, ink, s.need)
	set("muted", muted)
	set("off", muted)
	set("offText", muted)
	for _, key in ipairs({ "red", "amber", "teal", "gold", "goldLight", "goldPress", "goldDeep" }) do
		set(key, readable(T.C[key], hover, ink, s.need))
	end
end

function S.Motion()
	local mode = S.Style and S.Style.motion
	if mode == "off" then return mode end
	if W.db and W.db.reduceMotion == true then return "low" end
	return mode or "normal"
end

local function show(d, trying)
	local old, glass = S.Motion(), T.glassK
	current, preview = d, trying
	S.Style = derive(d)
	T.ApplyTheme(T.ThemeId(), true)
	W.Fire("THEME", T.activeTheme)
	W.Fire("SETTINGS", "look")
	if glass ~= T.glassK then W.Fire("SETTINGS", "glass") end
	if S.Motion() ~= old then W.Fire("SETTINGS", "reduceMotion") end
	return true
end

function S.Preview(draft)
	local d, err = S.Normalize(draft)
	if not d then return nil, err end
	return show(d, true)
end

function S.Cancel()
	if not preview then return true end
	return show(S.Current(), false)
end

local unavailable = "Wait for your character to finish loading."
function S.Activate(name)
	local d, key = S.Get(name), character()
	if not d then return nil, "Choose a saved theme." end
	if not key then return nil, unavailable end
	store().pick[key] = title(name)
	return show(d, false)
end

function S.Save(name, draft)
	local d, err = S.Normalize(draft)
	if not d then return nil, err end
	name = title(name)
	if not name then return nil, "Use a short name without chat formatting (24 bytes max)." end
	if not character() or not W.db then return nil, unavailable end
	local names = S.List()
	for _, other in ipairs(names) do
		if other:lower() == name:lower() then return nil, "That theme already exists. Choose a new name." end
	end
	if #names >= 12 then return nil, "Delete a saved theme to free a slot." end
	store(true).profiles[name] = d
	return S.Activate(name)
end

function S.Delete(name)
	name = title(name)
	if not S.Get(name) then return nil, "Choose a saved theme." end
	local s, selected = store(), S.ActiveName() == name
	s.profiles[name] = nil
	for who, pick in pairs(s.pick) do
		if pick == name then s.pick[who] = nil end
	end
	if selected then return show(nil, false) end
	return true
end

local function unpick()
	local s, key = store(), character()
	if s and key then s.pick[key] = nil end
end
function S.Reset()
	unpick()
	return show(nil, false)
end

-- T.SetTheme is an explicit stock selection. It performs the repaint itself.
function S.Native()
	local old = S.Motion()
	unpick()
	current, preview, S.Style = nil, false, nil
	if S.Motion() ~= old then W.Fire("SETTINGS", "reduceMotion") end
end

local function restore()
	if current then return end
	local d = S.Current()
	if d then show(d, false) end
end
W.OnLogin(restore)
W.On("PLAYER_ENTERING_WORLD", restore)
