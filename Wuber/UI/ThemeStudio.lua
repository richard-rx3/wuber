-- SPDX-License-Identifier: GPL-3.0-only
-- Module: UI.ThemeStudio
-- Purpose: Try colours on the real phone and keep named looks without touching ride controls.
-- API: UI.ThemeStudio.Open, Close, IsShown
-- Internals: make, reference, draw, change, place
-- Uses: Theme.Studio, Theme.Forms, UI.Kit, UI.Secure, UI.Window, UI.Welcome, UI.StudioArt, UI.Settings.Panel
-- Later: none
-- Events: On PLAYER_REGEN_DISABLED, CONFIRM_SUMMON, PLAYER_LEAVING_WORLD, DISPLAY_SIZE_CHANGED, UI_SCALE_CHANGED
--   listens RIDE, PAGE, MAYOPEN_CLOSED, SETTINGS
-- Saved: none (Theme.Studio manages profiles)
-- Standalone: no
-- Test: tests/rx3/studio_test.lua, tests/rx3/studio_layout_test.lua
-- From: RX3 4.3.0
local _, W = ...
local Mod = W.Module("UI.ThemeStudio", { "Theme.Studio", "Theme.Forms", "UI.Kit", "UI.Secure", "UI.Window",
	"UI.Welcome", "UI.StudioArt", "UI.Settings.Panel" })
local KitMod, StudioMod = W.Mod("UI.Kit"), W.Mod("Theme.Studio")
local UI, ui, T = W.UI, KitMod.ui, W.Theme
UI.ThemeStudio = Mod

local WIDTH, HEIGHT = 404, 520
local f, draft, history, origin, comparing, selected, deleting
local arts = { "none", "aurora", "sunset", "stars" }
local backgrounds = { none = "Plain", aurora = "Aurora", sunset = "Sunset", stars = "Stars", ["local"] = "My picture" }
local palette = {
	{ "rose", "FF7295" }, { "peach", "FFA47B" }, { "gold", "FFD55D" }, { "lime", "A6FF00" },
	{ "mint", "59E4AE" }, { "ice", "7DEBFF" }, { "blue", "71A6FF" }, { "violet", "AE8CFF" },
	{ "pink", "F298E2" }, { "copper", "A25427" },
}
local variants, motions = { "colour", "full", "quiet" }, { "off", "low", "normal" }

function Mod.IsShown() return f ~= nil and f:IsShown() end

local function place()
	if not Mod.IsShown() then return end
	local w, h = UIParent:GetWidth(), UIParent:GetHeight()
	local p = KitMod.rectOf(ui.win)
	local s = math.min(1, (w - 16) / WIDTH, (h - 16) / HEIGHT)
	if s <= 0 then return end
	local x, y = w / 2, h / 2
	if p then
		s = math.min(s, math.max(0.78, (math.max(w - p.r, p.l) - 24) / WIDTH))
		local gap = WIDTH * s / 2 + 14
		-- Keep the top-right minimap clear on the standard centred layout.
		local right = p.l < WIDTH*s+22 and w-p.r > p.l
		x = right and p.r + gap or p.l - gap
		y = (p.b + p.t) / 2
		local map = KitMod.rectOf(Minimap)
		if map and x + gap > map.l and x - gap < map.r and map.b >= HEIGHT*s+16 then
			y = math.min(y, map.b - HEIGHT*s/2 - 8)
		end
	end
	local function fit(v, span, size)
		local margin = size * s / 2 + 8
		return math.max(margin, math.min(v, span - margin)) / s
	end
	f:SetScale(s)
	f:ClearAllPoints()
	f:SetPoint("CENTER", UIParent, "BOTTOMLEFT", fit(x, w, WIDTH), fit(y, h, HEIGHT))
end

local function index(list, value)
	for i, item in ipairs(list) do if item == value then return i end end
end
local function tint(t, hex)
	t:SetVertexColor(tonumber(hex:sub(1,2),16)/255, tonumber(hex:sub(3,4),16)/255, tonumber(hex:sub(5,6),16)/255)
end
local function token(name)
	local r, g, b = T.RGB(name)
	local function channel(v) return math.floor(v * 255 + 0.5) end
	return string.format("%02X%02X%02X", channel(r), channel(g), channel(b))
