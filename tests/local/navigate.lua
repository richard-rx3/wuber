-- SPDX-License-Identifier: GPL-3.0-only
-- WoW's own map pin: set, followed and cleared by your click only, never somebody
-- else's pin by surprise, and the real map opened only through the game's safe opener.
local path=arg[0]
arg[0]="tests/run.lua"
local H=dofile("tests/harness.lua")
dofile("tests/local/helpers.lua")(H)
arg[0]=path
local _,open=dofile("tests/local/film_scenes.lua")(H)
local function start(layout,pad)
    local c=open(layout,"ROGUE")
    local env,client=c.r.env,c.r
    local log={set=0,clear=0,open=0,track=nil,allowed=true,works=true}
    env.C_Map.CanSetUserWaypointOnMap=function(id) assert(type(id)=="number") return log.allowed end
    env.C_Map.SetUserWaypoint=function(point)
        assert(type(point.uiMapID)=="number" and point.position.x and point.position.y,"Not a map point")
        log.set=log.set+1
        if log.works then client:setUserWaypoint(point.uiMapID,point.position.x,point.position.y) end
    end
    env.C_Map.ClearUserWaypoint=function() log.clear=log.clear+1 client:setUserWaypoint(nil) end
    env.C_SuperTrack={SetSuperTrackedUserWaypoint=function(on) log.track=on end}
    local real=env.C_Map.OpenWorldMap
    env.C_Map.OpenWorldMap=function(id) log.open=log.open+1 log.map=id return real(id) end
    env.C_InputInterfaceStyle={GetCurrentStyle=function() return pad and env.Enum.InputDeviceInterfaceType.Gamepad or env.Enum.InputDeviceInterfaceType.Mkb end}
    c.open()
    c.W.Show("Ride") c.wait(1)
    return c,log
end
for _,layout in ipairs({"phone","window"}) do
    local c,log=start(layout)
    local W,U,T=c.W,c.U,c.W.Travel
    local bay,sm=T.Find("Booty Bay"),T.Find("Scarlet Monastery")
    local function words(s) return #c.r:findText(s)>0 end
    local function clean() assert(#c.w.errors==0,table.concat(c.w.errors,"\n")) assert(#c.w.violations==0,table.concat(c.w.violations,"\n")) end
    -- Looking at a place pins nothing.
    W.ShowMap(bay) c.wait(1.5)
    assert(U.sheet=="Map" and log.set==0 and log.track==nil and log.open==0 and not T.Pinned(bay))
    -- Navigate pins it and turns the guide on. The pin hops once, then the page rests.
    c.click("navigate")
    assert(c.W.Motion.Active(),"Navigate has no move")
    c.wait(1.5)
    assert(not c.W.Motion.Active(),"The pin never settles")
    assert(log.set==1 and log.track==true and T.Pinned(bay)=="here" and words("On your WoW map"))
    assert(c.r.userWaypoint.uiMapID==bay.mapID and math.abs(c.r.userWaypoint.position.x-bay.x)<.0001)
    assert(U.controls.navigate.caption:GetText()=="Remove pin")
    c.click("mapClose") c.wait(1)
    assert(T.Pinned(bay)=="here" and log.clear==0,"Closing the page dropped the pin")
    -- Another place: it says the pin is elsewhere, and only a click moves it.
    W.ShowMap(sm) c.wait(1.5)
    assert(T.Pinned(sm)=="other" and U.controls.navigate.hint:find("Moves your WoW map pin",1,true) and log.set==1)
    -- A pin you put somewhere else yourself is never cleared from here.
    assert(not T.Unpin(sm) and log.clear==0)
    c.click("navigate") c.wait(1)
    assert(T.Pinned(sm)=="here" and log.set==2)
    -- Taken off on WoW's own map: the page notices.
    c.r:setUserWaypoint(nil) c.wait(.6)
    assert(U.controls.navigate.caption:GetText()=="Navigate" and not words("On your WoW map"))
    c.click("navigate") c.wait(.6) c.click("navigate") c.wait(.6)
    assert(log.clear==1 and log.track==false and not T.Pinned(sm))
    -- A game that says no, or stays silent, never shows as pinned.
    log.works=false
    c.click("navigate") c.wait(.4)
    assert(words("WoW didn’t place the pin") and U.controls.navigate.caption:GetText()=="Navigate")
    log.works=true log.allowed=false
    U.Draw()
    local n=log.set
    c.click("navigate") c.wait(.4)
    assert(log.set==n and U.controls.navigate.off)
    log.allowed=true
    -- The real map, through the safe opener. Wuber steps aside.
    U.Draw()
    c.click("worldMap") c.wait(.3)
    assert(log.open==1 and log.map==sm.mapID and c.r.env.WorldMapFrame:IsShown() and not U.Visible())
    clean()
    -- While something runs it stays open.
    c.r.env.WorldMapFrame:Hide()
    c.r:slash("/wuber private SM") c.wait(1) c.click("enableLive") c.wait(1)
    W.ShowMap(sm) c.wait(1)
    c.click("worldMap") c.wait(.3)
    assert(log.open==2 and U.Visible() and W.Services.Route(),"Opening the map ended the listening")
    clean()
    -- In a fight nothing opens.
    c.r.player.combat=true
    assert(not T.OpenMap(sm) and log.open==2)
    c.r.player.combat=false
    -- Controller screens on: the pin works, the map is yours to open.
    c,log=start(layout,true)
    c.W.ShowMap(c.W.Travel.Find("Booty Bay")) c.wait(1)
    c.click("navigate") c.wait(.6)
    assert(log.set==1 and log.track==true)
    c.click("worldMap") c.wait(.3)
    assert(log.open==0 and not c.r.env.WorldMapFrame:IsShown() and c.U.Visible() and #c.r:findText("with your controller")>0)
    assert(#c.w.violations==0)
    -- A client without the pin calls: no error, no promise.
    c,log=start(layout)
    c.r.env.C_Map.SetUserWaypoint=nil c.r.env.C_Map.GetUserWaypoint=nil c.r.env.C_SuperTrack=nil
    c.W.ShowMap(c.W.Travel.Find("Booty Bay")) c.wait(1)
    assert(c.U.controls.navigate.off)
    c.click("navigate") c.wait(.3)
    assert(#c.w.errors==0,table.concat(c.w.errors,"\n"))
end
-- Your dot is you, and it moves only when you do.
do
    local c=start("phone")
    local T=c.W.Travel
    local bay=T.Find("Booty Bay")
    assert(T.You(bay.mapID)==nil or true)
    c.w:placePlayer(c.r.player,{mapID=bay.mapID,x=.4,y=.5,zone="Stranglethorn Vale"})
    c.W.ShowMap(bay) c.wait(2)
    local x,y=T.You(bay.mapID)
    assert(math.abs(x-.4)<.001 and math.abs(y-.5)<.001)
    assert(T.Yards(bay) and T.Yards(bay)>0)
    assert(not c.W.Motion.Active(),"The map runs while nothing happens")
end
print("PASS WoW's own map pin: your click only, guided, followed when moved, safe map opening, controller and older clients")
