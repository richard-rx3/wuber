-- SPDX-License-Identifier: GPL-3.0-only
-- Test the exact release TOC, measured labels and click targets. Run from the repo root.
local path=arg[0]
arg[0]="tests/run.lua"
local H=dofile("tests/harness.lua")
arg[0]=path
local TL=dofile("tools/preview/textlayout.lua")
local E=assert(loadfile("tests/layout/engine.lua"))(H)
local tag=E.tag({Wuber=H.ADDONS.Wuber})
local failures={}
local function run(locale,width,height)
    H.textMetrics=TL
    H.localeFonts=TL.LF
    local w=H.NewWorld()
    local a,b="Ash Ember","Emil Rider"
    local legacy={autoInvite=true,autoTrade=true,groupShare=true,autoPublic=true,autoReply=true,
        autoAccept=true,watchPublic=true,autoLeave=true,advertOnline=true,vig=true,
        mentioned={["Other Player"]=1},drive=true,price=10000,adChannels="general",
        rx3Local={schema=1,active=true,theme={accent="|c",base="broken"},history={{name="Name"}},keep=false}}
    local function add(name,role)
        return w:addClient(name,{class=role,spot="Ratchet",faction="Horde",locale=locale,
            savedAfterFiles=true,saved={Wuber=name==a and legacy or nil},screenW=width,screenH=height})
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
            local key=locale.." "..client.W.UI.tab.." "..item.kind.." "..item.what.." "..item.detail
            failures[key]=true
        end
    end
    local function click(id,x)
        x=x or driver
        local target=assert(x.W.UI.controls[id],id.." on "..tostring(x.W.UI.tab))
        assert(x:clickOn(target)==target,id)
        check(x)
    end
    local function edit(id,str,enter,x)
        x=x or driver
        x:type(assert(x.W.UI.controls[id],id),str,enter)
        check(x)
    end
    clean()
    assert(not W.UI.Visible() and not W.db.active and not W.Discovery.Current())
    assert(W.db.theme.accent=="A974F5" and #W.journal==0 and legacy.drive)
    driver:slash("/wuber")
    check(driver)
    assert(W.UI.tab=="Home" and W.UI.frame:GetWidth()==376 and W.UI.frame:GetHeight()==657)
    for i=1,4 do assert(W.UI.controls["tile"..i]) end
    click("tile2")
    assert(W.view.place.name=="Scarlet Monastery")
    click("fold")
    assert(W.UI.frame:GetWidth()==736 and W.UI.foldScene.map:IsVisible())
    click("tile3") click("fold")
    assert(W.UI.frame:GetWidth()==376 and not W.UI.foldScene.map:IsVisible())
    click("tile1") click("summon")
    assert(W.Discovery.Current().place.name=="Ironforge")
    click("cancel") click("again")
    click("Ride") click("quiet") click("quietMode") click("dnd") click("dnd")
    click("Eats") click("kind2") click("kind3") click("more") click("less") click("refresh")
    click("Ride") click("tile4") click("Ride") click("Drivers")
    assert(W.UI.tab=="Drivers" and W.UI.controls.book1 and not W.UI.controls.book4)
    click("change")
    assert(W.UI.tab=="Ride")
    click("next") click("prev")
    edit("query","Ratchet",true)
    assert(W.view.place.name=="Ratchet")
    click("star") click("saved") click("route1")
    assert(W.view.place.name=="Ratchet")
    click("use")
    assert(W.UI.tab=="Drivers")
    click("book1")
    assert(W.Discovery.Current().place.name=="Ratchet")
    click("cancel") click("copyRecap") click("again")
    click("Drive") click("kind2") click("more") click("refresh") click("less") click("kind1")
    click("add")
    edit("amount","2.125",false) click("record")
    assert(#W.journal==1 and W.journal[1].copper==21250 and #W.db.history==0)
    click("retain")
    assert(W.db.keep and #W.db.history==1)
    click("clear") click("clear")
    assert(#W.db.history==0)
    click("Studio")
    for i=1,11 do click("next") end
    click("minus") click("plus")
    edit("accent","75E1EB",false)
    click("apply")
    assert(W.db.theme.accent=="75E1EB")
    click("store") click("next") click("load")
    assert(W.db.theme.accent=="75E1EB")
    click("export") click("next") click("import")
    assert(W.db.theme.accent=="75E1EB")
    click("motion") click("icon") click("icon") click("reset")
    click("Ride")
    -- Exercise the widest destination, every simulated outcome and the recap field.
    driver:slash("/wuber drivers Barrow Deeps: Winterspring")
    check(driver)
    click("Ride") click("Drivers")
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
    click("practice")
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
    for _,cmd in ipairs({"ad","driver","trade","auto","vig","crew","join","bounty","settings","eats","ride","map Ratchet","close"}) do
        driver:slash("/wuber "..cmd)
        clean()
    end
    assert(not W.UI.Visible())
    print("Checked UI, journal, discovery, appearance, practice isolation and command handling",locale,width,height)
end
for _,case in ipairs({{"enUS",1280,720},{"enUS",390,412},{"deDE",1024,768},{"frFR",1024,768},
        {"esMX",1024,768},{"esES",1024,768},{"ptBR",1024,768},{"ruRU",1024,768},{"zhCN",1024,768},
        {"zhTW",1024,768},{"koKR",1024,768}}) do run(unpack(case)) end
local n=0
for key in pairs(failures) do n=n+1 print(key) end
assert(n==0,n.." distinct layout problems")
print("PASS all local screens, click targets, measured labels and no outgoing actions")