end
local function note(msg) f.note:SetText(msg or "") end
local function mark(b, on) b:SetStyle(on and "primary" or "dark") end
local function blur()
	for _, box in ipairs(f.fields) do if box.focused then box.edit:ClearFocus() end end
end
local function draw(msg)
	if not Mod.IsShown() then return end
	f.compare:SetLabel(comparing and "See draft" or "Compare")
	for i, page in ipairs(f.pages) do
		page:SetShown(i == f.page)
		if i <= 4 then mark(f["tab" .. i], i == f.page or (i == 1 and f.page == 5)) end
	end
	f.accent:SetText(draft.accent)
	f.base:SetText(draft.base)
	tint(f.accentDot, draft.accent)
	tint(f.baseDot, draft.base)
	for _, k in ipairs(variants) do mark(f[k], draft.variant == k) end
	for _, k in ipairs(motions) do mark(f[k], draft.motion == k) end
	for k, s in pairs(f.sliders) do s:Set(draft[k]) end
	f.art:SetText(backgrounds[draft.art])
	mark(f.mine, draft.art == "local")
	if f.page == 5 then
		local hex = draft[f.channel]
		for i, s in ipairs(f.rgb) do s:Set(tonumber(hex:sub(i*2-1, i*2), 16)) end
		tint(f.chip, hex)
		f.hex:SetText("#" .. hex)
		mark(f.mixAccent, f.channel == "accent")
		mark(f.mixBase, f.channel == "base")
	end
	local hint = "Changing a detail selects Full look."
	if draft.art == "local" and f.page == 2 then
		local status = UI.StudioArt.LocalStatus()
		if status == "hidden" then hint = "Streamer mode hides your picture."
		elseif status == "loading" then hint = "Checking your local picture..."
		elseif status == "ready" then hint = "Local picture found. Check the phone."
		else hint = "Picture missing. See the help under Share." end
	end
	f.hint:SetText(hint)
	local names = StudioMod.List()
	if not index(names, selected) then selected = StudioMod.ActiveName() or names[1] end
	f.which:SetText(selected or "No saved looks")
	f.count:SetText("Saved looks   ·   " .. #names .. " / 12")
	f.delete:SetLabel(deleting and "Delete now" or "Delete")
	f.goSave:SetShown(f.page ~= 3)
	f.save:SetShown(f.page == 3)
	note(msg or (comparing and "Showing your current look." or "Preview only. Save a copy to keep it."))
	place()
end
local function page(n)
	blur()
	f.page, deleting = n, nil
	draw()
end

-- Preview on a copy. A rejected input never erases a valid draft or its undo history.
local function change(d, msg, back)
	local clean, err = StudioMod.Normalize(d)
	if not clean then note(err) return end
	local ok, why = StudioMod.Preview(clean)
	if not ok then note(why) return end
	if not back then
		history[#history + 1] = draft
		if #history > 24 then table.remove(history, 1) end
	end
	draft, comparing, deleting = clean, false, nil
	draw(msg)
end
local function alter(key, value, full)
	local d = StudioMod.Normalize(draft)
	d[key] = value
	if full then d.variant = "full" end
	change(d)
end
local function hexInput()
	local d = StudioMod.Normalize(draft)
	d.accent, d.base = f.accent:Text(), f.base:Text()
	change(d, "Preview adjusted for text contrast.")
end

-- A deliberately small local vocabulary. No requests, chat output, pasted scripts or text in saves.
local function reference()
	local words = (W.Str(f.words:Text()) or ""):lower()
	local d = StudioMod.Normalize(draft)
	local used = false
	local function has(s) return words:find("%f[%a]" .. s .. "%f[%A]") end
	local function pair(a, b, art)
		d.accent, d.base, d.art, d.variant, used = a, b, art, "full", true
	end
	if has("sunset") or has("lake") then pair("FFA47B", "141E38", "sunset")
	elseif has("aurora") or has("northern") then pair("5DF7D9", "08132B", "aurora")
	elseif has("stars") or has("space") then pair("C4A6FF", "110D27", "stars")
	elseif has("ocean") or has("sea") then pair("50DAEF", "051F34", "none")
	elseif has("matrix") or has("neon") then pair("A6FF00", "080C0B", "none")
	elseif has("forest") or has("green") then pair("84EBA5", "092117", "none")
	elseif has("ivory") or has("paper") or has("warm") then pair("A25427", "FFF3DC", "none")
	elseif has("winter") or has("snow") then pair("164F85", "E3F2FF", "none") end
	if has("black") then d.base, used = "060609", true end
	if has("white") then d.base, used = "FAFAFC", true end
	if has("red") then d.accent, used = "FC5959", true end
	if has("purple") then d.accent, used = "B77EFF", true end
	for _, swatch in ipairs(palette) do
		if has(swatch[1]) then d.accent, used = swatch[2], true end
	end
	local hex = words:match("#(%x%x%x%x%x%x)%f[%X]") or words:match("^%s*(%x%x%x%x%x%x)%s*$")
	if hex then d.accent, used = hex, true end
	if has("still") or has("no animation") or has("no motion") then d.motion, d.variant, used = "off", "full", true end
	if has("quiet") then d.variant, used = "quiet", true end
	if not used then note("Try sunset, ocean, ivory, lime or #B088FF.") return end
	change(d, "Matched local keywords. Colours adapt for contrast.")
end
local function apply(ok, err)
	if ok then Mod.Close(true) else note(err) end
end
local function browse(by)
	local names = StudioMod.List()
	if #names == 0 then note("Save your first look below.") return end
	selected = names[((index(names, selected) or 1) - 1 + by) % #names + 1]
	change(StudioMod.Get(selected), "Previewing " .. selected .. ".")
end
local function remove()
	if not selected then note("No saved look selected.") return end
	if deleting ~= selected then
		deleting = selected
		draw("Delete for all characters? Click Delete now.")
		return
	end
	local ok, err = StudioMod.Delete(selected)
	if not ok then note(err) return end
	selected, deleting = nil, nil
	if not comparing then StudioMod.Preview(draft) end
	draw("Deleted. Your draft is still available.")
end

local function label(p, x, y, w, words, size, colour, align)
	local t = T.Text(p, size or "sub", colour or "white", align or "LEFT", size == "heading" and "bold" or "medium")
	t:SetPoint("TOPLEFT", p, "TOPLEFT", x, -y)
	t:SetWidth(w)
	t:SetWordWrap(true)
	t:SetText(words)
	return t
end
local function button(p, k, x, y, w, words, tip, action, style)
	local b = T.Pill(p, words, style or "dark", w, 34)
	b:SetPoint("TOPLEFT", p, "TOPLEFT", x, -y)
	KitMod.safeScript(b, "OnClick", function()
		if not Mod.IsShown() or not b:IsVisible() or KitMod.inCombat() then return end
		blur()
		if k ~= "delete" then deleting = nil f.delete:SetLabel("Delete") end
		action()
	end)
	T.Tip(b, words, tip)
	f[k] = b
end
local function field(p, k, x, y, w, hint, max, tip, enter)
	local box
	box = T.Field(p, w, 34, { placeholder = hint, max = max, onEnter = function()
		if Mod.IsShown() and box:IsVisible() and not KitMod.inCombat() and enter then enter() end
	end })
	box:SetPoint("TOPLEFT", p, "TOPLEFT", x, -y)
	T.Tip(box.edit, hint, tip)
	f[k] = box
	f.fields[#f.fields + 1] = box
end
local function group(p, y, keys, names, tips, key)
	for i, k in ipairs(keys) do
		button(p, k, 20 + (i-1)*124, y, 116, names[i], tips[i], function() alter(key, k, key == "motion") end)
	end
end
local function colours(p)
	label(p, 20, 110, 364, "Describe a look", "body")
	field(p, "words", 20, 135, 270, "Try sunset, ice or #FF905B", 100, "Local keywords include ocean, forest, aurora, stars, ivory, neon and still.", reference)
	button(p, "build", 298, 135, 86, "Try", "Match keywords on this computer. Your words stay here.", reference)
	for i, item in ipairs(palette) do
		local b = CreateFrame("Button", nil, p)
		b:SetSize(31, 32)
		b:SetPoint("TOPLEFT", p, "TOPLEFT", 20 + (i-1)*37, -183)
		local dot = T.Tex(b, "circle", "ARTWORK")
		dot:SetSize(24, 24)
		dot:SetPoint("CENTER")
		tint(dot, item[2])
		KitMod.safeScript(b, "OnClick", function()
			if not b:IsVisible() or KitMod.inCombat() then return end
			blur()
			alter("accent", item[2])
		end)
		T.Tip(b, item[1] .. "   #" .. item[2], "Change just the accent. Keep the background and other details.")
		f["swatch" .. i] = b
	end
	for i, k in ipairs({ "accent", "base" }) do
		local x = 20 + (i-1)*137
		label(p, x, 228, 130, i == 1 and "Accent" or "Background", "sub", "quiet")
		local dot = T.Tex(p, "circle", "ARTWORK")
		dot:SetSize(19, 19)
		dot:SetPoint("TOPLEFT", p, "TOPLEFT", x, -259)
		f[k .. "Dot"] = dot
		field(p, k, x+23, 251, 107, "#RRGGBB", 8, "Use six hex digits. Preview both colours together.", hexInput)
	end
	button(p, "preview", 298, 251, 86, "Preview", "Try both colours on the phone.", hexInput)
	label(p, 20, 305, 364, "How much should change?", "body")
	group(p, 331, variants, { "Colours", "Full look", "Quiet" }, {
		"Keep your usual shape and motion.", "Include artwork, shape, light and motion.", "Stronger contrast with fewer effects.",
	}, "variant")
	button(p, "mix", 20, 380, 136, "Mix colours", "Use red, green and blue sliders to choose any colour.", function()
		f.channel = "accent"
		page(5)
	end)
	label(p, 168, 380, 216, "Text and accents adjust for readability.", "sub", "quiet")
end

local function mixer(p)
	label(p, 20, 110, 364, "Mix a colour", "body")
	for i, c in ipairs({ "accent", "base" }) do
		button(p, i == 1 and "mixAccent" or "mixBase", 20+(i-1)*186, 137, 178, i == 1 and "Accent" or "Background",
			"Change this colour only. Keep everything else.", function() f.channel = c draw() end)
	end
	f.rgb = {}
	for i, name in ipairs({ "Red", "Green", "Blue" }) do
		local y = 191+(i-1)*43
		label(p, 20, y+4, 78, name, "body")
		local s = T.Slider(p, 279, { min = 0, max = 255, step = 1, labelW = 40, live = false,
			onChange = function(v)
				if not Mod.IsShown() or f.page ~= 5 or KitMod.inCombat() then return end
				local hex = draft[f.channel]
				alter(f.channel, hex:sub(1, i*2-2) .. string.format("%02X", v) .. hex:sub(i*2+1))
			end })
		s.holder:SetPoint("TOPLEFT", p, "TOPLEFT", 105, -y)
		T.Tip(s, name, "Release to preview on the phone.")
		f.rgb[i] = s
	end
	f.chip = T.Tex(p, "circle", "ARTWORK")
	f.chip:SetSize(36, 36)
	f.chip:SetPoint("TOPLEFT", p, "TOPLEFT", 20, -324)
	f.hex = label(p, 68, 332, 126, "", "body")
	button(p, "mixed", 206, 325, 178, "Back to palette", "Keep these colours in your draft.", function() page(1) end)
	label(p, 20, 382, 364, "Release a slider to preview. The phone adjusts contrast to protect text.", "sub", "quiet")
end

local function details(p)
	label(p, 20, 110, 208, "Wallpaper", "body")
	local function move(by)
		local art = arts[((index(arts, draft.art) or 1)-1+by) % #arts+1]
		alter("art", art, true)
	end
	button(p, "prevArt", 20, 135, 62, "Back", "Previous wallpaper.", function() move(-1) end)
	f.art = label(p, 84, 144, 101, "", "sub", "accent", "CENTER")
	button(p, "nextArt", 187, 135, 62, "Next", "Next built-in wallpaper.", function() move(1) end)
	button(p, "mine", 257, 135, 127, "My picture", "Use the local file described under Share. Click again for a plain background.", function()
		alter("art", draft.art == "local" and "none" or "local", true)
	end)
	f.hint = label(p, 20, 178, 364, "", "sub", "quiet")
	for i, item in ipairs({
		{ "dim", "Dim art", 100, "Darken the wallpaper behind the phone." },
		{ "corner", "Corners", 20, "Round the corners." },
		{ "glass", "Glass", 40, "Make the phone more transparent." },
		{ "glow", "Glow", 100, "Set the intensity of the accent light." },
	}) do
		local k, y = item[1], 208 + (i-1)*36
		label(p, 20, y+4, 104, item[2], "body")
		local s = T.Slider(p, 246, { min = 0, max = item[3], step = 1, value = 0, labelW = 40, live = false,
			onChange = function(v)
				if Mod.IsShown() and f.page == 2 and not KitMod.inCombat() then alter(k, v, true) end
			end })
		s.holder:SetPoint("TOPLEFT", p, "TOPLEFT", 138, -y)
		T.Tip(s, item[2], item[4])
		f.sliders[k] = s
	end
	label(p, 20, 358, 364, "Motion", "body")
	group(p, 383, motions, { "Off", "Low", "Normal" }, {
		"Disable Studio motion.", "Reduce movement and skip pulses.", "Allow motion. Reduce motion still takes priority.",
	}, "motion")
end
local function profiles(p)
	label(p, 20, 110, 364, "Save a copy", "body")
	field(p, "name", 20, 136, 364, "Name your look", 24, "Choose a new name up to 24 bytes. Existing looks stay unchanged.")
	label(p, 20, 180, 364, "Save for this character. Other characters can choose your saved looks too.", "sub", "quiet")
	f.count = label(p, 20, 233, 364, "", "body")
	button(p, "prevLook", 20, 260, 72, "Back", "Preview the previous saved look.", function() browse(-1) end)
	f.which = label(p, 98, 258, 208, "", "sub", "accent", "CENTER")
	button(p, "nextLook", 312, 260, 72, "Next", "Preview the next saved look.", function() browse(1) end)
	button(p, "use", 20, 310, 178, "Use saved", "Use the named saved look and close the editor.", function() apply(StudioMod.Activate(selected)) end)
	button(p, "delete", 206, 310, 178, "Delete", "Remove this saved look from all characters after confirmation.", remove)
	button(p, "reset", 20, 376, 364, "Restore built-in theme", "Return to your last built-in theme. Keep every saved look.", function() apply(StudioMod.Reset()) end)
end
local function sharing(p)
	label(p, 20, 110, 364, "Style code", "body")
	local function import()
		local d, err = StudioMod.Decode(f.code:Text())
		if not d then note(err) return end
		change(d, "Imported for preview. Save a copy to keep it.")
	end
	field(p, "code", 20, 136, 364, "Paste a code here", 160, "Paste with Ctrl+V and preview. Importing never replaces a saved look.", import)
	button(p, "export", 20, 186, 178, "Get code", "Select the draft code for copying. No chat messages are sent.", function()
		local code, err = StudioMod.Encode(draft)
		if not code then note(err) return end
		f.code:SetText(code)
		f.code.edit:SetFocus()
		f.code.edit:HighlightText()
		note("Press Ctrl+C to copy your draft.")
	end)
	button(p, "import", 206, 186, 178, "Preview code", "Try a friend's code without saving it.", import)
	label(p, 20, 237, 364, "Codes contain colours and settings only. Your picture, name and words stay private.", "sub", "quiet")
	label(p, 20, 301, 364, "My picture   ·   optional", "body")
	label(p, 20, 329, 364, "Close WoW. Add a 512 × 1024 TGA here, restart and click My picture under Finish.", "sub", "quiet")
	label(p, 20, 387, 364, "Interface\\AddOns\\WuberMedia\\Wallpaper.tga", "sub", "accent")
end

local function make()
	if f then return end
	f = CreateFrame("Frame", "WuberRX3Studio", UIParent)
	f:Hide()
	f:SetSize(WIDTH, HEIGHT)
	f:SetFrameStrata("FULLSCREEN_DIALOG")
	f:SetFrameLevel(650)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	f.pages, f.fields, f.sliders = {}, {}, {}
	-- Block only the preview phone. Keep the world around it usable.
	f.shield = CreateFrame("Frame", nil, UIParent)
	f.shield:Hide()
	f.shield:SetFrameStrata("FULLSCREEN_DIALOG")
	f.shield:SetFrameLevel(645)
	f.shield:SetAllPoints(ui.win)
	f.shield:EnableMouse(true)
	local p = T.Card(f, nil, nil, { kind = "float" })
	p:SetAllPoints(f)
	local function paint()
		local top, low = T.Look("float.fill"), T.Look("float.low")
		if low then p.bg:Fade(top, low, 1, 1) else p.bg:SetColor(top, 1) end
	end
	paint()
	T.OnTheme(p, paint)
	local crest = T.Tex(p, "crest", "ARTWORK", 1)
	crest:SetSize(30, 30)
	crest:SetPoint("TOPLEFT", p, "TOPLEFT", 20, -16)
	label(p, 60, 20, 202, "Theme Studio", "heading")
	button(p, "compare", 266, 14, 118, "Compare", "Switch between your saved appearance and this draft.", function()
		comparing = not comparing
		if comparing then StudioMod.Cancel() else StudioMod.Preview(draft) end
		draw()
	end)
	for i, name in ipairs({ "Palette", "Finish", "Profiles", "Share" }) do
		local pane = CreateFrame("Frame", nil, p)
		pane:SetAllPoints(p)
		f.pages[i] = pane
		button(p, "tab" .. i, 20+(i-1)*93, 59, 85, name, "Open " .. name .. " in Theme Studio.", function() page(i) end)
	end
	f.pages[5] = CreateFrame("Frame", nil, p)
	f.pages[5]:SetAllPoints(p)
	mixer(f.pages[5])
	colours(f.pages[1])
	details(f.pages[2])
	profiles(f.pages[3])
	sharing(f.pages[4])
	f.note = label(p, 20, 431, 364, "", "sub", "accent")
	button(p, "cancel", 20, 469, 98, "Cancel", "Close without keeping the draft.", function() Mod.Close(true) end, "ghost")
	button(p, "undo", 126, 469, 88, "Undo", "Undo the last change to this draft.", function()
		if #history == 0 then note("No changes to undo.") return end
		change(table.remove(history), nil, true)
	end)
	button(p, "goSave", 222, 469, 162, "Save as", "Give this draft a name.", function() page(3) f.name.edit:SetFocus() end, "primary")
	button(p, "save", 222, 469, 162, "Save and use", "Keep a new copy of your draft and use it on this character.", function()
		if comparing then note("Choose See draft before saving.") return end
		apply(StudioMod.Save(f.name:Text(), draft))
	end, "primary")
end

function Mod.Close(resume)
	if not Mod.IsShown() then return end
	local from = origin
	blur()
	f:Hide()
	f.shield:Hide()
	StudioMod.Cancel()
	for _, b in ipairs(f.fields) do b:SetText("") end
	origin, history, draft, selected, comparing, deleting = nil, nil, nil, nil, nil, nil
	if KitMod.inCombat() then return end
	UI.SyncSecure()
	if resume and from == "welcome" then UI.RX3Welcome.Open(true, 2)
	elseif resume and from == "settings" then UI.OpenSettings("window") end
end
function Mod.Open(from)
	if Mod.IsShown() then return true end
	if not (W.db and StudioMod and UI.StudioArt) or KitMod.inCombat() or W.RideActive() or UI.Closing()
		or UI.InCinematic() or UI.EatsLive() or UI.NpcWindowUp() or (UI.Pickup and UI.Pickup.IsShown())
		or (UI.QuickSetup and UI.QuickSetup.IsShown()) then return false end
	if UI.RX3Welcome.IsShown() then from = "welcome" UI.RX3Welcome.Close(false) end
	if ui.settingsOpen then UI.CloseSettings(true) from = from or "settings" end
	if ui.coaching then UI.EndCoach() end
	UI.Show("home")
	if not UI.IsShown() then return false end
	if ui.splashing then UI.EndSplash() end
	make()
	origin, history, draft = from, {}, StudioMod.Current()
	if not draft then
		draft = StudioMod.Default()
		draft.accent, draft.base, draft.variant = token("accent"), token("black"), "colour"
	end
	f:Show()
	f.shield:Show()
	UI.SyncSecure()
	page(1)
	return true
end
local function dismiss() Mod.Close(false) end
W.On("PLAYER_REGEN_DISABLED", dismiss)
W.On("CONFIRM_SUMMON", dismiss)
W.On("PLAYER_LEAVING_WORLD", dismiss)
W.Listen("MAYOPEN_CLOSED", dismiss)
W.Listen("RIDE", function() if W.RideActive() then dismiss() end end)
W.Listen("PAGE", function()
	if Mod.IsShown() and (ui.settingsOpen or ui.tab ~= "Ride" or ui.screen ~= "home") then dismiss() end
end)
W.Listen("SETTINGS", function(key)
	if key == "studioWallpaper" and Mod.IsShown() and f.page == 2 then draw() end
end)
W.On("DISPLAY_SIZE_CHANGED", place)
W.On("UI_SCALE_CHANGED", place)
