-- SPDX-License-Identifier: GPL-3.0-only
-- RX3 4.5.0. Reuse the bounded colour profiles and import format from Theme/Studio.lua.
-- Save appearance only. No dynamic assets, profile owner names or scripted imports.
local _, W = ...
local S = W.Module("RX3.Studio", {})
W.Studio = S
local function cleanString(v) if type(v) == "string" then return v end end
local function linear(c)
    if c <= 0.04045 then return c / 12.92 end
    return ((c + 0.055) / 1.055)^2.4
end
local function brightness(c)
    return 0.2126 * linear(c[1]) + 0.7152 * linear(c[2]) + 0.0722 * linear(c[3])
end
local function contrast(a,b)
    local x,y = brightness(a),brightness(b)
    return (math.max(x,y)+0.05)/(math.min(x,y)+0.05)
end
function S.Default()
	return { accent = "A974F5", base = "0B0B16", variant = "full", art = "none", dim = 65,
		motion = "low", corner = 14, glass = 15, glow = 55 }
end

local choices = {
	variant = { colour = true, full = true, quiet = true },
	art = { none = true, aurora = true, sunset = true, stars = true, ["local"] = true },
	motion = { off = true, low = true, normal = true },
}
local limits = { corner = 20, glass = 40, glow = 100, dim = 100 }
local function hex(s)
	s = cleanString(s)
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
		local value = cleanString(rawget(d, k))
		if not options[value] then return nil, "Invalid " .. k .. " choice." end
		out[k] = value
	end
	for k, limit in pairs(limits) do
		local v = rawget(d, k)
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
	if not cleanString(code) or #code > 80 then return nil, invalid end
	local accent, base, variant, art, dim, motion, corner, glass, glow = code:match(
		"^RX3:1:(%x%x%x%x%x%x):(%x%x%x%x%x%x):(%l+):(%l+):(%d%d?%d?):(%l+):(%d%d?):(%d%d?):(%d%d?%d?)$")
	if not accent or art == "local" then return nil, invalid end
	return S.Normalize({ accent = accent, base = base, variant = variant, art = art, dim = tonumber(dim),
		motion = motion, corner = tonumber(corner), glass = tonumber(glass), glow = tonumber(glow) })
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
	if contrast(c, back) >= need then return c end
	local lo, hi = 0, 1
	for _ = 1, 10 do
		local mid = (lo + hi) / 2
		if contrast(mix(c, endpoint, mid), back) >= need then hi = mid else lo = mid end
	end
	return mix(c, endpoint, hi)
end

-- The same skin palette seeds and header textures as the original built-ins.
S.presets = {
    {"Classic", "A974F5", "0B0B16", "arcane_plasma"},
    {"RX3", "A6FF00", "080C0B", "fel_fire"},
    {"Frost", "66D1FF", "071019", "frost"},
    {"Arcane Plasma", "AC79F5", "0B0B16", "arcane_plasma"},
    {"Fel Fire", "3CE08E", "08110D", "fel_fire"},
    {"Liquid Gold", "F9C53E", "0F0C07", "liquid_gold"},
    {"Molten", "FF7A3D", "120A07", "molten"},
    {"Shadow", "C066FF", "0A0710", "shadow"},
    {"Midnight Neon", "2CE6FF", "060812", "midnight_neon"},
    {"Daylight Deluxe", "6D3FD6", "EEF0F6", "daylight_deluxe"},
    {"Colourblind-Safe", "56B4E9", "080D14", "colorblind_safe"},
}
function S.Preset(index)
    local t = S.presets[index] or S.presets[1]
    local d = S.Default()
    d.accent, d.base, d.dim = t[2], t[3], 48
    return d
end
function S.Identify(d)
    for i, t in ipairs(S.presets) do
        if d.accent == t[2] and d.base == t[3] then return i end
    end
end
local function palette(d)
    local base = rgb(d.base)
    local light = contrast(base, BLACK) > contrast(base, WHITE)
    local ink, paper = light and BLACK or WHITE, light and WHITE or BLACK
    local quiet = d.variant == "quiet"
    base = readable(base, ink, paper, quiet and 17 or 12)
    local card, hover = mix(base, ink, .07), mix(base, ink, .125)
    local accent = readable(rgb(d.accent), hover, ink, quiet and 7.1 or 4.7)
    local label = contrast(accent, BLACK) > contrast(accent, WHITE) and BLACK or WHITE
    -- 4.2.6 Theme/Tokens.lua, Classic. Gold is for the primary action.
    if d.base=="0B0B16" and d.accent=="A974F5" and not quiet then
        return {bg=base, line=rgb("333154"), card=rgb("211E3B"), hover=rgb("2A2748"),
            text=rgb("F2EEFF"), muted=rgb("ABA5C9"), accent=rgb("A974F5"), label=rgb("1D1B31"),
            panel=rgb("181630"), gold=rgb("F9C53E"), ink=rgb("1D1B31"), pick=rgb("38295B"),
            skin="arcane_plasma", glow=d.glow/100,alpha=0,name="Classic"}
    end
    local skin = S.presets[S.Identify(d) or 1]
    local arts = {aurora="fel_fire", sunset="molten", stars="midnight_neon"}
    return {
        gold=accent, ink=label, panel=mix(base,ink,.04), pick=mix(base,accent,.22),
        bg=base, line=mix(base,ink,.21), card=card, hover=hover, text=ink, label=label,
        muted=readable(mix(base,ink,.7),hover,ink,4.7), accent=accent,
        skin=arts[d.art] or skin[4], glow=quiet and 0 or d.glow/100,
        alpha=quiet and 0 or (1-d.dim/100)*.78, name=S.Identify(d) and skin[1] or "Custom",
    }
end
-- Three more tones for the wait clock, the queue line and the contrast note:
-- you (the gold block that means the player), warn (running out) and worst.
function S.Palette(d)
    local p = palette(d)
    local light = brightness(p.bg) > .18
    p.light = light
    p.you = rgb(light and "C2821A" or "F9C53E")
    p.warn = readable(rgb("F9C53E"), p.card, light and BLACK or WHITE, 4.7)
    p.worst = math.min(contrast(p.text,p.card), contrast(p.muted,p.card), contrast(p.accent,p.card), contrast(p.ink,p.gold))
    return p
end
function W.Colors()
    local c = W.palette and W.palette.accent or {.65,1,.05}
    -- The lesson has its own dark background even with a light Studio preset.
    return unpack(readable(c, {.10,.14,.14}, WHITE, 4.7))
end
function W.ReduceMotion()
    local d = W.db and W.db.theme
    return not d or d.motion == "off" or d.variant == "quiet" or W.db.quiet == true
end
function W.Scale() return W.db and W.db.scale or 1 end
