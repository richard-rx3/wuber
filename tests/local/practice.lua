-- SPDX-License-Identifier: GPL-3.0-only
-- Run from this repository's root with Lua 5.1: lua5.1 tests/local/practice.lua
-- Exercise the actual lesson with the repo's offline widget and timer simulator.
local path = arg[0]
arg[0] = "tests/run.lua"
local H = dofile("tests/harness.lua")
dofile("tests/local/helpers.lua")(H)
arg[0] = path
local TL = dofile("tools/preview/textlayout.lua")
local E = assert(loadfile("tests/layout/engine.lua"))(H)
local tag = E.tag({ Wuber = H.ADDONS.Wuber })
-- Isolate the lesson itself. The synthetic bootstrap has no gameplay methods.
H.memFiles[H.ADDONS.Wuber .. "/Wuber.toc"] = "## Interface: 16001\nCore\\Registry.lua\nTheme\\Tokens.lua\nRX3\\Studio.lua\nRX3\\Motion.lua\nRX3\\Phone.lua\nRX3\\PickupData.lua\nRX3\\PickupScene.lua\nRX3\\Practice.lua\n"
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
    W.palette = W.Studio.Palette(W.Studio.Preset(still and 10 or 1))
    local returned
    W.Show = function(page) returned = page end
    assert(W.Practice.Open())
    local f = c.env.WuberPractice
    assert(f:GetWidth()==376 and f:GetHeight()==657, "Practice must fit the 4.2.6 phone")
    assert(f.phone.mode:GetText()=="SIM" and f.phone.timer and f.phone.home:IsVisible())
    local function clean()
        assert(#w.errors == 0, table.concat(w.errors, "\n"))
        assert(#w.violations == 0, table.concat(w.violations, "\n"))
        assert(#w.addonLog == 0 and #w.whispers == 0 and #w.invites == 0 and #w.macros == 0)
        assert(w.casts == 0 and #w.summons == 0 and (w.tradeOpens or 0) == 0 and w.trades == 0)
        assert(c.player.money == 34567)
        for asset in pairs(w.missingFiles) do error("Missing asset " .. asset) end
        if still then assert(not f:GetScript("OnUpdate"), "Motion active in reduced mode") end
    end
    local function stage(title,wait)
        w:advance(wait or .8)
        clean()
        local actual=f.title:GetText()
        assert(W.Practice.IsShown() and actual==L(title),title.." expected, got "..tostring(actual))
        assert(f.status:GetText():find(L("PRACTICE"),1,true))
        local flight=f.stage=="flight" or f.stage=="warp"
        assert(f.flight:IsVisible()==flight)
        if flight then
            assert(f.flight.scene.map:IsVisible())
            assert(f.flight.scene.map:GetWidth()==324 and f.flight.scene.map:GetHeight()==211)
            assert(f.flight.scene.drake:IsVisible())
        else
            assert(f.route:IsVisible() and f.driver:IsVisible() and f.warning:IsVisible())
            assert(not f:GetScript("OnUpdate"))
        end
        local issues,scan=E.check(c,{TL=TL})
        assert(#scan.texts>0)
        for _,item in ipairs(issues) do
            error(title.." "..item.kind.." "..item.what.." "..item.detail.." "..tostring(item.key))
        end
    end
    local function click(b,title)
        assert(b:IsEnabled() and c:clickOn(b)==b,"Click missed the original control")
        clean()
        if title then stage(title) end
    end
    local function flight(city)
        click(city and f.simulate or f.alternate)
        assert(not f.simulate:IsEnabled())
        stage("Ready for pickup?")
        assert(f.route:GetText():find(city and "Ironforge" or "Kharanos"))
        click(f.simulate)
        assert(not f.simulate:IsEnabled())
        stage("Request sent")
        assert(f.status:GetText():find(L("1 simulated request"),1,true))
        click(f.simulate)
        assert(f.stage=="flight" and not f.flight.slider:IsVisible())
        assert(f.flight.scene.dest.label:GetText()==(city and "Ironforge" or "Kharanos"))
    end
    local function portal()
        assert(not f.simulate:IsEnabled())
        stage("Driver on the way")
        assert(f.simulate.label:GetText()==L("Check the summon"))
        assert(not f:GetScript("OnUpdate") and f.flight.scene.fx:IsVisible())
        click(f.simulate)
        assert(not f.simulate:IsEnabled() and not f.alternate:IsEnabled())
        stage("Check the summon")
    end
    local function fare(city)
        click(f.simulate)
        if not still then stage("Summoning to "..(city and "Ironforge" or "Kharanos"),.75) end
        stage("Enter the fare",1.8)
        assert(f.gold.edit:GetText()=="" and f.gold.edit:HasFocus())
    end
    stage("Choose a landing")
    assert(f.pace:IsVisible() and f.simulate.label:GetText():find("Ironforge"))
    assert(f.alternate.label:GetText():find("Kharanos"))
    click(f.simulate,"Ready for pickup?")
    if not locale then
        c.env.UIParent:Hide()
        w:advance(31)
        c.env.UIParent:Show()
        stage("Ready for pickup?")
    end
    stage("Choose a landing",31)
    assert(f.status:GetText():find(L("0 requests"),1,true))
    click(f.pace)
    click(f.alternate,"Ready for pickup?")
    stage("Ready for pickup?",31)
    click(f.alternate,"Choose a landing")
    click(f.pace)
    click(f.simulate,"Ready for pickup?")
    click(f.simulate,"Request sent")
    click(f.alternate,"Invite declined")
    assert(f.status:GetText():find(L("1 simulated request"),1,true))
    click(f.simulate,"Choose a landing")
    flight(false)
    if still then
        assert(not f.alternate:IsEnabled())
        click(f.simulate,"Driver on the way")
        click(f.alternate,"Driver on the way")
        for _,value in ipairs({"10s","0/2","1/2","2/2"}) do
            click(f.simulate,"Driver on the way")
            assert(f.flight.caption:GetText():find(value,1,true))
        end
        click(f.simulate)
    else
        stage("Driver on the way",1.1)
        local x=H.rect(f.flight.scene.drake).l
        if not locale then
            c.env.UIParent:Hide()
            w:advance(8)
            c.env.UIParent:Show()
            assert(H.rect(f.flight.scene.drake).l==x)
        end
        click(f.alternate)
        assert(not f:GetScript("OnUpdate"))
        stage("Driver on the way",4)
        assert(H.rect(f.flight.scene.drake).l==x)
        click(f.alternate)
        stage("Driver on the way",19.2)
        assert(f.flight.caption:GetText():find("0/2"))
        stage("Driver on the way",.9)
        assert(f.flight.caption:GetText():find("1/2"))
        stage("Driver on the way",1)
        assert(f.flight.caption:GetText():find("2/2"))
        w:advance(2.05)
        assert(f.flight.caption:GetText():find("Portal open"))
    end
    portal()
    click(f.alternate,"Summon declined")
    assert(f.route:GetText():find("Stormwind"))
    click(f.simulate,"Choose a landing")
    local function skip()
        if still then for i=1,4 do click(f.simulate) end end
        click(f.simulate)
        portal()
    end
    for _,city in ipairs({true,false}) do
        flight(city)
        skip()
        fare(city)
        for _,bad in ipairs({"","0","-2","1.99","100","2g",city and "1" or "2"}) do
            c:type(f.gold.edit,bad,false)
            click(f.simulate)
            assert(f.stage=="trade")
        end
        stage("Enter the fare")
        click(f.alternate)
        assert(f.gold.edit:GetText()=="")
        c:type(f.gold.edit,city and "2" or "1",true)
        stage("Practice complete")
        assert(f.route:GetText():find(city and "Ironforge" or "Kharanos"))
        assert(not f.gold.edit:HasFocus() and f.gold.edit:GetText()=="")
        click(f.simulate,"Choose a landing")
    end
    flight(true)
    click(f.restart,"Choose a landing")
    click(f.alternate,"Ready for pickup?")
    assert(W.Practice.Open("watch"))
    if still then
        stage("Driver on the way",31)
        assert(f.flight.caption:GetText():find("20s"))
    else
        assert(f.flight.slider:IsVisible())
        f.flight.slider:SetValue(22)
        stage("Helpers ready 2/2")
        assert(not f:GetScript("OnUpdate"))
        f.flight.slider:SetValue(24)
        stage("Portal open")
        f.flight.slider:SetValue(10)
        stage("Ember   ·   10s")
        click(f.alternate)
        stage("Portal open",6.8)
        assert(not f:GetScript("OnUpdate"))
        click(f.alternate)
        assert(f:GetScript("OnUpdate"))
        click(f.simulate)
        assert(not f:GetScript("OnUpdate"))
    end
    assert(c:pressEscape() and not W.Practice.IsShown() and not returned)
    assert(not f:GetScript("OnUpdate"))
    if not locale then
        for _,event in ipairs({"CONFIRM_SUMMON","PLAYER_LEAVING_WORLD","PLAYER_REGEN_DISABLED"}) do
            assert(W.Practice.Open("practice"))
            flight(true)
            skip()
            fare(true)
            c:type(f.gold.edit,"2",false)
            c:fire(event)
            assert(not W.Practice.IsShown() and f.gold.edit:GetText()=="" and not f.gold.edit:HasFocus())
        end
    end
    w:enterCombat(c)
    assert(not W.Practice.Open())
    w:leaveCombat(c)
    assert(W.Practice.Open("watch"))
    click(f.cancel)
    assert(not W.Practice.IsShown() and not f:GetScript("OnUpdate") and returned=="Home")
    assert(not f.phone.timer)
    returned = nil
    assert(W.Practice.Open("watch"))
    click(f.phone.home)
    assert(not W.Practice.IsShown() and not f.phone.timer and returned=="Home")
    if not locale and width==1280 then
        -- The original 388px camera lost the flyer near the left edge on the
        -- narrower handset. Visit every animation pose in each phone viewport.
        for _,size in ipairs({{324,211},{324,188},{314,221}}) do
            local scene=W.PickupScene.New(f,size[1])
            for _,route in ipairs({"iron","khar"}) do
                for i=0,240 do
                    local t=i/10
                    if size[2]==211 then
                        W.PickupScene.Flight(scene,route,"Ember",t,size[2],false)
                    else
                        local town=route=="iron" and "Ironforge" or "Kharanos"
                        W.PickupScene.Booking(scene,town,"Ember",t,size[2],false)
                    end
                    assert(scene.drake:IsShown(),"Missing drake on "..route.." at "..t)
                    local uv={scene.drake:GetTexCoord()}
                    local frame=W.PickupData[route].drake[i+1]
                    for j=1,4 do
                        assert(math.abs(uv[j]-frame[j+5])<.0001,"Cropped drake on "..route.." at "..t)
                    end
                    local x0,x1,y0,y1=scene.land:GetTexCoord()
                    assert(x0>=-.0001 and x1<=1.0001 and y0>=-.0001 and y1<=1.0001)
                end
            end
        end
    end
    clean()
    print("PASS   Handset practice screens, inline flight, fare, layout and isolation",width,height,scale,still,locale or "no labels")
end
run(1280, 720, 1, false)
run(1024, 768, 1.2, true)
run(390, 412, 1.2, false)
H.memFiles[H.ADDONS.Wuber .. "/Wuber.toc"] = "## Interface: 16001\nCore\\Registry.lua\nTheme\\Tokens.lua\nRX3\\Labels.lua\nRX3\\Studio.lua\nRX3\\Motion.lua\nRX3\\Phone.lua\nRX3\\PickupData.lua\nRX3\\PickupScene.lua\nRX3\\Practice.lua\n"
for _, locale in ipairs(TL.LF.LOCALES) do run(1280, 720, 1, false, locale) end
tag()
