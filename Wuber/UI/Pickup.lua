-- SPDX-License-Identifier: GPL-3.0-only
-- Module: UI.Pickup
-- Purpose: Local review of one exact summon before a second, deliberate click.
-- API: UI.Pickup (Review, ReviewHeard, ReviewRaid, Practice, IsShown, Close, Target, Approved, HeardKey)
-- Internals: make, present, ready
-- Uses: UI.Kit, UI.Secure
-- Later: UI.Rider.Home, UI.Window, UI.Welcome, UI.ThemeStudio
-- Events: On PLAYER_REGEN_DISABLED, PLAYER_LEAVING_WORLD, CONFIRM_SUMMON; listens PAGE, RIDE
-- Saved: none
-- Standalone: no
-- Test: tests/rx3/pickup_test.lua, tests/rx3/extra_pickups_test.lua
-- From: RX3 4.2.6
local ADDON, W = ...
local Mod = W.Module("UI.Pickup", { "UI.Kit", "UI.Secure" })
local Kit = W.Mod("UI.Kit")
local UI, ui, T = W.UI, Kit.ui, W.Theme
UI.Pickup = Mod

-- Only the review knows this snapshot. Never hold a mutable driver or plan.
local f, pending
local function origin() return W.ZoneHere() or W.DestHere() or "Here" end
function Mod.IsShown() return pending ~= nil and f:IsShown() end
function Mod.Target(which)
	if Mod.IsShown() and which == pending.kind then
		if which == "request" then return f.live end
		if which == "heard" then return f.heard end
	end
end

function Mod.Close()
	if not pending then return end
	local old = pending
	pending = nil
	f:Hide()
	if old.kind == "request" then UI.Slot("request", f.live, nil) end
	if not Kit.inCombat() then UI.SyncSecure() end
end

local function samePage(p)
	return UI.IsShown() and not UI.Closing() and ui.tab == p.tab and ui.screen == p.screen and ui.confirmKey == p.card
		and not ui.settingsOpen and not Kit.inCombat()
end
function Mod.TooSoon()
	return pending and GetTime() - pending.at < 0.65
end
local function ready(kind)
	local p = pending
	if not p or p.kind ~= kind or not f:IsVisible() or not samePage(p) then return end
	if not Mod.TooSoon() and GetTime() - p.at < 30 and not W.RideActive() and origin() == p.from then return p end
end

-- Recheck immediately before the secure click, even if the UI hasn't redrawn.
function Mod.Approved(button, d)
	local p = ready("request")
	return p and button == f.live and d and p.key == d.key and p.dest == d.dest
		and p.price == d.price and p.house == (W.GuildRideWith(d) == true)
		and p.addr == (d.raw or d).addr and p.macro == W.RequestMacro(d.key)
end
function Mod.HeardKey(button)
	local p = ready("heard")
	if p and button == f.heard then
		local line, to = W.Heard.Whisper(p.key)
		if p.to == to and p.line == line then return p.key end
	end
end
local function raidClick()
	local p = ready("raid")
	if not p then
		if not Mod.TooSoon() then Mod.Close() end
		return
	end
	local info = UI.RaidHere()
	Mod.Close()
	if info and not info.queued and info.runner == p.runner and info.place == p.place then
		p.ask()
	else
		UI.Toast("Raid pickup changed. Check the list again.", "warn")
	end
end

local function make()
	if f then return end
	f = CreateFrame("Frame", "WuberRX3Pickup", UIParent)
	f:Hide()
	f:SetSize(388, 328)
	f:SetFrameStrata("FULLSCREEN_DIALOG")
	f:SetFrameLevel(650)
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
	local function text(y, kind, colour)
		local label = T.Text(panel, kind, colour, "LEFT", kind == "heading" and "bold" or "medium")
		label:SetPoint("TOPLEFT", panel, "TOPLEFT", 20, -y)
		label:SetWidth(348)
		label:SetWordWrap(true)
		return label
	end
	f.status = text(17, "sub", "accent")
	f.title = text(44, "heading", "white")
	f.route = text(85, "body", "white")
	f.driver = text(132, "body", "accent")
	f.warning = text(175, "body", "quiet")
	local function button(x, y, width, words, style, action)
		local b = T.Pill(panel, words, style, width, 36)
		b:SetPoint("TOPLEFT", panel, "TOPLEFT", x, -y)
		if action then Kit.safeScript(b, "OnClick", action) end
		return b
	end
	f.live = button(166, 273, 202, "Confirm pickup", "primary")
	f.heard = button(166, 273, 202, "Confirm pickup", "primary")
	f.raid = button(166, 273, 202, "Confirm pickup", "primary", raidClick)
	f.simulate = button(166, 273, 202, "Try sample pickup", "primary", function()
		if not pending or pending.kind ~= "practice" then return end
		f.title:SetText("Practice complete")
		f.driver:SetText("No driver contacted or gold spent")
		f.warning:SetText("On a real ride, accept the summon in WoW. After landing, check the fare and enter the gold in Trade yourself.")
		f.simulate:Hide()
	end)
	f.cancel = button(20, 273, 138, "Cancel", "dark", Mod.Close)
	f.practice = button(20, 229, 348, "Practice instead", "ghost", function() Mod.Practice() end)
	Kit.safeScript(f, "OnUpdate", function()
		local p = pending
		if not p or p.kind == "practice" then return end
		local left = math.ceil(p.at + 30 - GetTime())
		if left <= 0 or not samePage(p) then return Mod.Close() end
		if left ~= p.left then
			p.left = left
			f.status:SetText("REVIEW   /   Nothing sent   ·   " .. left .. "s left")
		end
	end)
	Kit.safeScript(f, "OnHide", Mod.Close)
