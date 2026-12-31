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
H.memFiles[H.ADDONS.Wuber .. "/Wuber.toc"] = "## Interface: 16001\nCore\\Registry.lua\nTheme\\Tokens.lua\nRX3\\PickupData.lua\nRX3\\PickupScene.lua\nRX3\\Practice.lua\n"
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
        fit(82, 12, "Ride|Drive|Drivers|Trips|Studio")
        fit(100, 12, "Practice")
        fit(122, 12, "Map|Search|Next|Previous|Favourites|Save|Remove|Add trip|Clear|Cancel|Confirm|My location|Book|Busy|Water|Food|Summon|Options|Review|Start|Back|Close|Accept|Skip|Help|Save theme|Apply|Import|Export")
        fit(435, 24, "Choose a destination|Simulated drivers|Trip history|Driver checklist|Theme Studio")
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
        assert(#w.addonLog == 0 and #w.whispers == 0 and #w.invites == 0 and #w.macros == 0)
        assert(w.casts == 0 and #w.summons == 0 and (w.tradeOpens or 0) == 0 and w.trades == 0)
        assert(c.player.money == 34567)
        for asset in pairs(w.missingFiles) do error("Missing asset " .. asset) end
        if still then assert(not f:GetScript("OnUpdate"), "Motion active in reduced mode") end
    end
    local function stage(name,wait)
        w:advance(wait or .8)
        clean()
        assert(W.Practice.IsShown() and f.stage==name, name .. " expected, got " .. tostring(f.stage))
        local issues,scan=E.check(c,{TL=TL})
        assert(#scan.texts>0)
        for _,item in ipairs(issues) do
            error(name.." "..item.kind.." "..item.what.." "..item.detail.." "..tostring(item.key))
        end
    end
    local function click(id,name)
        local b=assert(f.controls[id], f.stage.." missing "..id)
        assert(b:IsEnabled() and c:clickOn(b)==b,"Could not click "..id)
        clean()
        if name then stage(name) end
    end
    local function protected(id)
        local b=assert(f.controls[id])
        assert(not b:IsEnabled(),id.." lacks the double-click guard")
    end
    local function flight(city)
        click(city)
        protected("confirm")
        stage("review")
        click("confirm")
        protected("join")
        stage("invite")
        assert(f.counter:GetText()==L("1 simulated request"))
        click("join")
        assert(f.stage=="fly")
    end
    local function compare()
        click("check")
        protected("accept")
        protected("nosummon")
        stage("summon")
    end
    local function fare()
        click("accept")
        if not still then stage("warp",.75) end
        stage("pay",1.75)
        assert(f.gold.edit:GetText()=="")
    end
    stage("home")
    if still then click("large","home") end
    click("live","live")
    assert(not f.scene.drake:IsShown() and not f.scene.dots[1]:IsShown())
    click("stale","live")
    assert(f.head:GetText()=="Waiting for update")
    click("leave","home")
    click("practice","offers")
    click("iron","review")
    if not locale then
        c.env.UIParent:Hide()
        w:advance(31)
        c.env.UIParent:Show()
        stage("review")
    end
    click("timer","review")
    stage("review",31)
    click("timer","review")
    stage("offers",31)
    assert(f.counter:GetText()=="0 simulated requests")
    click("khar","review")
    click("cancel","offers")
    click("iron","review")
    click("confirm","invite")
    click("noinvite","noinvite")
    assert(f.counter:GetText()==L("1 simulated request"))
    click("again","offers")
    flight("khar")
    if still then
        for _,value in ipairs({"10s","0/2","1/2","2/2","2/2"}) do
            click("next","fly")
            assert(f.eta:GetText()==value)
        end
    else
        stage("fly",1.1)
        if not locale then
            local x=f.scene.x
            c.env.UIParent:Hide()
            w:advance(8)
            c.env.UIParent:Show()
            assert(f.scene.x==x)
        end
        click("toggle")
        local frozen=f.scene.x
        assert(not f:GetScript("OnUpdate"))
        stage("fly",4)
        assert(f.scene.x==frozen)
        click("toggle")
        stage("fly",19.20)
        assert(f.eta:GetText()=="0/2",f.eta:GetText())
        stage("fly",.9)
        assert(f.eta:GetText()=="1/2")
        stage("fly",1)
        assert(f.eta:GetText()=="2/2" and not f.controls.check)
        stage("fly",2.8)
    end
    assert(f.controls.check and not f:GetScript("OnUpdate"))
    compare()
    click("nosummon","nosummon")
    assert(f.scene.you.label:GetText():find("Stormwind"))
    click("again","offers")
    for _,city in ipairs({"iron","khar"}) do
        flight(city)
        click("skip")
        protected("check")
        stage("fly")
        compare()
        fare()
        for _,bad in ipairs({"","0","-2","1.99","100","2g",city=="iron" and "1" or "2"}) do
            c:type(f.gold.edit,bad,false)
            click("paid")
            assert(f.stage=="pay")
        end
        stage("pay")
        click("clear")
        assert(f.gold.edit:GetText()=="")
        c:type(f.gold.edit,city=="iron" and "2" or "1",true)
        stage("done")
        assert(f.head:GetText():find(city=="iron" and "Ironforge" or "Kharanos"))
        assert(not f.gold.edit:HasFocus() and f.gold.edit:GetText()=="")
        click("again","offers")
    end
    flight("iron")
    click("restart","offers")
    assert(not f:GetScript("OnUpdate"))
    click("khar","review")
    click("leave","home")
    stage("home",31)
    click("watch","fly")
    if still then
        click("next","fly")
        click("back","fly")
        assert(f.eta:GetText()=="20s")
        click("skip","fly")
        click("back","fly")
        assert(not f.controls.check)
    else
        f.slider:SetValue(22)
        stage("fly")
        assert(f.eta:GetText()=="2/2" and not f:GetScript("OnUpdate"))
        f.slider:SetValue(24)
        stage("fly")
        assert(f.controls.check)
        f.slider:SetValue(10)
        stage("fly")
        assert(not f.controls.check and f.eta:GetText()=="10s")
        click("fast")
        stage("fly",6.8)
        assert(f.controls.check and not f:GetScript("OnUpdate"))
        click("replay","fly")
        assert(f.eta:GetText()=="20s")
    end
    assert(c:pressEscape() and not W.Practice.IsShown() and not returned)
    assert(not f:GetScript("OnUpdate"))
    if not locale then
        for _,event in ipairs({"CONFIRM_SUMMON","PLAYER_LEAVING_WORLD","PLAYER_REGEN_DISABLED"}) do
            assert(W.Practice.Open("practice"))
            flight("iron")
            click("skip","fly")
            compare()
            fare()
            c:type(f.gold.edit,"2",false)
            c:fire(event)
            assert(not W.Practice.IsShown() and f.gold.edit:GetText()=="" and not f.gold.edit:HasFocus())
        end
    end
    w:enterCombat(c)
    assert(not W.Practice.Open())
    w:leaveCombat(c)
    assert(W.Practice.Open("watch"))
    click("leave","home")
    click("leave")
    assert(not W.Practice.IsShown() and returned=="Ride")
    clean()
    print("PASS   Pickup choices, timeline, controls, fare, layout and isolation",width,height,scale,still,locale or "no labels")
end
run(1280, 720, 1, false)
run(1024, 768, 1.2, true)
run(390, 412, 1.2, false)
H.memFiles[H.ADDONS.Wuber .. "/Wuber.toc"] = "## Interface: 16001\nCore\\Registry.lua\nTheme\\Tokens.lua\nRX3\\Labels.lua\nRX3\\PickupData.lua\nRX3\\PickupScene.lua\nRX3\\Practice.lua\n"
for _, locale in ipairs(TL.LF.LOCALES) do run(1280, 720, 1, false, locale) end
tag()
