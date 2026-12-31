-- SPDX-License-Identifier: GPL-3.0-only
-- Run from this repository's root with Lua 5.1: lua5.1 tests/local/practice.lua
-- Exercise the actual lesson with the repo's offline widget and timer simulator.
local path = arg[0]
arg[0] = "tests/run.lua"
local H = dofile("tests/harness.lua")
arg[0] = path
local TL = dofile("tools/preview/textlayout.lua")
local E = assert(loadfile("tests/layout/engine.lua"))(H)
local tag = E.tag({ Wuber = H.ADDONS.Wuber })
-- Isolate the lesson itself. The synthetic bootstrap has no gameplay methods.
H.memFiles[H.ADDONS.Wuber .. "/Wuber.toc"] = "## Interface: 16001\nCore\\Registry.lua\nTheme\\Tokens.lua\nRX3\\Practice.lua\n"
local function run(width, height, scale, still, locale)
    H.textMetrics=TL
    H.localeFonts=TL.LF
    local w = H.NewWorld()
    local c = w:addClient("Local Rider", { class="ROGUE", locale=locale, money=34567, screenW=width, screenH=height })
    local W = c.W
    local L = W.L or function(s) return s end
    assert(L("Unknown label") == "Unknown label")
    if locale and locale ~= "enUS" then assert(L("Practice") ~= "Practice") end
    if locale then
        local font = W.LocaleFont or TL.LF.INTER.bold
        local function fit(max, size, list)
            for key in list:gmatch("[^|]+") do
                local label = L(key)
                assert(not TL.LF.problem(font, label), "Unsupported label in " .. locale .. " " .. label)
                assert(TL.width(font,size,label) <= max, "Oversized label in " .. locale .. " " .. label)
            end
        end
        fit(82, 12, "Ride|Drive|Party|Trips|Studio")
        fit(100, 12, "Practice")
        fit(122, 12, "Map|Search|Next|Previous|Favourites|Save|Remove|Add trip|Clear|Cancel|Confirm|My location|Use route|Water|Food|Summon|Options|New code|Review|Start|Back|Close|Accept|Skip|Help|Save theme|Apply|Import|Export")
        fit(435, 24, "Choose a destination|Private party|Trip history|Driver checklist|Theme Studio")
        fit(274, 11, "Private  /  No addon messages")
    end
    W.Scale = function() return scale end
    W.ReduceMotion = function() return still end
    W.Colors = function() return 0.72, 1, 0.2 end
    local returned
    W.Show = function(page) returned = page end
    assert(W.Practice.Open())
    local f = c.env.WuberPractice
    local function clean()
        assert(#w.errors == 0, table.concat(w.errors, "\n"))
        assert(#w.violations == 0, table.concat(w.violations, "\n"))
        assert(#w.addonLog == 0 and #w.whispers == 0 and #w.invites == 0)
        assert(w.casts == 0 and (w.tradeOpens or 0) == 0 and c.player.money == 34567)
        for asset in pairs(w.missingFiles) do error("Missing asset " .. asset) end
    end
    local function click(b)
        c:clickOn(b)
        clean()
    end
    local function stage(title)
        title = L(title)
        w:advance(0.12)
        clean()
        assert(W.Practice.IsShown() and f.title:GetText() == title, f.title:GetText())
        assert(f.status:GetText():find(L("PRACTICE"), 1, true))
        local issues, scan = E.check(c, { TL=TL })
        local seen = false
        for _, row in ipairs(scan.texts) do
            if row.text == title then seen = true end
        end
        assert(seen, "Missing lesson heading in measured layout " .. title)
        for _, item in ipairs(issues) do
            error(title .. " " .. item.kind .. " " .. item.what .. " " .. item.detail .. " " .. tostring(item.key))
        end
    end
    stage("Choose a landing")
    click(f.simulate)
    stage("Ready for pickup?")
    click(f.simulate)
    stage("Ready for pickup?")
    w:advance(31)
    stage("Choose a landing")
    click(f.pace)
    click(f.alternate)
    w:advance(31)
    stage("Ready for pickup?")
    assert(f.route:GetText():find("Kharanos"))
    click(f.alternate)
    stage("Choose a landing")
    click(f.simulate)
    w:advance(1)
    click(f.simulate)
    stage("Request sent")
    click(f.alternate)
    stage("Invite declined")
    click(f.simulate)
    stage("Choose a landing")
    local function flight(city)
        click(city and f.simulate or f.alternate)
        w:advance(0.8)
        click(f.simulate)
        stage("Request sent")
        assert(f.status:GetText():find(L("1 simulated request"), 1, true))
        click(f.simulate)
        stage("Driver on the way")
    end
    flight(false)
    local left = H.rect(f.flight.body).l
    w:advance(1.2)
    local mid = H.rect(f.flight.body).l
    assert(still and left == mid or not still and mid > left)
    click(f.alternate)
    w:advance(8)
    stage("Driver on the way")
    assert(mid == H.rect(f.flight.body).l)
    click(f.alternate)
    w:advance(3.9)
    assert(f.driver:GetText():find("Helpers ready 1/2"))
    w:advance(1.2)
    stage("Check the summon")
    click(f.alternate)
    stage("Summon declined")
    click(f.simulate)
    for _, city in ipairs({true, false}) do
        flight(city)
        click(f.simulate)
        click(f.simulate)
        stage("Check the summon")
        w:advance(0.5)
        click(f.simulate)
        stage("Enter the fare")
        for _, bad in ipairs({"", "0", "-2", "1.99", "100", "2g", city and "1" or "2"}) do
            c:type(f.gold.edit, bad, false)
            click(f.simulate)
            stage("Enter the fare")
        end
        click(f.alternate)
        assert(f.gold.edit:GetText() == "")
        c:type(f.gold.edit, city and "2" or "1", true)
        stage("Practice complete")
        assert(not f.gold.edit:HasFocus() and f.gold.edit:GetText() == "")
        click(f.simulate)
    end
    flight(true)
    click(f.restart)
    w:advance(8)
    stage("Choose a landing")
    assert(c:pressEscape() and not W.Practice.IsShown() and not returned)
    for _, event in ipairs({"CONFIRM_SUMMON", "PLAYER_LEAVING_WORLD", "PLAYER_REGEN_DISABLED"}) do
        assert(W.Practice.Open())
        flight(true)
        click(f.simulate)
        w:advance(0.5)
        click(f.simulate)
        c:type(f.gold.edit, "2", false)
        c:fire(event)
        assert(not W.Practice.IsShown() and f.gold.edit:GetText() == "" and not f.gold.edit:HasFocus())
    end
    w:enterCombat(c)
    assert(not W.Practice.Open())
    w:leaveCombat(c)
    assert(W.Practice.Open())
    click(f.cancel)
    assert(not W.Practice.IsShown() and returned == "Ride")
    clean()
    print("PASS   Practice choices, flight, controls, fare, layout and isolation", width, height, scale, still, locale or "no labels")
end
run(1280, 720, 1, false)
run(1024, 768, 1.2, true)
run(390, 412, 1.2, false)
H.memFiles[H.ADDONS.Wuber .. "/Wuber.toc"] = "## Interface: 16001\nCore\\Registry.lua\nTheme\\Tokens.lua\nRX3\\Labels.lua\nRX3\\Practice.lua\n"
for _, locale in ipairs(TL.LF.LOCALES) do run(1280, 720, 1, false, locale) end
tag()
