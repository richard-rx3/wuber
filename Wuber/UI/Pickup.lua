-- SPDX-License-Identifier: GPL-3.0-only
-- Module: UI.Pickup
-- Purpose: Review one exact summon before a deliberate click, or rehearse a fictional trip.
-- API: UI.Pickup (Review, ReviewHeard, ReviewRaid, Practice, IsShown, Close, Target, Approved, HeardKey)
-- Internals: make, present, ready, offers, lesson, act, tick, fly, checkFare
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
	if old.kind == "practice" then
		f.gold.edit:ClearFocus()
		f.gold:SetText("")
	end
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

-- Fictional offers only. No driver keys, request macros, trade targets or saved trips.
-- Keep the normal pickup modal open so UI.Secure has no live target during practice.
local city = { name = "Ember", place = "Ironforge", fare = 2 }
local village = { name = "Ashveil", place = "Kharanos", fare = 1 }
local function mock()
	if pending and pending.kind == "practice" then return pending end
end

-- The marker follows a short illustrative arc, never player coordinates.
local function locate(t, x, y)
	t:ClearAllPoints()
	t:SetPoint("CENTER", f.flight, "LEFT", x, y)
end
local function arc(u) return 18 + 312 * u, 16 * math.sin(u * math.pi) - 7 end
local function buildFlight(parent)
	local strip = CreateFrame("Frame", nil, parent)
	f.flight = strip
	strip:SetSize(348, 40)
	strip:SetPoint("TOPLEFT", parent, "TOPLEFT", 20, -228)
	for i = 1, 19 do
		local dot = T.Circle(strip, 4, "accent")
		dot:SetAlpha(0.48)
		locate(dot, arc(i / 20))
	end
	locate(T.Icon(strip, "pin", 18, "quiet"), 18, -7)
	locate(T.Icon(strip, "ms_portal", 24, "accent"), 330, -7)
	-- The same small set of textures is reused for every frame and replay.
	strip.body = T.Circle(strip, 8, "white", "OVERLAY")
	strip.body:SetSize(16, 7)
	strip.head = T.Circle(strip, 6, "white", "OVERLAY")
	strip.tail = T.Circle(strip, 4, "accent", "OVERLAY")
	strip.tail:SetSize(11, 3)
	strip.wings = {}
	for i = 1, 6 do
		local feather = T.Circle(strip, 5, "accent", "OVERLAY")
		feather:SetSize(13 - 2 * ((i - 1) % 3), 5)
		strip.wings[i] = feather
	end
end
local function fly(p, elapsed)
	-- Keep movement optional. A stationary diagram still shows the countdown.
	local moving = not T.ReduceMotion() and T.MayMove(f.flight) ~= "off"
	local progress = math.min(1, elapsed / 4)
	local x, y = arc(moving and progress or (progress == 1 and 1 or 0))
	local spread = progress == 1 and 0.28 or (moving and 0.73 + math.sin(elapsed * 10) * 0.26 or 0.85)
	locate(f.flight.body, x, y)
	locate(f.flight.head, x + 8, y + 1)
	locate(f.flight.tail, x - 10, y)
	for i = 1, 3 do
		locate(f.flight.wings[i], x + 4 - i * 3, y + i * 4 * spread)
		locate(f.flight.wings[i + 3], x + 4 - i * 3, y - i * 4 * spread)
	end
	local second = math.floor(elapsed)
	if p.second ~= second then
		p.second = second
		if second < 4 then
			f.driver:SetText(p.offer.name .. " flying to " .. p.offer.place .. "   ·   about " .. (4 - second) .. "s")
		else
			f.driver:SetText("At " .. p.offer.place .. "   ·   Helpers ready " .. math.min(2, second - 4) .. "/2")
		end
	end
end

local function label(b, words, tip)
	T.TipHide(b)
	b:SetShown(words ~= nil)
	if not words then return end
	b:SetLabel(words)
	T.Tip(b, words, tip)
end
local function lesson(p, stage, step, title, route, driver, warning, primary, secondary, hint)
	p.stage, p.start, p.left = stage, GetTime(), nil
	f.status:SetText("PRACTICE   " .. step .. "/6   ·   " .. (p.sent and "1 simulated request" or "0 requests"))
	f.title:SetText(title)
	f.route:SetText(route)
	f.driver:SetText(driver)
	f.warning:SetText(warning)
	f.hint:SetText(hint or "")
	f.pace:SetShown(stage == "offers")
	f.gold:SetShown(stage == "trade")
	f.flight:SetShown(stage == "flight")
	f.simulate:SetActive(stage ~= "review" and stage ~= "summon")
	f.alternate:SetActive(stage ~= "summon")
	label(f.simulate, primary, warning)
	label(f.alternate, secondary, stage == "offers" and "Review the cheaper landing before asking for a ride." or
		(stage == "review" and "Return to both offers without sending a request." or "This affects only the sample ride."))
	local restart = stage ~= "offers" and stage ~= "done" and stage ~= "declined"
	f.restart:SetShown(restart)
	f.cancel:SetWidth(restart and 138 or 348)
	f.cancel:SetLabel(stage == "done" and "Done" or "Close")
