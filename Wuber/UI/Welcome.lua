-- SPDX-License-Identifier: GPL-3.0-only
-- Module: UI.Welcome
-- Purpose: Size the phone first, personalise it, check the player's world and learn the booking flow.
-- API: UI.RX3Welcome (Open, OnOpen, Due, IsShown, Close)
-- Internals: make, draw, size, place, drawWorld, chooseType
-- Uses: UI.Kit, UI.Window, UI.Coach
-- Later: UI.Settings.ThemePicker, UI.Settings.Panel, Drive.Core, UI.Map.Base, UI.ThemeStudio
-- Events: On ADDON_LOADED, PLAYER_REGEN_DISABLED, PLAYER_REGEN_ENABLED, DISPLAY_SIZE_CHANGED, UI_SCALE_CHANGED, CONFIRM_SUMMON
--   listens WINDOW_DRAG, RIDE, PAGE, MAYOPEN_CLOSED, SETTINGS; fires SETTINGS
-- Saved: W.db.rx3WelcomeDone, W.db.rx3Welcome430, W.db.scale
-- Standalone: no
-- Test: tests/rx3/welcome_test.lua, tests/rx3/welcome_layout_test.lua, tests/rx3/region_test.lua
-- From: RX3 4.2.6
local ADDON, W = ...
local Mod = W.Module("UI.Welcome", { "UI.Kit", "UI.Window", "UI.Coach" })
local KitMod, CoachMod = W.Mod("UI.Kit"), W.Mod("UI.Coach")
local UI, ui, T = W.UI, KitMod.ui, W.Theme
UI.RX3Welcome = Mod

-- Independent of phone scale so that the controls themselves always fit.
local WIDTH, HEIGHT, PAD = 372, 352, 20
local titles = { "How big should Wuber be?", "Choose your colours", "Your map and chat", "Region and server type", "Ready for a ride?" }
local f, due, resume, draftRegion
local draw, close

local function available()
	return not KitMod.inCombat() and not UI.InCinematic() and not CoachMod.Busy() and not UI.EatsLive()
		and not UI.NpcWindowUp() and not (UI.QuickSetup and UI.QuickSetup.IsShown())
		and not (UI.ThemeStudio and UI.ThemeStudio.IsShown and UI.ThemeStudio.IsShown())
end

local function place()
	if not f or not f:IsShown() then return end
	local w, h = UIParent:GetWidth(), UIParent:GetHeight()
	local s = math.min(1, (w - 16) / WIDTH, (h - 16) / HEIGHT)
	if s <= 0 then return end
	local p = KitMod.rectOf(ui.win)
	if p then s = math.min(s, math.max(0.82, (math.max(w - p.r, p.l) - 24) / WIDTH)) end
	local x, y = w / 2, h / 2
	if p then
		local half = WIDTH * s / 2
		-- Prefer the roomier edge. On a very narrow display the card may cover
		-- the middle of the phone. It never moves a position the player saved.
		if w - p.r >= p.l then x = p.r + half + 14 else x = p.l - half - 14 end
		y = (p.t + p.b) / 2
	end
	local function fit(v, span, card)
		local gap = card * s / 2 + 8
		return math.max(gap, math.min(v, span - gap))
	end
	f:SetScale(s)
	f:ClearAllPoints()
	f:SetPoint("CENTER", UIParent, "BOTTOMLEFT", fit(x, w, WIDTH) / s, fit(y, h, HEIGHT) / s)
end

local function percent()
	return math.floor(UI.WantedScale() * 100 + 0.5)
end
local function size(value)
	if value == "fit" then UI.SetSize("fit") else
		W.db.scale = math.max(50, math.min(150, value)) / 100
		W.Fire("SETTINGS", "scale")
	end
	UI.PlaceWindow()
	draw()
