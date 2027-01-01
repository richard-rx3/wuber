-- SPDX-License-Identifier: GPL-3.0-only
-- Exercise actual phone controls and secure overlay geometry in a simulated realm.
local path=arg[0]
arg[0]="tests/run.lua"
local H=dofile("tests/harness.lua")
arg[0]=path
local TL=dofile("tools/preview/textlayout.lua")
local E=assert(loadfile("tests/layout/engine.lua"))(H)
E.tag({Wuber=H.ADDONS.Wuber})
H.textMetrics,H.localeFonts=TL,TL.LF

local function check(c)
    local w,ui=c.world,c.W.UI
    assert(#w.errors==0,table.concat(w.errors,"\n"))
    assert(#w.violations==0,table.concat(w.violations,"\n"))
    assert(#w.blocked==0 and #w.invites==0 and #w.summons==0 and w.casts==0 and w.trades==0)
    assert(#w.whispers==0 and #w.macros==0 and #(w.chatPosts or {})==0)
    assert(not c.player.group)
    if not ui.Visible() then return end
    local issues,scan=E.check(c,{TL=TL})
    assert(#scan.texts>5)
    -- Protected Request controls intentionally overlay the main window. Verify
    -- the exact sender, coordinates, visible hit area and only that overlap.
    local overlays={}
    if ui.tab=="Board" then
        local state=c.W.Board.State()
        for _,row in ipairs(state.rows) do
            local b=assert(ui.controls["row"..row.slot])
            assert(c:topAt(b)==b and b:IsVisible() and not b:IsProtected())
        end
        for i=2,4 do assert(not ui.controls["request"..i],"Only one Request belongs on this page") end
        local row,b=state.pick,ui.controls.request1
        if b then
            assert(row and c:topAt(b)==b and b:IsVisible())
            assert(b.sub:GetText():find(", about "..row.eta.." min",1,true),"Request must keep the wait")
            if state.draft then assert(not b:IsProtected())
            else
                assert(b:GetParent()==c.env.UIParent and b:IsProtected())
                assert(b:GetAttribute("macrotext1")=="/w "..row.name.." "..c.W.Services.Line(row.place))
                local r,root,scale=H.rect(b),H.rect(ui.frame),ui.frame:GetScale()
                assert(math.abs(r.l-root.l-112*scale)<.01)
                assert(math.abs(root.b+root.h-r.b-r.h-466*scale)<.01)
                assert(math.abs(r.w-238*scale)<.01 and math.abs(r.h-48*scale)<.01)
                local detail=E.nameOf(b)..(" over the window WuberLocal (boxes meet, %.0f x %.0f)"):format(r.w,r.h)
                overlays[detail]=(overlays[detail] or 0)+1
            end
        end
    end
    for _,item in ipairs(issues) do
        local key=item.what.." "..item.detail
        assert(item.kind=="windows" and (overlays[key] or 0)>0,ui.tab.." "..item.kind.." "..key)
        overlays[key]=overlays[key]-1
    end
    for detail,count in pairs(overlays) do assert(count==0,detail) end
end

local function click(c,id)
    local b=assert(c.W.UI.controls[id],c.W.UI.tab.." missing "..id)
    assert(c:clickOn(b)==b,id)
    c:moveMouse(32,32)
    check(c)
end
local function set(c,text)
    c:type(c.W.UI.controls.boardPlace,text,true)
    check(c)
end
local function visibility(env)
    env.RegisterStateDriver=function(b,key,rule)
        assert(key=="visibility" and rule=="[combat] hide; show")
        b:Show()
    end
    env.UnregisterStateDriver=function(_,key) assert(key=="visibility") end
end

local function run(locale,width,height)
    local w=H.NewWorld({frameStep=.1})
    local function add(name,role)
        return w:addClient(name,{class=role,spot="Ratchet",faction="Horde",shards=10,
            locale=locale,screenW=width,screenH=height,prepare=visibility})
    end
    local r=add("Emil Rider","ROGUE")
    local drivers={}
    for _,name in ipairs({"Mira Water","Shadowfang Spellbound","Ash Ember","Aurora Dawn","Ember Vale"}) do
        drivers[#drivers+1]=add(name,"WARLOCK")
    end
    local B=r.W.Board
    w:advance(4)
    r:slash("/wuber")
    click(r,"tile3")
    click(r,"network")
    assert(not B.State().connected and not B.State().searched)
    assert(r.W.UI.controls.joinBoard)
    click(r,"findLive")
    assert(not B.State().searched and not next(r.prefixes) and #w.addonLog==0)
    -- A quick click before the first preview tick still repaints after WoW joins.
    click(r,"joinBoard")
    w:advance(1)
    check(r)
    assert(B.State().connected and not r.W.UI.controls.joinBoard and not B.State().searched)
    click(r,"boardStop")
    r:slash("/wuber find Ratchet")
    r:type(r.W.UI.controls.query,"DM",false)
    click(r,"network")
    assert(r.W.UI.tab=="Ride" and not r.W.view.place)
    r:type(r.W.UI.controls.query,"Ratchet",false)
    click(r,"network")
    assert(B.State().place.name=="Ratchet" and #w.addonLog==0)
    click(r,"boardStop")
    click(r,"Drive")
    click(r,"runDuty")
    assert(not B.State().ready.eligible)
    click(r,"confirmReady")
    assert(not B.State().confirmed)
    click(r,"boardStop")
    for _,c in ipairs(drivers) do c.env.JoinChannelByName("WuberRX3PvE") end
    w:advance(1)
    for i,c in ipairs(drivers) do
        local D=c.W.Board
        c:slash("/wuber")
        click(c,"tile3")
        click(c,"Drive")
        click(c,"runDuty")
        assert(D.State().connected and D.State().ready.eligible)
        if i==1 then
            click(c,"confirmReady")
            assert(D.State().confirmed)
            set(c,"Barrow Deeps: Winterspring")
            assert(not D.State().confirmed)
            set(c,"Ratchet")
            click(c,"queueMore")
            click(c,"paceMore")
            click(c,"queueLess")
            click(c,"paceLess")
        end
        click(c,"queueMore")
        assert(D.State().queue==1)
        click(c,"confirmReady")
        assert(D.State().confirmed)
        click(c,"online")
        assert(c.W.UI.tab=="Live" and c.W.Services.Listening())
        if i==1 then
            click(c,"editShift")
            click(c,"paceMore")
            click(c,"saveWait")
            assert(c.W.Board.OnDuty() and c.W.Board.State().minutes==3)
        end
    end
    assert(#w.addonLog==0)
    click(r,"Ride")
    click(r,"Drivers")
    click(r,"network")
    assert(not r.W.UI.controls.joinBoard and B.State().place.name=="Ratchet" and not B.State().searched)
    click(r,"findLive")
    w:advance(1.6)
    check(r)
    assert(#B.State().rows==4 and B.State().pages==2 and B.State().found==5 and #w.addonLog==6)
    local first=B.State().pick
    assert(first and first.index==1 and r.W.UI.controls.request1)
    click(r,"mode")
    assert(B.State().draft)
    click(r,"more")
    assert(#B.State().rows==1 and B.State().pick==first)
    click(r,"more")
    click(r,"mode")
    click(r,"row3")
    assert(B.State().pick.index==3)
    click(r,"ignore")
    assert(B.State().pick.index==1 and B.State().found==4 and not r.W.UI.controls.request1)
    w:advance(1)
    check(r)
    assert(r.W.UI.controls.request1)
    click(r,"changeBoard")
    assert(not B.State().searched and not r.W.UI.controls.request1)
    set(r,"SM")
    assert(B.State().place.name=="Scarlet Monastery")
    w:advance(12)
    click(r,"findLive")
    w:advance(11)
    check(r)
    assert(#B.State().rows==0 and #w.addonLog==7)
    click(r,"boardStop")
    assert(not r.W.Services.Route() and r.W.UI.tab=="Home")
    print("Checked live handset and overlays",locale,width,height)
end
run("enUS",1280,720)
run("enUS",390,412)
run("deDE",1024,768)

-- The pick identifies even two drivers with the same shortened first name.
-- A page emptied by Ignore must still fit its heading below the pager.
do
    local w=H.NewWorld({frameStep=.1})
    local r=w:addClient("Emil Rider",{class="ROGUE",spot="Ratchet",faction="Horde",
        screenW=390,screenH=412,prepare=visibility})
    w:advance(4)
    r.env.JoinChannelByName("WuberRX3PvE")
    w:advance(1)
    r:slash("/wuber network Ratchet")
    click(r,"findLive")
    w:advance(.2)
    local first=("W"):rep(16).." "
    local wide,other=first..("M"):rep(16),first..("N"):rep(16)
    local query=assert(w.addonLog[1]).text
    for _,name in ipairs({"Mira Dusk","Ash Ember","Osric Vane",other,wide}) do
        r:fire("CHAT_MSG_ADDON","RX3PV460",query..":9:10","WHISPER",name)
    end
    w:advance(1)
    click(r,"row4")
    assert(#r:findText(other,false,true)==1)
    click(r,"more")
    click(r,"row1")
    assert(#r:findText(wide,false,true)==1 and #r:findText(other,false,true)==0)
    assert(r.W.Board.State().pick.eta==100)
    for _,id in ipairs({"row1","ignore","request1"}) do
        local b=assert(r.W.UI.controls[id])
        assert(r:hoverOn(b)==b)
        check(r)
        r:moveMouse(32,32)
    end
    click(r,"ignore")
    click(r,"more")
    assert(#r:findText("This page is empty")==1 and r.W.Board.State().found==4)
    w:advance(10)
    check(r)
    click(r,"more")
    assert(#r.W.Board.State().rows==4 and r.W.UI.controls.request1)
end
print("PASS live board, driver checks, phone controls, pagination and secure hit areas")