end
local function offers(p, feedback)
	p.offer, p.sent, p.paused = nil, nil, nil
	f.gold.edit:ClearFocus()
	f.gold:SetText("")
	lesson(p, "offers", 1, "Choose a landing",
		"You're in Stormwind. Your group is waiting inside Ironforge.",
		"Ember lands inside. Ashveil lands outside.",
		feedback or "Compare both offers. Summon me opens a review. It does not contact a driver.",
		"Summon me   ·   Ironforge   ·   2g", "Summon me   ·   Kharanos   ·   1g")
	label(f.pace, p.slow and "Untimed   ·   Use 30s timer" or "30s review   ·   Turn timer off",
		"Only practice lets you turn off the review timer.")
end
local function review(p, offer)
	p.offer = offer
	lesson(p, "review", 2, "Ready for pickup?", "Stormwind  →  " .. offer.place,
		offer.name .. "   ·   " .. offer.fare .. "g   ·   " .. (offer == city and "Inside Ironforge" or "Walk from Kharanos"),
		"On a real ride, confirming pings the Warlock. They may spend a Soul Shard right away.",
		"Confirm pickup", "Cancel", p.slow and "Untimed practice   ·   Live reviews last 30s" or "30s left to review")
end
local function summon(p)
	local o = p.offer
	p.landed = nil
	lesson(p, "summon", 5, "Check the summon", "Summoner   ·   " .. o.name .. "\nDestination   ·   " .. o.place,
		"Helpers ready 2/2   ·   Summon sent",
		"Compare the name and landing with your request. If either looks wrong, decline and ask the driver.",
		"Accept summon", "Decline", "Booked   ·   " .. o.name .. "   ·   " .. o.place .. "   ·   " .. o.fare .. "g")
end
local function tick(p)
	if p.stage == "review" then
		local elapsed = GetTime() - p.start
		if not p.unlocked and elapsed >= 0.65 then
			p.unlocked = true
			f.simulate:SetActive(true)
		end
		if not p.slow then
			local left = math.ceil(30 - elapsed)
			if left <= 0 then return offers(p, "Review expired. No request went out. Choose an offer to try again.") end
			if left ~= p.left then
				p.left = left
				f.hint:SetText(left .. "s left to review")
			end
		end
	elseif p.stage == "summon" and not p.landed and GetTime() - p.start >= 0.35 then
		p.landed = true
		f.simulate:SetActive(true)
		f.alternate:SetActive(true)
	elseif p.stage == "flight" and not p.paused then
		local elapsed = GetTime() - p.start
		if elapsed >= 6 then return summon(p) end
		if elapsed >= p.nextFrame then
			p.nextFrame = elapsed + 1 / 30
			fly(p, elapsed)
		end
	end
end

local function checkFare(p)
	local o, raw = p.offer, f.gold:Text()
	if not raw:match("^%d+$") or tonumber(raw) ~= o.fare then
		f.warning:SetText("Agreed fare is " .. o.fare .. "g. Type " .. o.fare .. " in the gold field, then check again.")
		f.gold.edit:SetFocus()
		f.gold.edit:HighlightText()
		return
	end
	f.gold.edit:ClearFocus()
	f.gold:SetText("")
	lesson(p, "done", 6, "Practice complete", "Landed in " .. o.place .. " with " .. o.name .. ".\n" ..
		(o == city and "You made it to your group." or "You saved 1g. Walk into Ironforge."),
		"Sample fare " .. o.fare .. "g   ·   Real gold spent 0g",
		"Only Confirm pickup sent the simulated request. No players were contacted.",
		"Try again", nil, "In WoW, both players must accept the trade.")
end