end
local function changeTheme(delta)
	local choices = W.Mod("UI.Settings.ThemePicker").ThemeChoices().choices
	if #choices == 0 then return end
	local current = 0
	for i, ch in ipairs(choices) do if ch.value == T.ThemeId() then current = i end end
	T.SetTheme(choices[(current - 1 + delta) % #choices + 1].value)
	draw()
end
local function selectPins(mode)
	W.RX3SetPins(mode)
	draw()
end

local kinds = { PvE = "Normal (PvE)", PvP = "PvP", RP = "RP", RPPvP = "RP-PvP", HC = "Hardcore" }
local factions = { H = "Horde", A = "Alliance" }
local sources = {
	named = "Detected from your WoW realm.",
	chosen = "Saved by you for this server.",
	memory = "Remembered for this server.",
	founders = "Matched by server ID.",
	servers = "Matched by server ID.",
	peers = "Suggested by players on this server.",
	helper = "Suggested by Wuber Helper.",
	helperlist = "Suggested by Wuber Helper.",
}

-- Some builds give a region number even when the game withholds the
-- realm name. This can suggest a region only, never PvP or Normal.
local function clientRegion()
	local get = rawget(_G, "GetCurrentRegion")
	if type(get) ~= "function" then return nil end
	local ok, n = pcall(get)
	n = ok and W.Num(n)
	if n == 1 then return "US" end
	if n == 3 then return "EU" end
end

local function choose(btn, active) btn:SetStyle(active and "primary" or "dark") end
local function drawWorld()
	local rules, source = W.Ruleset(), W.RulesetSource()
	local region, kind = (rules or ""):match("^([A-Z]+)%-(.+)$")
	local locked = source == "named"
	if locked then draftRegion = nil end
	f.region = draftRegion or region or clientRegion()
	local note = sources[source] or (f.region and "Region suggested by WoW." or "WoW did not report your realm.")
	if draftRegion and draftRegion ~= region then
		kind, note = nil, "Choose a type to save this region."
	elseif source == "chosen" and W.RulesetDoubt() then
		note = "Your saved choice differs from other reports."
	end
	local faction = factions[W.Faction()]
	f.world:SetText((f.region or "Region unknown") .. " · " .. (kinds[kind] or "Type unknown") .. (faction and " · " .. faction or ""))
	f.source:SetText(note)
	f.detected:SetShown(locked)
	f.worldHint:SetShown(not locked)
	f.worldHint:SetText(f.region and "Tap a type to save. This won't switch realms." or "Choose a region first, or press Next to skip.")
	for _, key in ipairs({ "US", "EU" }) do
		f[key]:SetShown(not locked)
		choose(f[key], key == f.region)
	end
	for key in pairs(kinds) do
		f[key]:SetShown(not locked)
		f[key]:SetAlpha(f.region and 1 or 0.45)
		choose(f[key], key == kind)
	end
end

local function chooseType(key)
	-- A realm name arriving late still wins. Save only a region the
	-- player saw and a type they tapped, never a guess on Next or Skip.
	if f.region and not W.NamedRuleset() then W.SetRuleset(f.region .. "-" .. key) end
	draftRegion = nil
	draw()
end

local function text(parent, x, y, width, words, kind, colour, centre)
	local label = T.Text(parent, kind or "body", colour or "white", centre and "CENTER" or "LEFT",
		kind == "heading" and "bold" or "medium")
	label:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
	label:SetWidth(width)
	label:SetWordWrap(true)
	label:SetText(words)
	return label
end

local function make()
	if f then return end
	f = CreateFrame("Frame", "WuberRX3Welcome", UIParent)
	f:Hide()
	f:SetSize(WIDTH, HEIGHT)
	f:SetFrameStrata("FULLSCREEN_DIALOG")
	f:SetFrameLevel(640)
	f:SetClampedToScreen(true)
	f:EnableMouse(true)
	local panel = T.Card(f, nil, nil, { kind = "float" })
	panel:SetAllPoints(f)
	local function paint()
		local top, low = T.Look("float.fill"), T.Look("float.low")
		if low then panel.bg:Fade(top, low, 1, 1) else panel.bg:SetColor(top, 1) end
	end
	paint()
	T.OnTheme(panel, paint)
	local crest = T.Tex(panel, "crest", "ARTWORK", 1)
	crest:SetSize(30, 30)
	crest:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD, -15)
	f.build = text(panel, 60, 22, 214, "WUBER   /   " .. W.VERSION, "sub", "accent")
	f.step = text(panel, 295, 22, 60, "", "sub", "quiet", true)
	f.title = text(panel, PAD, 58, 332, "", "heading")
	f.bars, f.pages = {}, {}
	for i = 1, #titles do
		local bar = panel:CreateTexture(nil, "ARTWORK")
		bar:SetSize(62, 3)
		bar:SetPoint("TOPLEFT", panel, "TOPLEFT", PAD + 67.5 * (i - 1), -47)
		f.bars[i] = bar
		local page = CreateFrame("Frame", nil, panel)
		page:SetAllPoints(panel)
		f.pages[i] = page
	end
	local function button(page, key, x, y, w, label, tip, fn, style)
		local b = T.Pill(page and f.pages[page] or panel, label, style or "dark", w, 36)
		b:SetPoint("TOPLEFT", page and f.pages[page] or panel, "TOPLEFT", x, -y)
		KitMod.safeScript(b, "OnClick", function()
			if f:IsShown() and (not page or page == f.page) and not KitMod.inCombat() then fn() end
		end)
		T.Tip(b, label, tip)
		f[key] = b
	end
	local a, b, c, d, e = unpack(f.pages)
	text(a, PAD, 93, 332, "Adjust the phone while you look at it. Your choices save as you go.", "body", "quiet")
	button(1, "minus", 20, 149, 86, "−", "Make the phone 5 percentage points smaller.", function() size(percent() - 5) end)
	f.percent = text(a, 110, 155, 152, "", "heading", "accent", true)
	button(1, "plus", 266, 149, 86, "+", "Make the phone 5 percentage points larger.", function() size(percent() + 5) end)
	button(1, "compact", 20, 199, 109, "Compact", "Start at 70% of normal size.", function() size(70) end)
	button(1, "normal", 135, 199, 105, "Normal", "Use 100% if there is room.", function() size(100) end)
	button(1, "auto", 246, 199, 106, "Auto fit", "Adapt to your screen and UI scale.", function() size("fit") end)
	f.sizeNote = text(a, PAD, 252, 332, "", "sub", "quiet")

	text(b, PAD, 93, 332, "Preview a colour scheme on the phone. Keep the current one by pressing Next.", "body", "quiet")
	button(2, "prevTheme", 20, 151, 54, "<", "Preview the previous theme.", function() changeTheme(-1) end)
	f.theme = text(b, 81, 159, 210, "", "body", "accent", true)
	button(2, "nextTheme", 298, 151, 54, ">", "Preview the next theme.", function() changeTheme(1) end)
	button(2, "studio", PAD, 204, 332, "Theme Studio", "Create, preview and share a look. Return here when you close the studio.", function()
		if not (UI.ThemeStudio and UI.ThemeStudio.Open) then return end
		close(false)
		if UI.ThemeStudio.Open("welcome") == false then Mod.Open(true, 2) end
	end)
	text(b, PAD, 253, 332, "You can also customise your theme in Settings under Look and size.", "sub", "quiet")

	text(c, PAD, 91, 332, "Driver pins on the world map", "body")
	for i, mode in ipairs({ "off", "small", "standard" }) do
		local choice = mode
		button(3, mode, 20 + 113 * (i - 1), 118, 106, ({ "Off", "Small", "Normal" })[i],
			"Choose how driver pins appear.", function() selectPins(choice) end)
	end
	text(c, PAD, 170, 332, "When you drive", "body")
	button(3, "quiet", 20, 197, 117, "Quiet", "No public advert or automatic reply to a public request.", function() W.RX3SetQuiet(true) draw() end)
	button(3, "optIn", 144, 197, 208, "Adverts + replies", "Allow a public advert on opening and whispers to people asking in chat.", function() W.RX3SetQuiet(false) draw() end)
	f.quietNote = text(c, PAD, 246, 332, "", "sub", "quiet")

	f.world = text(d, PAD, 91, 332, "", "body", "accent")
	f.source = text(d, PAD, 116, 332, "", "sub", "quiet")
	f.detected = text(d, PAD, 161, 332, "Wuber looks for drivers in your world and faction. If you switch characters, Wuber checks again.\n\nOnly WoW can change which realm you play on.", "body")
	for i, id in ipairs({ "US", "EU" }) do
		button(4, id, PAD + 170 * (i - 1), 141, 162, id, "Pick the region you play in. This does not move your character.", function()
			draftRegion = id
			draw()
		end)
	end
	for _, spec in ipairs({ { "PvE", 20, 183, 150 }, { "PvP", 178, 183, 83 }, { "RP", 269, 183, 83 },
		{ "RPPvP", 20, 225, 162 }, { "HC", 190, 225, 162 } }) do
		local id, x, y, width = unpack(spec)
		button(4, id, x, y, width, kinds[id], "Save this server type for matching drivers. This does not change your actual realm.", function() chooseType(id) end)
	end
	f.worldHint = text(d, PAD, 270, 332, "", "sub", "quiet")

	text(e, PAD, 91, 332, "Search Ride, then check the fare. Confirm pickup only when ready. It can cost a Soul Shard.", "body")
	text(e, PAD, 148, 332, "After landing, enter the gold in Trade yourself. If unsure, check both balances first.", "body")
	text(e, PAD, 204, 332, W.RX3Privacy(), "sub", "quiet")
	button(5, "practice", 20, 253, 151, "Practice", "See an example without asking for a summon.", function() if UI.Pickup then UI.Pickup.Practice() end end)
	button(5, "guide", 178, 253, 174, "Show me around", "Start the guided tour of Ride, payments and driving.", function() close(true) UI.ReplayCoach() end)

	button(nil, "skip", 20, 300, 85, "Skip", "Keep these choices. Return from Settings under Help.", function() close(true) end, "ghost")
	button(nil, "back", 113, 300, 90, "Back", "Return to the previous step.", function() f.page = math.max(1, f.page - 1) draw() end)
	button(nil, "next", 211, 300, 141, "Next", "Continue with these settings.", function()
		if f.page == #titles then close(true) else f.page = f.page + 1 draw() end
	end, "primary")
end

function draw()
	if not f or not f:IsShown() then return end
	if f.page ~= 4 then draftRegion = nil end
	f.step:SetText(f.page .. " / " .. #titles)
	f.title:SetText(titles[f.page])
	for i, page in ipairs(f.pages) do
		page:SetShown(i == f.page)
		f.bars[i]:SetColorTexture(T.RGB(i <= f.page and "accent" or "off", 1))
	end
	f.back:SetShown(f.page > 1)
	f.next:SetLabel(f.page == #titles and "Start riding" or "Next")
	if f.page == 1 then
		local pct = percent()
		f.percent:SetText(pct .. "%")
		choose(f.compact, W.db.scale == 0.7)
		choose(f.normal, W.db.scale == 1)
		choose(f.auto, W.db.scale == nil)
		f.sizeNote:SetText((tonumber(W.db.scale) or 0) * 100 > pct + 1 and "The phone is at the limit for this screen." or "Drag the top of the phone to move it.")
	elseif f.page == 2 then
		local th = T.THEMES[T.ThemeId()]
		local active = T.Studio and T.Studio.ActiveName and T.Studio.ActiveName()
		f.theme:SetText(active or (th and th.name) or "Current look")
		f.studio:SetShown(UI.ThemeStudio ~= nil and UI.ThemeStudio.Open ~= nil)
	elseif f.page == 3 then
		local mode, quiet = W.RX3Pins(), W.RX3IsQuiet()
		for _, k in ipairs({ "off", "small", "standard" }) do choose(f[k], k == mode) end
		local both = W.db.advertOnline and W.Drive.opts().autoReply == true
		choose(f.quiet, quiet)
		choose(f.optIn, both)
		f.quietNote:SetText(quiet and "You still get Wuber bookings. No public adverts or replies to public requests."
			or both and "Opening may post in public chat and whisper people looking for a summon."
			or "Using your custom chat settings. Pick an option above to replace them.")
	elseif f.page == 4 then
		drawWorld()
	end
	place()
end

function Mod.IsShown() return f ~= nil and f:IsShown() end
function close(done)
	if done then W.db.rx3WelcomeDone, W.db.rx3Welcome430, due, resume = true, true, false, nil end
	ui.welcoming = nil
	if f then f:Hide() end
end
Mod.Close = close
function Mod.Open(manual, page)
	if not W.db or not available() then return false end
	if manual then
		if ui.coaching then UI.EndCoach() end
		if ui.settingsOpen and UI.CloseSettings then UI.CloseSettings(true) end
		UI.Show("home")
	end
	if not UI.IsShown() or ui.closing or ui.settingsOpen or ui.tab ~= "Ride" or ui.screen ~= "home" then return false end
	make()
	if ui.splashing then UI.EndSplash() end
	f.page = manual and (titles[page] and page or 1) or resume or 1
	resume, ui.welcoming = nil, true
	f:Show()
	draw()
	return true
end

-- The existing first-open scheduler waits for a quiet login. A saved scale
-- migration mark identifies an older installation before Window migrates it.
W.On("ADDON_LOADED", function(name)
	if name ~= ADDON or not W.db or W.db.rx3Welcome430 then return end
	due = W.freshInstall or W.db.rx3WelcomeDone == true or W.db.firstOpen ~= nil or W.db.scaleV == 2 or tonumber(W.db.scale) ~= nil
	if W.freshInstall and W.db.scale == nil then W.db.scale = 0.8 end
end)
function Mod.Due() return due and not W.db.rx3Welcome430 end
function Mod.OnOpen()
	if not Mod.Due() or Mod.IsShown() then return end
	local opened = UI.Opens()
	W.After(0.48, function()
		if opened == UI.Opens() and Mod.Due() and not Mod.IsShown() then Mod.Open(false) end
	end)
end
local function pause()
	if Mod.IsShown() then resume = f.page close(false) end
end
W.On("PLAYER_REGEN_DISABLED", pause)
W.On("CONFIRM_SUMMON", pause)
W.Listen("MAYOPEN_CLOSED", pause)
W.Listen("RIDE", function() if W.RideActive() then pause() end end)
W.Listen("SETTINGS", function(key)
	if key == "ruleset" and Mod.IsShown() and f.page == 4 then drawWorld() end
end)
W.Listen("PAGE", function()
	if Mod.IsShown() and (ui.tab ~= "Ride" or ui.screen ~= "home" or ui.settingsOpen) then close(true) end
end)
W.On("PLAYER_REGEN_ENABLED", function()
	if resume then W.After(1, function() if resume and UI.IsShown() then Mod.Open(false) end end) end
end)
W.Listen("WINDOW_DRAG", function(on) if not on then place() end end)
W.On("DISPLAY_SIZE_CHANGED", draw)
W.On("UI_SCALE_CHANGED", draw)
