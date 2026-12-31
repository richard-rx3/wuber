-- SPDX-License-Identifier: GPL-3.0-only
-- Onboarding uses the same realm resolution as the rest of Wuber. Only
-- an explicit server type click can turn a hint into a saved manual choice.
local T = ...

local function click(w, r, b)
	T.ok(b and b:IsVisible(), "visible control")
	local p = T.H.rect(b)
	r:clickAt(p.l + p.w / 2, p.b + p.h / 2)
	w:advance(0.45)
end

local function login(realm, id, region, saved)
	local w = T.newWorld()
	local r = T.rider(w, T.TESTCHAR, { simple = true, frontDoor = false, class = "ROGUE", noPopups = true,
		realm = realm, faction = "Alliance", saved = saved, prepare = function(env, client)
			client.testBuild = true
			local guid = env.UnitGUID
			env.UnitGUID = function(unit)
				if unit == "player" then return "Player-" .. id .. "-00000001" end
				return guid(unit)
			end
			env.GetCurrentRegion = type(region) == "function" and region or function() return region end
		end })
	w:advance(12)
	return w, r, r.W, r.env.WuberRX3Welcome
end

local function toWorld(w, r, f)
	T.ok(f and f:IsVisible(), "setup open")
	T.eq(f.page, 1, "size first")
	for i = 1, 3 do click(w, r, f.next) end
	T.eq(f.page, 4, "region step")
	T.ok(f.world and f.world:IsVisible(), "realm summary")
end

for _, item in ipairs({
	{ "CAMWOW US2 Realm 1 Normal", "US", "Normal (PvE)" },
	{ "CAMWOW EU1 Realm 2 PvP", "EU", "PvP" },
	{ "CAMWOWUS5Realm5RP", "US", "RP" },
	{ "CAMWOW EU1 Realm 1 Roleplay PvP", "EU", "RP-PvP" },
	{ "CAMWOW US3 Realm 22 HC", "US", "Hardcore" },
}) do
	T.test("RX3 names and locks the game realm " .. item[1], function()
		local w, r, W, f = login(item[1], 6939, 3)
		toWorld(w, r, f)
		T.eq(f.world:GetText(), item[2] .. " · " .. item[3] .. " · Alliance", "friendly game name")
		T.ok(f.source:GetText():find("WoW", 1, true), "identified game source")
		T.ok(not f.US:IsVisible() and not f.PvE:IsVisible(), "no manual override of a named realm")
		click(w, r, f.next)
		T.ok(not W.RulesetChosen(), "next did not create a choice")
		T.clean(w)
	end)
end

T.test("RX3 recognises a server by ID and lets the player correct it", function()
	local w, r, W, f = login("", 6794, 3)
	toWorld(w, r, f)
	T.eq(f.world:GetText(), "US · Normal (PvE) · Alliance", "known server before region fallback")
	T.ok(f.source:GetText():find("server ID", 1, true), "source shown")
	T.ok(not W.RulesetChosen(), "not a manual choice")
	click(w, r, f.EU)
	T.eq(W.Ruleset(), "US-PvE", "region alone does not save a new ruleset")
	click(w, r, f.RPPvP)
	T.eq(W.Ruleset(), "EU-RPPvP", "manual correction")
	T.eq(f.world:GetText(), "EU · RP-PvP · Alliance", "corrected world shown")
	T.eq(W.RulesetSource(), "chosen", "explicit tap")
	r.realm = "CAMWOW US1 Realm 1 PvP"
	click(w, r, f.PvE)
	T.eq(W.Ruleset(), "US-PvP", "late game answer wins")
	T.ok(not f.PvE:IsVisible(), "late game detection locks picker")
	T.ok(not W.RulesetChosen(), "no override was saved")
	T.clean(w)
end)

T.test("RX3 identifies a client region without guessing PvE or PvP", function()
	local w, r, W, f = login("", 9556, 1)
	toWorld(w, r, f)
	T.eq(f.world:GetText(), "US · Type unknown · Alliance")
	T.eq(W.Ruleset(), nil, "no invented ruleset")
	click(w, r, f.PvP)
	T.eq(W.Ruleset(), "US-PvP", "region plus explicit type")
	T.clean(w)
end)

T.test("RX3 peer suggestions stay unconfirmed through Next and save only on a type click", function()
	local w, r, W, f = login("", 9556, 3)
	W.db.serverRulesetHeard = { [9556] = "US-PvP" }
	toWorld(w, r, f)
	T.eq(f.world:GetText(), "US · PvP · Alliance")
	T.ok(f.source:GetText():find("Suggested", 1, true), "suggestion is labelled")
	click(w, r, f.next)
	T.eq(W.RulesetSure(), nil, "not confirmed by Next")
	click(w, r, f.back)
	click(w, r, f.PvP)
	T.eq(W.RulesetSure(), "US-PvP", "confirmation")
	T.clean(w)
end)

T.test("RX3 handles an absent, unsupported or failing region API without defaulting to EU", function()
	local w, r, W, f = login("", 9556, 110)
	toWorld(w, r, f)
	r.api.GetCurrentRegion = nil -- remove the harness fallback too
	for _, fn in ipairs({ function() error("unavailable") end, false, function() return 110 end }) do
		r.env.GetCurrentRegion = fn or nil
		click(w, r, f.PvE)
		T.eq(W.Ruleset(), nil, "must pick region")
		T.eq(f.world:GetText(), "Region unknown · Type unknown · Alliance", "unknown region")
	end
	click(w, r, f.US)
	click(w, r, f.PvE)
	T.eq(W.Ruleset(), "US-PvE", "normal maps to PvE")
	click(w, r, f.skip)
	T.clean(w)
end)

T.test("RX3 Settings leaves unknown regions blank and requires an explicit choice", function()
	local w, r, W, f = login("", 9556, 110)
	click(w, r, f.skip)
	W.UI.OpenSettings("window")
	w:advance(0.5)
	local controls = W.UI.settings.controls
	local function pick(b) r:scrollIntoView(b) r:clickOn(b) w:advance(0.35) end
	pick(controls.realmTypeBtn)
	T.eq(controls.realmTypeRegion.value, nil, "neither region selected")
	pick(controls.realmTypeTypes.PvP)
	T.eq(W.Ruleset(), nil, "cannot silently default to EU")
	pick(controls.realmTypeRegion.buttonsByVal.US)
	pick(controls.realmTypeTypes.PvP)
	T.eq(W.Ruleset(), "US-PvP")
	T.clean(w)
end)

T.test("RX3 4.2.6 users keep their settings and see updated setup once", function()
	local w, r, W, f = login("", 9556, 1, { Wuber = { rx3WelcomeDone = true, scale = 0.84, scaleV = 2 } })
	toWorld(w, r, f)
	T.eq(W.db.scale, 0.84, "established size")
	click(w, r, f.skip)
	T.ok(not W.UI.RX3Welcome.Due(), "dismissed")
	local saved = w:logout(r)
	T.clean(w)
	local w2, _, W2 = login("", 9556, 1, saved)
	T.ok(not W2.UI.IsShown() and not W2.UI.RX3Welcome.Due(), "no second interruption")
	T.clean(w2)
end)