local function act(primary)
	local p = mock()
	if not p then return end
	local o, stage = p.offer, p.stage
	-- A click on Skip or Pause must not carry through into Accept or Decline.
	if stage == "summon" and not p.landed then
		tick(p)
		if not p.landed then return end
	end
	if stage == "offers" then
		p.unlocked = nil
		review(p, primary and city or village)
	elseif stage == "review" then
		tick(p) -- Check the deadline even if the last redraw was late.
		if p.stage ~= stage then return end
		if not primary then return offers(p, "Cancelled. No request sent. Choose a different landing or try the same one.") end
		if not p.unlocked then return end
		p.sent = true
		lesson(p, "invite", 3, "Request sent", o.name .. " received one practice request.\nThey've invited you to a group.",
			o.name .. "   ·   " .. o.place .. "   ·   " .. o.fare .. "g",
			"Check who invited you. In WoW you only need this step if you aren't already grouped.",
			"Accept invite", "Decline invite", "Confirm pickup is the click that pings the driver.")
	elseif (stage == "invite" or stage == "summon") and not primary then
		lesson(p, "declined", stage == "invite" and 3 or 5, stage == "invite" and "Invite declined" or "Summon declined",
			"You stayed in Stormwind.", "The earlier request still counts.",
			"In WoW, check with the Warlock before asking again. They may already have spent a shard.",
			"Try again", nil, "No players contacted. No gold spent.")
	elseif stage == "invite" then
		lesson(p, "flight", 4, "Driver on the way", "You're in Stormwind. " .. o.name .. " is flying to the summoning point.",
			"", "Wait for the Warlock and two helpers. This flight and timer are simulated.",
			"Skip flight", "Pause flight")
		p.nextFrame, p.second, p.paused = 0, nil, nil
		tick(p)
	elseif stage == "flight" then
		if primary then return summon(p) end
		if p.paused then
			p.start = p.start + GetTime() - p.paused
			p.paused = nil
		else
			p.paused = GetTime()
		end
		label(f.alternate, p.paused and "Resume flight" or "Pause flight", "Pause or resume the sample flight.")
	elseif stage == "summon" then
		lesson(p, "trade", 6, "Enter the fare", "You landed in " .. o.place .. ". Check who you're trading with.",
			"Trade with " .. o.name .. "   ·   Fare due " .. o.fare .. "g",
			"Type the amount yourself. On a real ride you both need to accept the trade.",
			"Check practice trade", "Clear amount")
	elseif stage == "trade" then
		if primary then return checkFare(p) end
		f.gold:SetText("")
		f.gold.edit:SetFocus()
	elseif stage == "done" or stage == "declined" then
		offers(p)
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
	f.simulate = button(20, 276, 348, "Summon me", "primary", function() act(true) end)
	f.alternate = button(20, 320, 348, "Cancel", "dark", function() act(false) end)
	f.cancel = button(20, 273, 138, "Cancel", "dark", Mod.Close)
	f.cancel:ClearAllPoints()
	f.cancel:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 20, 19)
	f.restart = button(166, 364, 202, "Restart", "ghost", function()
		local p = mock()
		if p then offers(p) end
	end)
	T.Tip(f.restart, "Restart", "Return to the offers and clear this practice ride.")
	f.pace = button(20, 232, 348, "30s review", "ghost", function()
		local p = mock()
		if p and p.stage == "offers" then
			p.slow = not p.slow
			offers(p)
		end
	end)
	f.hint = text(239, "sub", "accent")
	f.gold = T.Field(panel, 348, 36, { placeholder = "Gold to offer", max = 6 })
	f.gold:SetPoint("TOPLEFT", panel, "TOPLEFT", 20, -232)
	T.Tip(f.gold.edit, "Practice gold", "Enter the agreed number of gold pieces. No trade opens.")
	buildFlight(panel)
	f.practice = button(20, 229, 348, "Practice instead", "ghost", function() Mod.Practice() end)
	T.Tip(f.practice, "Practice instead", "Discard this review and rehearse the whole trip with fictional drivers.")
	Kit.safeScript(f, "OnUpdate", function()
		local p = pending
		if not p then return end
		if p.kind == "practice" then return tick(p) end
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
	local height = demo and 419 or 328
	f:SetHeight(height)
	f:SetScale(math.min(1, (UIParent:GetWidth() - 16) / 388, (UIParent:GetHeight() - 16) / height))
	f:ClearAllPoints()
	f:SetPoint("CENTER", UI.IsShown() and ui.win or UIParent, "CENTER")
	f.hint:SetShown(demo)
	if demo then
		T.Tip(f.cancel, "Close practice", "Leave this simulation without contacting anyone.")
		offers(p)
	else
		f.status:SetText("REVIEW   /   Nothing sent   ·   30s left")
		f.title:SetText("Ready for pickup?")
		f.route:SetText(route)
		f.driver:SetText(driver)
		f.warning:SetText(warning)
		f.cancel:SetWidth(138)
		f.cancel:SetLabel("Cancel")
		T.Tip(f.cancel, "Cancel", "Leave the review without sending a request.")
		f.simulate:Hide()
		f.alternate:Hide()
		f.restart:Hide()
		f.pace:Hide()
		f.flight:Hide()
		f.gold:Hide()
	end
	f.live:SetShown(p.kind == "request")
	f.heard:SetShown(p.kind == "heard")
	f.raid:SetShown(p.kind == "raid")
	f.practice:SetShown(not demo)
	if p.kind == "request" then UI.Slot("request", f.live, { key = p.key, price = p.price, place = p.dest, house = p.house }) end
	f:Show()
	UI.SyncSecure()
	return true
end

function Mod.Practice()
	Mod.Close()
	return present({ kind = "practice" })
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
