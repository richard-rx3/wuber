-- SPDX-License-Identifier: GPL-3.0-only
-- Test the exact release TOC, measured labels and click targets. Run from the repo root.
local path=arg[0]
arg[0]="tests/run.lua"
local H=dofile("tests/harness.lua")
dofile("tests/local/helpers.lua")(H)
arg[0]=path
local TL=dofile("tools/preview/textlayout.lua")
local E=assert(loadfile("tests/layout/engine.lua"))(H)
local tag=E.tag({Wuber=H.ADDONS.Wuber})
local failures={}
local function run(locale,width,height,layout)
    local square=layout=="window"
    H.textMetrics=TL
    H.localeFonts=TL.LF
    local w=H.NewWorld()
    local a,b="Ash Ember","Emil Rider"
    local legacy={autoInvite=true,autoTrade=true,groupShare=true,autoPublic=true,autoReply=true,
        autoAccept=true,watchPublic=true,autoLeave=true,advertOnline=true,vig=true,
        mentioned={["Other Player"]=1},drive=true,price=10000,adChannels="general",
        rx3Local={schema=1,active=true,theme={accent="|c",base="broken"},history={{name="Name"}},keep=false}}
    local function add(name,role)
        local c=w:addClient(name,{class=role,spot="Ratchet",faction="Horde",locale=locale,
            savedAfterFiles=true,saved={Wuber=name==a and legacy or nil},screenW=width,screenH=height})
        c.W.db.layout=layout
        return c
    end
    local driver,rider=add(a,"WARLOCK"),add(b,"ROGUE")
    local W=driver.W
    local function clean()
        assert(#w.errors==0,table.concat(w.errors,"\n"))
        assert(#w.violations==0,table.concat(w.violations,"\n"))
        assert(#w.addonLog==0 and #w.invites==0 and #w.whispers==0 and #w.macros==0)
        assert(#w.blocked==0 and #w.summons==0 and w.casts==0 and w.trades==0 and (w.tradeOpens or 0)==0)
        for asset in pairs(w.missingFiles) do error("Missing asset "..asset) end
        for _,v in ipairs(w.clients) do assert(not next(v.prefixes) and not next(v.chatFilters) and not v.chatBox) end
    end
    local function check(client)
        clean()
        if not client.W.UI.Visible() then return end
        local issues,scan=E.check(client,{TL=TL})
        local count=0
        for _,row in ipairs(scan.texts) do if row.text~="" then count=count+1 end end
        assert(count>5,"UI was not measured")
        for _,item in ipairs(issues) do
            local key=locale.." "..layout.." "..(client.W.UI.sheet or client.W.UI.tab).." "..item.kind.." "..item.what.." "..item.detail
            failures[key]=true
        end
    end
    local function click(id,x)
        x=x or driver
        local target=assert(x.W.UI.controls[id],id.." on "..tostring(x.W.UI.tab))
        assert(x:clickOn(target)==target,id)
        x:moveMouse(4,4)
        w:advance(.5) -- pages slide for less than this
        check(x)
    end
    local function edit(id,str,enter,x)
        x=x or driver
        x:type(assert(x.W.UI.controls[id],id),str,enter)
        w:advance(.5)
        check(x)
    end
    clean()
    assert(not W.UI.Visible() and not W.db.active and not W.Discovery.Current())
    assert(W.db.theme.accent=="A974F5" and #W.journal==0 and legacy.drive)
    driver:slash("/wuber")
    w:advance(.5) -- new words are measured again once WoW has the font
    check(driver)
    assert(W.UI.tab=="Home" and W.UI.frame:GetWidth()==(square and 510 or 376) and W.UI.frame:GetHeight()==(square and 570 or 657))
    for i=1,3 do assert(W.UI.controls["tile"..i]) end
    click("tile2")
    assert(W.view.place.name=="Scarlet Monastery")
    click("Drivers") click("fold")
    assert(W.UI.frame:GetWidth()==(square and 870 or 736) and W.UI.foldScene.map:IsVisible())
    click("fold")
    assert(W.UI.frame:GetWidth()==(square and 510 or 376) and not W.UI.foldScene.map:IsVisible())
    click("goBack") click("tile1") click(square and "quickRide" or "summon")
    assert(W.Discovery.Current().place.name=="Ironforge")
    click("cancel") click("again")
    assert(W.UI.tab=="Home" and not W.Discovery.Current())
    click("quiet") click("quietMode") click("quietMode") click("dnd") click("dnd") click("imp") click("imp") click("goBack")
    assert(W.UI.tab=="Home" and not W.UI.sheet and not W.db.quiet and not W.db.dnd and W.db.imp)
    click("Eats") click("mage") click("waterMore") click("foodMore") click("foodLess") click("clear") click("foodMore") click("order")
    click("editOrder") click("order") click("finish")
    click("bagopen") click("bagFood") click("bagWater") click("wantMore") click("wantLess") click("refresh")
    click("choose")
    assert(W.UI.tab=="Ride")
    click("goBack")
    assert(W.UI.tab=="Eats" and W.view.eats.page=="bag")
    click("Ride") click("Drivers")
    assert(W.UI.tab=="Drivers" and W.UI.controls.book1 and not W.UI.controls.book4)
    click("change")
    assert(W.UI.tab=="Ride")
    click("next") click("prev")
    edit("query","Ratchet",true)
    assert(W.view.place.name=="Ratchet" and W.UI.tab=="Drivers")
    click("change") click("star") click("saved") click("route1")
    assert(W.view.place.name=="Ratchet" and W.db.favourites.Ratchet)
    click("change") click("star") click("here")
    assert(not W.db.favourites.Ratchet and W.UI.tab=="Drivers")
    edit("destination","Ratchet",true)
    click("book1")
    assert(W.Discovery.Current().place.name=="Ratchet")
    click("cancel") click("copyRecap") click("rideAgain") click("cancel") click("again")
    click("Drive") click("queueMore") click("paceMore") click("queueLess") click("paceLess") click("checklist")
    click("add") click("role2") click("kind2") click("kind1")
    edit("amount","2.125",false) click("record")
    assert(#W.journal==1 and W.journal[1].copper==21250 and #W.db.history==0)
    click("retain")
    assert(W.db.keep and #W.db.history==1)
    click("clear") click("clear")
    assert(#W.db.history==0)
    click("privacy") click("goBack")
    click("Studio")
    for i=1,11 do click("theme"..i) end
    click("cancel")
    assert(W.db.theme.accent=="A974F5")
    click("theme2") click("tryOn") click("apply")
    assert(W.db.theme.accent=="A6FF00" and W.db.layout==(square and "window" or "phone"))
    click("tab-looks") click("scaleLess") click("scaleMore") click("motion") click("motion") click("icon") click("icon") click("imp") click("imp")
    click("tab-colours") click("accent7") click("base2")
    edit("accent","75E1EB",false)
    click("apply")
    assert(W.db.theme.accent=="75E1EB")
    click("tab-slots") click("slot3") click("store") click("tab-themes") click("theme1") click("apply")
    click("tab-slots") click("store") click("load") click("load") click("apply")
    assert(W.db.theme.accent=="75E1EB")
    click("tab-colours") click("export") click("import")
    assert(W.db.theme.accent=="75E1EB")
    click("reset")
    assert(W.db.theme.accent=="A974F5" and W.db.layout==(square and "window" or "phone"))
    if square then click("Ride") else click("goBack") end
    -- Exercise the widest destination, every simulated outcome and the recap field.
    driver:slash("/wuber drivers Barrow Deeps: Winterspring")
    check(driver)
    click("goBack") click("Drive") click("Ride") click("Drivers")
    click("together")
    for i=1,3 do
        click("scenario"..i)
        click("copyPlan")
        assert(W.UI.controls.testPlan:GetText():find("/wuber drivers Barrow Deeps: Winterspring",1,true))
    end
    click("returnDrivers")
    click("book1")
    -- Delayed initial ZONE_CHANGED_NEW_AREA must not cancel a fresh login request.
    local seen={}
    for i=1,12 do
        w:advance(1)
        local state=assert(W.Discovery.Current(),"Booking cleared "..i.."s after login").state
        if not seen[state] then check(driver) seen[state]=true end
    end
    assert(seen.accepted and seen.ready and seen.complete)
    click("copyRecap") click("again")
    rider:slash("/ride discover SM")
    check(rider)
    click("book2",rider)
    click("book3")
    w:advance(15)
    check(rider) check(driver)
    assert(rider.W.Discovery.Current().state=="declined")
    assert(W.Discovery.Current().state=="expired")
    click("copyRecap",rider) click("close",rider)
    click("again") click("book1")
    driver:slash("/wuber practice")
    assert(W.Practice.IsShown() and not W.Discovery.Current())
    w:addBot("Other Player",{spot="Ratchet"})
    w:advance(60)
    w:chatFrom("Other Player","How is Wuber?","SAY")
    w:advance(30)
    clean()
    driver:pressEscape()
    assert(not W.Practice.IsShown())
    driver:slash("/ride find DM")
    assert(not W.view.place)
    click("route1")
    click("help") click("close")
    for _,cmd in ipairs({"ad","driver","trade","auto","vig","crew","join","bounty","settings","eats","bags","layout","layout","ride","map Ratchet","close"}) do
        driver:slash("/wuber "..cmd)
        clean()
    end
    assert(not W.UI.Visible())
    print("Checked UI, journal, discovery, appearance, practice isolation and command handling",locale,width,height,layout)
end
for _,case in ipairs({{"enUS",1280,720},{"enUS",390,412},{"deDE",1024,768},{"frFR",1024,768},
        {"esMX",1024,768},{"esES",1024,768},{"ptBR",1024,768},{"ruRU",1024,768},{"zhCN",1024,768},
        {"zhTW",1024,768},{"koKR",1024,768}}) do
    for _,layout in ipairs({"phone","window"}) do run(case[1],case[2],case[3],layout) end
end
local n=0
for key in pairs(failures) do n=n+1 print(key) end
assert(n==0,n.." distinct layout problems")
print("PASS all local screens, click targets, measured labels and no outgoing actions")