end

local function present(p, route, driver, warning)
	if UI.ThemeStudio and UI.ThemeStudio.IsShown() then return false end
	if Kit.inCombat() or W.RideActive() or pending or UI.Closing() then return false end
	make()
	if UI.RX3Welcome and UI.RX3Welcome.IsShown() then UI.RX3Welcome.Close(true) end
	local demo = p.kind == "practice"
	p.tab, p.screen, p.card, p.from, p.at = ui.tab, ui.screen, ui.confirmKey, origin(), GetTime()
	pending = p
	f:SetScale(math.min(1, (UIParent:GetWidth() - 16) / 388, (UIParent:GetHeight() - 16) / 328))
	f:ClearAllPoints()
	f:SetPoint("CENTER", ui.win or UIParent, "CENTER")
	f.status:SetText(demo and "PRACTICE   /   No messages" or "REVIEW   /   Nothing sent   ·   30s left")
	f.title:SetText(demo and "Sample pickup" or "Ready for pickup?")
	f.route:SetText(route)
	f.driver:SetText(driver)
	f.warning:SetText(warning)
	f.cancel:SetLabel(demo and "Close" or "Cancel")
	f.live:SetShown(p.kind == "request")
	f.heard:SetShown(p.kind == "heard")
	f.raid:SetShown(p.kind == "raid")
	f.practice:SetShown(not demo)
	f.simulate:SetShown(demo)
	if p.kind == "request" then UI.Slot("request", f.live, { key = p.key, price = p.price, place = p.dest, house = p.house }) end
	f:Show()
	UI.SyncSecure()
	return true
end

function Mod.Practice()
	Mod.Close()
	return present({ kind = "practice" }, "Stormwind  →  Ironforge", "Sample driver   ·   2g (example)",
		"Check the destination and fare. In a real pickup, only confirm when you're ready for a summon.")
end

local warning = "Confirming contacts this driver now. A Warlock may spend a Soul Shard right away."
function Mod.Review(o, data)
	local first = data and data.drivers and data.drivers[1]
	local d = UI.Driver(o.key or (first and first.key))
	if not d or not d.price or not d.dest then return false end
	local house = W.GuildRideWith(d) == true
	local p = { kind = "request", key = d.key, price = d.price, house = house, dest = d.dest, addr = (d.raw or d).addr, macro = W.RequestMacro(d.key) }
	return present(p, W.PlaceLabel(origin()) .. "  →  " .. W.PlaceLabel(d.dest),
		W.ShowName(d.name, "driver") .. "   ·   " .. (house and "Free" or W.Money(d.price)), warning)
end
function Mod.ReviewHeard(key, line, to)
	return present({ kind = "heard", key = key, line = line, to = to }, line, "Whisper " .. W.ShowName(to, "driver"), warning)
end
function Mod.ReviewRaid(info, ask)
	return present({ kind = "raid", runner = info.runner, place = info.place, ask = ask },
		origin() .. "  →  " .. (info.place or "Raid"), "Raid leader   ·   " .. W.ShowName(info.runner, "driver"),
		"Confirming joins the raid summon queue. A Warlock may spend a Soul Shard right away.")
end
W.On("PLAYER_REGEN_DISABLED", Mod.Close)
W.On("PLAYER_LEAVING_WORLD", Mod.Close)
W.On("CONFIRM_SUMMON", Mod.Close)
W.Listen("PAGE", function() if pending and not samePage(pending) then Mod.Close() end end)
W.Listen("RIDE", function() if pending and W.RideActive() then Mod.Close() end end)
