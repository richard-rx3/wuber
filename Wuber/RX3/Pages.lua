-- SPDX-License-Identifier: GPL-3.0-only
-- Module: RX3.Pages
-- What the pages share (the chosen place, typed words, session clean-up), the
-- simulated drivers and their practice ride, and the older forms: add a trip,
-- test together, privacy. The other pages are in Ride, Drive, Extras and Looks.
local _, W = ...
local U, T, D, S = W.UI, W.Travel, W.Discovery, W.Studio
local K, M, Art = W.Kit, W.Motion, W.Art
local A={page=1,kind="summon",stacks=1,role="Ride",amount="0",slot=1,log=1,eats={page="eats",water=1,food=0}}
W.view=A
local pages=W.Module("RX3.Pages", {"RX3.Interface","RX3.Art","RX3.Local","RX3.Travel","RX3.Discovery","RX3.Studio","RX3.PickupScene"})
W.Pages=pages
local draw, tell=U.Draw,U.Message
local words,btn,pic,card=K.Text,K.Btn,K.Pic,K.Card
local WHITE={1,1,1}
local BOLD,BOLDC,HEAD,HEADC,CENTRE,RIGHT={b=true},{b=true,al="c"},{d=true},{d=true,al="c"},{al="c"},{al="r"}
local WRAP,WRAPC={wrap=true},{wrap=true,al="c"}
-- The two buttons at the foot of a page: top and height.
local function foot(square) return square and 494 or 466,square and 34 or 48 end
local function located()
    local p=T.Here()
    if p then
        A.place,A.query=p,p.name
        T.ClearPin()
        draw()
    else tell("Your position is unavailable. Pick a destination from the list.") end
end
local function name() return A.place and A.place.name or "Choose a destination" end
-- Typed words choose a place only when they name exactly one. Otherwise nothing is chosen.
local function lookup(raw)
    A.query=raw:sub(1,70):gsub("[%c|]","")
    A.page,A.only=1,false
    T.ClearPin()
    if not A.query:find("%S") then return end -- just browsing, the place stays
    local items=T.Search(A.query)
    A.place=T.Find(A.query) or (#items==1 and items[1] or nil)
end
function W.Search(raw,from)
    lookup(raw)
    A.from=from or "Home"
    W.Show("Ride")
end
function W.EndSession()
    if W.Board then W.Board.Why("escape") end
    if W.Live then W.Live.Stop() end
    if W.Board then W.Board.Unconfirm() end
    D.Reset()
    A.scenario=nil
    A.draft,A.clear,A.amount,A.place=nil,nil,"0",nil
    A.purge,A.themeCode,A.over,A.query,A.only,A.page=nil,nil,nil,nil,false,1
    A.eats={page="eats",water=1,food=0}
    A.asked,A.from,A.quick=nil,nil,nil
    if W.EndTryOn then W.EndTryOn() end
    A.studio=nil
end

-- The directory resolves only catalogue places. A partial search never books
-- an old result, and a second destination cannot replace an active pickup.
function W.Discover(raw)
    if D.Active() then
        W.Show("Drivers","A simulation is in progress. Cancel it to choose another driver.")
        return
    end
    A.quick=nil
    if raw and raw~="" then
        lookup(raw)
        if not A.place then
            A.from="Drivers"
            W.Show("Ride","Pick one place from the list.")
            return
        end
        D.Reset()
    end
    W.Show("Drivers")
end
-- Quick ride: the eight-second simulated pickup, from wherever you are.
function W.QuickRide()
    if W.Board.OnDuty() then tell("End your shift before practising.") return end
    if not D.Active() then
        A.place=A.place or T.Find("Ratchet")
        D.Reset()
        local row=D.List(A.place)[1]
        if not row or not D.Book(A.place,row.id,GetTime()) then return end
        A.quick=true
        M.Mark("island")
    end
    U.dir=1
    W.Show("Drivers")
end

---------------------------------------------------------------------------
-- The practice ride. Ember, Mist, Cinder and Ash are made up. The clock is the
-- booking's own, so leaving the page and coming back never restarts it.
---------------------------------------------------------------------------
local STATES={
    requested={"%s is getting ready","Simulated driver, no messages.",1},
    accepted={"%s is on the way","Simulated driver, no messages.",2},
    ready={"Your portal is opening","Simulated driver, no messages.",3},
    complete={"You’ve arrived","Practice only. No gold moved and no trip was saved.",4},
    cancelled={"Ride cancelled","The simulation stopped. Nobody was contacted.",0},
    declined={"%s said no","A practice decline. Pick another driver to go on.",1},
    expired={"No answer","Twelve seconds went by. Pick another driver to go on.",1},
}
local function selectText(box,value)
    if not box or not value then return end
    box:SetText(value)
    box:SetFocus()
    box:HighlightText()
    tell("Press Ctrl+C, then paste it yourself. Nothing is sent.")
end
local function copyRecap()
    if not D.Active() then selectText(U.controls.recap,D.Recap()) end
end
local function leave()
    if D.Active() then return end
    local last=D.Current()
    if last and not A.place then A.place=last.place end
    D.Reset()
    U.dir=-1
    if A.quick then A.quick=nil W.Show("Home") else draw() end
end
local function again()
    local last=D.Current()
    if not last or D.Active() then return end
    D.Reset()
    if D.Book(last.place,last.driver.id,GetTime()) then M.Mark("island") end
    draw()
end
local function cancel()
    D.Tick(GetTime())
    D.Cancel()
    draw()
end
-- Only the successful local simulation embeds a flight. The scene never
-- advances or completes a booking, it only follows its clock.
local function flight(s,x,y,w,h)
    U.scenes=U.scenes or {}
    local key=U.Layout()
    local scene=U.scenes[key]
    if not scene then
        scene=W.PickupScene.New(U.page.f,w)
        U.scenes[key]=scene
    end
    if U.bookingScene and U.bookingScene~=scene then
        U.bookingScene.map:SetScript("OnUpdate",nil)
        U.bookingScene.map:Hide()
    end
    U.bookingScene,U.sceneUsed=scene,scene
    local map,calm=scene.map,W.ReduceMotion()
    K.Rect(x,y,w,h,{.03,.035,.05},{layer="BACKGROUND",z=4})
    map:ClearAllPoints()
    map:SetPoint("TOPLEFT",U.page.f,"TOPLEFT",x,-y)
    map:Show()
    local function paint(t) W.PickupScene.Booking(scene,s.place.name,s.driver.name,t,h,calm) end
    -- Before Ember accepts, the drake waits at the start of the route. A still picture.
    if s.state=="requested" then map:SetScript("OnUpdate",nil) return paint(0) end
    if calm then map:SetScript("OnUpdate",nil) return paint(s.state=="accepted" and 10 or 24) end
    local last
    local function update()
        local now=GetTime()
        if last and now-last<.033 then return end
        last=now
        local elapsed=math.max(2,now-s.started)
        -- Accepted at 2s, landed at Ready (5s), portal open for the final 0.5s.
        local t=elapsed<5 and (elapsed-2)*20/3 or math.min(24,20+(elapsed-5)*1.6)
        paint(t)
        if t>=24 then map:SetScript("OnUpdate",nil) end
    end
    map:SetScript("OnUpdate",update)
    update()
end
local function ride(s)
    U.View("Practice ride")
    local d=STATES[s.state]
    local square=U.Square()
    local x,y,w,bottom=U.Area(true)
    local active=D.Active()
    U.Title("Practice ride",active and cancel or leave,active and "Cancel the ride" or "Done")
    words(d[1]:format(s.driver.name),x,y-2,w,30,22,"text",HEAD)
    words(active and "To "..s.place.name..". "..d[2] or d[2],x,y+28,w,20,13,"muted",{min=11,name=true})
    local sw=(w-18)/4
    for i,label in ipairs({"Booked","In flight","Arriving","Done"}) do
        local sx=x+(i-1)*(sw+6)
        K.Fill(sx,y+56,sw,5,2.5,"line",nil,{z=0})
        local bar=K.Fill(sx,y+56,sw,5,2.5,i==4 and "gold" or "accent",nil,{z=1})
        M.Bind("leg"..i,d[3]>=i and 1 or 0,"page",function(k)
            if k<.02 then bar:Hide() return end
            bar:Show()
            bar:Move(sx,y+56,sw*math.min(1,k),5)
            local c=W.palette[i==4 and "gold" or "accent"]
            W.Phone.Ramp(bar,c,c)
        end,.004)
        words(label,sx,y+64,sw,18,12,i==d[3] and "text" or "muted",{b=i==d[3],al="c"})
    end
    local top=y+90
    local h=square and 224 or 188
    local mw=square and 386 or 324
    local mx=x+(w-mw)/2
    if s.state=="accepted" or s.state=="ready" or s.state=="requested" and s.driver.name=="Ember" then flight(s,mx,top,mw,h)
    else
        card(mx,top,mw,h,{flat=true,col=K.Mix("bg","card",.6),r=16})
        if s.state=="requested" then
            pic("summon",mx+mw/2-22,top+h/2-34,44,44,"accent")
            words(s.driver.name.." got your practice request",mx,top+h/2+16,mw,20,13,"muted",CENTRE)
        else
            Art.Imp("imp",mx+mw/2,top+h/2+46,1.1,s.state=="complete" and "cheer" or "shrug",{hit=false})
            if not Art.ImpOn() then words(d[1]:format(s.driver.name),mx,top+h/2-14,mw,28,18,"text",HEADC) end
        end
    end
    local by,bh=square and 494 or 466,square and 34 or 48
    if active then
        U.timer=words("",x,square and y-2 or 374,w,20,12,"accent",{b=true,al=square and "r" or "c"})
        U.started=s.started
        W.UpdateClock(GetTime())
        btn("cancel",x,by,(w-12)/2,bh,"Cancel","card",{act=cancel,hint="End this simulation now."})
        btn("rideAgain",x+(w+12)/2,by,(w-12)/2,bh,"Ride again","gold",{off=true,hint="When this one is over."})
        tell("Practice. Nobody is contacted.")
    elseif square then
        btn("again",x,by,66,bh,"Done","card",{size=13,act=leave})
        K.Field("recap",x+72,by,164,bh,D.Recap(),{max=180,size=12,hint="One line about this practice ride, to copy."})
        btn("copyRecap",x+242,by,124,bh,"Select recap","card",{size=12,min=10,act=copyRecap,hint="Highlights the line so you can copy it."})
        btn("rideAgain",x+372,by,94,bh,"Ride again","gold",{size=13,act=again})
        tell("Practice. Nobody was contacted.")
    else
        btn("again",x,by,156,bh,"Done","card",{act=leave})
        btn("rideAgain",x+168,by,156,bh,"Ride again","gold",{act=again})
        K.Field("recap",x,521,190,34,D.Recap(),{max=180,size=12,hint="One line about this practice ride, to copy."})
        btn("copyRecap",x+196,521,128,34,"Select recap","card",{size=12,min=10,act=copyRecap,hint="Highlights the line so you can copy it."})
        tell("Practice. Nobody was contacted.")
    end
end

function W.UpdateClock(now)
    if not U.timer then return end
    local seconds=math.max(0,math.floor(now-U.started))
    if U.seconds~=seconds then
        U.seconds=seconds
        U.timer:SetText("SIM  ·  "..seconds.."s elapsed")
    end
end

---------------------------------------------------------------------------
-- Choices drawn as tiles. One mark slides between them, as under the tabs.
---------------------------------------------------------------------------
-- list: {id,act,hint,draw(x,w,colour,button)}
local function tiles(key,x,y,w,h,list,now)
    local C,gap=W.palette,10
    local tw=(w-gap*(#list-1))/#list
    for i=1,#list do card(x+(i-1)*(tw+gap),y,tw,h,{r=14}) end
    K.Slab(key,x+(now-1)*(tw+gap),tw,y,h,K.Radius(14),x,x+w,C.pick,K.Mix(C.pick,C.accent,C.light and 0 or .16))
    for i,q in ipairs(list) do
        local bx=x+(i-1)*(tw+gap)
        btn(q[1],bx,y,tw,h,"","bare",{r=14,on=i==now,act=q[2],hint=q[3],draw=function(_,b) q[4](bx,tw,i==now and "accent" or "text",b) end})
    end
end
-- A made-up driver's round badge. It hops when tapped.
local function badge(who,cx,cy,r,on,t)
    K.Group(cx-r,cy-r,2*r,2*r,nil,function()
        local disc=pic(nil,cx-r,cy-r,2*r,2*r,on and "accent" or K.Mix("card","accent",W.palette.light and .2 or .28),{file="circle"})
        local letter=words(who:sub(1,1),cx-r,cy-r,2*r,2*r,math.floor(r*1.05),on and "label" or "accent",HEADC)
        local moveDisc,moveLetter=K.Mover(disc,0,0),K.Mover(letter,0,0)
        M.Since(t,.42,function(k)
            local up=math.sin(k*math.pi)*7*(1-k*.4)
            moveDisc(cx-r,cy-r-up) moveLetter(cx-r,cy-r-up)
        end)
    end)
end

---------------------------------------------------------------------------
-- The map. A picture of the zone with one pin, over the page that opened it.
---------------------------------------------------------------------------
local near=true
function W.ShowMap(place)
    local ok,why=T.Pin(place)
    if not ok then tell(why) return end
    near=true
    M.Kick("map zoom",0,0,"soft",1)
    M.Mark("pin")
    U.Sheet("Map")
end
local function closeMap() U.Sheet(nil) end
-- Your click sets WoW's own pin here and turns on its guide. Nothing else moves it.
local function navigate(p)
    return function()
        if T.Pinned(p)=="here" then
            if T.Unpin(p) then draw("Pin removed from your WoW map.") else tell("WoW kept the pin. Remove it on the map itself.") end
            return
        end
        local ok,guided=T.Navigate(p)
        if not ok then tell(guided) return end
        M.Mark("pinned")
        M.Kick("pin hop",nil,300,"hop",0)
        draw(guided and "Pinned. Follow WoW’s marker to get there." or "Pinned on your WoW map.")
    end
end
-- Wuber steps aside for the map, unless that would end something you're running.
local function worldMap(p)
    return function()
        local ok,why=T.OpenMap(p)
        if not ok then tell(why) return end
        if W.Board.Active() or W.Board.OnDuty() or D.Active() or W.Services.Route() then tell("Wuber stays open, because something is still running.") return end
        U.Close()
    end
end
local function away(p)
    local yards=T.Yards(p)
    if not yards then return end
    return yards<30 and "You’re there" or yards<1000 and yards.." yards away" or ("%.1f thousand yards away"):format(yards/1000)
end
local function fact(x,y,w,h,title,value)
    card(x,y,w,h,{r=14})
    words(title,x+6,y+h/2-20,w-12,18,12,"muted",CENTRE)
    words(value,x+5,y+h/2-3,w-10,22,14,"text",{b=true,al="c",min=10,name=true})
end
function pages.Map()
    local map=T.map
    if not map then U.sheet=nil pages[U.tab]() return end
    local p,d=map.place,map.art
    local square=U.Square()
    local x,y,w=U.Area(true)
    U.Title(p.name,closeMap)
    local whole=p.kind=="zone" or p.kind=="city"
    local pinned,can=T.Pinned(p),T.CanNavigate(p)
    local h=square and 232 or 256
    card(x,y,w,h,{r=14})
    local you
    local mx,my,mw,mh=x+6,y+6,w-12,h-15
    -- Whole zone: fills the frame. Closer: twice the size, with the pin near the middle.
    local base=math.max(mw/d.w,mh/d.h)
    local pin,shade,ring
    K.Group(mx,my,mw,mh,{clip=true},function()
        local sheet={}
        for i=1,d.cols*d.rows do
            local tx,ty=(i-1)%d.cols*d.tw,math.floor((i-1)/d.cols)*d.th
            local tw,th=math.min(d.tw,d.w-tx),math.min(d.th,d.h-ty)
            local t=pic(nil,mx,my,tw,th,nil,{z=-3,file="circle"})
            t:SetTexture(d.files[i])
            t:SetTexCoord(0,tw/d.tw,0,th/d.th)
            sheet[i]={K.Mover(t,0,0),tx,ty,tw,th}
        end
        ring=pic("ring",mx,my,10,10,"accent",{z=1,alpha=0})
        shade=pic(nil,mx,my,12,5,{0,0,0},{z=1,file="circle",alpha=.45})
        pin=pic(nil,mx,my,26,33,"accent",{z=3,file="pin",cell={.17,.83,.06,.93}})
        local back=pic(nil,mx,my,31,39,{.03,.03,.05},{z=2,file="pin",cell={.17,.83,.06,.93}})
        -- You, if you stand on this map. It moves only when you do.
        local yx,yy=T.You(p.mapID)
        local halo=pic("glow",mx,my,26,26,WHITE,{z=0,alpha=0,add=true})
        local dotEdge=pic(nil,mx,my,13,13,{.03,.03,.05},{z=0,file="circle",alpha=0})
        local dot=pic(nil,mx,my,9,9,{.35,.78,1},{z=1,file="circle",alpha=0})
        local moveHalo,moveEdge,moveDot=K.Mover(halo,0,0),K.Mover(dotEdge,0,0),K.Mover(dot,0,0)
        local hop,ping=0,1
        local movePin,moveBack,moveShade,moveRing=K.Mover(pin,0,0),K.Mover(back,0,0),K.Mover(shade,0,0),K.Mover(ring,0,0)
        local zoom,drop,wave=1,0,1
        local function place()
            local z=base*(1+1.1*zoom)
            local w1,h1=d.w*z,d.h*z
            local px,py=d.w*z*p.x,d.h*z*p.y
            local ox=mx+math.max(mw-w1,math.min(0,mw/2-px))
            local oy=my+math.max(mh-h1,math.min(0,mh*.56-py))
            for i=1,#sheet do
                local q=sheet[i]
                q[1](ox+q[2]*z,oy+q[3]*z,q[4]*z+.7,q[5]*z+.7) -- a hair of overlap hides the seams
            end
            local on=yx and 1 or 0
            halo:SetAlpha(.7*on) dotEdge:SetAlpha(on) dot:SetAlpha(on)
            if yx then
                local ax,ay=ox+d.w*z*yx,oy+d.h*z*yy
                moveHalo(ax-13,ay-13) moveEdge(ax-6.5,ay-6.5) moveDot(ax-4.5,ay-4.5)
            end
            px,py=ox+px,oy+py
            local drop=drop+math.max(0,hop)
            movePin(px-13,py-33-drop)
            moveBack(px-15.5,py-36-drop)
            local s=1-math.min(.6,drop/90)
            moveShade(px-7*s,py-2.5*s,14*s,5*s)
            local k=math.min(wave,ping)
            local r=6+(ping<1 and 46 or 30)*M.Out(k)
            ring:SetAlpha(k<1 and .9*(1-k) or 0)
            moveRing(px-r,py-r,2*r,2*r)
        end
        M.Bind("map zoom",not whole and near and 1 or 0,"soft",function(v) zoom=v place() end,.002)
        -- The pin falls, bounces once and sends out a ring.
        M.Run("pin",.62,.16,function(k)
            local a=k/.55
            drop=k>=1 and 0 or a<1 and 120*(1-a*a) or 16*math.sin(math.min(1,(a-1)/.82)*math.pi)
            local show=k>0 and 1 or 0
            pin:SetAlpha(show) back:SetAlpha(show) shade:SetAlpha(.45*show)
            place()
        end)
        M.Run("pin",.7,.5,function(k) wave=k>0 and k or 1 place() end)
        -- Setting WoW's pin: this one hops and sends out a wider ring.
        M.Bind("pin hop",0,"hop",function(v) hop=v*1.4 place() end,.1)
        M.Run("pinned",.8,.12,function(k) ping=k>0 and k or 1 place() end)
        you=function()
            local nx,ny=T.You(p.mapID)
            if nx~=yx or ny~=yy then yx,yy=nx,ny place() end
        end
    end)
    local fy=y+h+10
    local fh=square and 46 or 52
    local fw=(w-16)*.3
    local zw=w-16-2*fw -- zone names run long
    local seconds,mode=T.Estimate(p)
    fact(x,fy,zw,fh,"Zone",p.zone or p.name)
    fact(x+zw+8,fy,fw,fh,"Map point",whole and "Map center" or ("%.1f, %.1f"):format(p.x*100,p.y*100))
    if seconds then fact(x+zw+fw+16,fy,fw,fh,"Travel",("~%d min%s"):format(math.max(1,math.floor(seconds/60+.5)),mode=="Travel" and "" or " "..mode:lower()))
    else fact(x+zw+fw+16,fy,fw,fh,"Open to",p.side=="A" and "Alliance" or p.side=="H" and "Horde" or "Both factions") end
    -- The line under it: on the real map or not, and how far.
    local function line()
        local far=away(p)
        if T.Pinned(p)=="here" then return "On your WoW map"..(far and ". "..far or "") end
        return far or whole and "Whole zone. Choose a town for a closer point." or "Approximate. Only you can see this map."
    end
    local ly=fy+fh+(square and 4 or 6)
    local said=line()
    local note=words(said,x+22,ly,w-44,20,13,pinned=="here" and "text" or "muted",{b=pinned=="here",al="c",min=11})
    K.Check("pinned",pinned=="here",x+w/2-K.Width(said,13,pinned=="here" and BOLD or nil)/2-22,ly+2,16)
    local go=pinned=="here" and "Remove pin" or "Navigate"
    local goHint=pinned=="here" and "Takes the pin off your WoW map." or pinned=="other" and "Moves your WoW map pin here and guides you to it."
        or "Pins it on your WoW map and guides you there."
    if not can then goHint="WoW doesn’t allow a pin on this map." end
    local openHint=T.Gamepad() and "Open WoW’s map with your controller." or "Opens WoW’s own map on this zone."
    local function zoom() near=not near draw() end
    local zoomHint=near and "Show the whole zone." or "Zoom in on the pin."
    if square then
        local bw=(w-30)/4
        if not whole then btn("mapZoom",x,494,bw,34,near and "Whole zone" or "Closer","card",{size=13,act=zoom,hint=zoomHint}) end
        btn("mapClose",x+bw+10,494,bw,34,"Done","card",{size=13,act=closeMap,hint="Back to where you were."})
        btn("worldMap",x+2*bw+20,494,bw,34,"Open WoW map","card",{size=13,min=11,act=worldMap(p),hint=openHint})
        btn("navigate",x+3*bw+30,494,bw,34,go,pinned=="here" and "card" or "gold",{size=13,off=not can,act=navigate(p),hint=goHint})
    else
        btn("worldMap",x,466,(w-12)/2,48,"Open WoW map","card",{act=worldMap(p),hint=openHint})
        btn("navigate",x+(w+12)/2,466,(w-12)/2,48,go,pinned=="here" and "card" or "gold",{off=not can,act=navigate(p),hint=goHint})
        if not whole then btn("mapZoom",x,521,159,34,near and "Whole zone" or "Closer","card",{size=13,act=zoom,hint=zoomHint}) end
        btn("mapClose",whole and x or x+165,521,whole and w or 159,34,"Done","card",{size=13,act=closeMap,hint="Back to where you were."})
    end
    -- Your dot and the distance follow you. If you move the pin on WoW's map, this page follows that too.
    U.Tick(function()
        you()
        if T.Pinned(p)~=pinned then return true end
        local now=line()
        if now~=said then said=now note:SetText(now) end
    end)
    tell(pinned=="here" and "WoW’s marker leads the way." or "Nothing is sent. The pin is only yours.")
end

-- An optional second pane beside the driver list. Only the two authored
-- routes use terrain. Every other destination has an illustrative diagram.
local function pane(p,x,y,w)
    local detail,estimate=T.Describe(p)
    words("ROUTE PREVIEW  ·  SIMULATION",x,y,w,20,12,"accent",BOLD)
    words(p.name,x,y+20,w,34,24,"text",{d=true,min=14,name=true})
    local my=y+62
    local scene=U.foldScene
    if not scene then
        scene=W.PickupScene.New(U.page.f,314)
        U.foldScene=scene
    end
    U.foldOn=true
    scene.map:Show()
    W.PickupScene.Booking(scene,p.name,"Ember",11,221,true)
    M.Run("fold",.28,0,function(k)
        scene.map:ClearAllPoints()
        scene.map:SetPoint("TOPLEFT",U.page.f,"TOPLEFT",x-26*(1-M.Out(k)),-my)
        scene.map:SetAlpha(k)
    end)
    card(x,my+231,w,66,{r=14})
    words(detail,x+14,my+238,w-28,24,14,"text",{b=true,min=11})
    words(estimate,x+14,my+262,w-28,22,13,"muted",{min=11})
    btn("foldMap",x,my+309,(w-12)/2,38,"Map","card",{size=13,act=function() W.ShowMap(p) end,hint="A small private map of "..p.name.."."})
    btn("foldFind",x+(w+12)/2,my+309,(w-12)/2,38,"All places","card",{size=13,act=function() W.Search("","Drivers") end,hint="Browse all "..#T.places.." places."})
end
function pages.Fold()
    local p=A.place
    if not p then return end
    local square=U.Square()
    local x=square and 510 or 368
    K.Rect(x,square and 90 or 86,1,square and 438 or 440,"line",{layer="BACKGROUND",z=6})
    local g=K.Group(x,0,360,570,{up=1},pane,p,x+20,98,314)
    M.Run("fold",.28,0,function(k) g.Move(x-26*(1-M.Out(k)),0,k) end)
end

---------------------------------------------------------------------------
-- Simulated drivers
---------------------------------------------------------------------------
local scenarios={"Available   /   Pickup","Available   /   Decline test","Available   /   Timeout test","On another ride"}
function pages.Drivers()
    local s=D.Current()
    if s then ride(s) return end
    A.place=A.place or T.Find("Scarlet Monastery")
    local route=A.place
    local square=U.Square()
    local x,y,w=U.Area(true)
    U.Title("Simulated drivers",function() W.Show("Home") end)
    -- A click after typing acts on the typed place, never on the old list.
    local function typed() return U.controls.destination:GetText() end
    local function find()
        local query=typed()
        if not query:find("%S") then W.Search("","Drivers") else W.Discover(query) end
    end
    local fh=square and 36 or 42
    K.Field("destination",x,y,w,fh,route.name,{max=70,icon="pin",submit=find,size=15,pad=62,
        hint="Type a place or nickname and press Enter."})
    btn("findDrivers",x+w-60,y+5,54,fh-10,"Set","hover",{r=10,size=12,act=find,hint="Show practice drivers for these words."})
    local cy=y+fh+8
    words(square and "Practice rides to "..route.name or "Practice rides",x,cy,w-136,28,14,"accent",{b=true,name=true})
    btn("change",x+w-128,cy,88,28,"All places","card",{size=12,act=function() W.Search("","Drivers") end,
        hint="Browse all "..#T.places.." places."})
    btn("fold",x+w-34,cy,34,28,"","card",{act=function() U.wide=not U.wide M.Mark("fold") draw() end,hint="Open or close the route preview.",
        draw=function() pic(U.wide and "fold" or "unfold",x+w-28,cy+3,22,22,"text") end})
    -- The list deals itself out once, when the page or the place is new.
    if M.Marked("drivers")==nil or U.at~="DriversDriversDrivers" or A.dealt~=route then M.Mark("drivers") end
    A.dealt=route
    local step,rh=square and 56 or 70,square and 50 or 62
    for i,driver in ipairs(D.List(route)) do
        local ry=cy+36+(i-1)*step
        local b
        local g=K.Group(x,ry,w,rh,nil,function()
            card(x,ry,w,rh,{r=14})
            words(driver.name,x+60,ry+rh/2-21,w-166,22,16,driver.busy and "muted" or "text",BOLD)
            words(scenarios[i],x+60,ry+rh/2,w-160,18,12,"muted")
            if driver.busy then words("Busy",x+w-96,ry,82,rh,13,"muted",BOLDC)
            else
                b=btn("book"..i,x+w-94,ry+rh/2-19,84,38,"Book","gold",{act=function()
                    if typed()~=route.name then find() return end
                    local session,why=D.Book(route,driver.id,GetTime())
                    if session then A.quick=nil M.Mark("island") U.dir=1 draw() else tell(why) end
                end,hint="A practice pickup with "..driver.name.."."})
            end
            badge(driver.name,x+32,ry+rh/2-1,square and 17 or 20,false,b and b.tapped)
        end)
        M.Run("drivers",.26,(i-1)*.05,function(k) g.Move(x,ry+14*(1-M.Out(k)),k) end)
    end
    local by,bh=foot(square)
    btn("network",x,by,(w-12)/2,bh,"Find live drivers","pick",{act=function()
        if typed()~=route.name then find() return end
        W.Board.Open(route.name,false)
    end,hint="Goes to Where to? for this place. Nothing is sent yet."})
    btn("together",x+(w+12)/2,by,(w-12)/2,bh,"Test together","card",{act=function()
        if typed()~=route.name then find() return end
        A.scenario=1
        W.Show("Together")
    end,hint="A test plan you can copy for your group."})
    tell("Practice only. Nobody is contacted.")
    if U.wide then pages.Fold() end
end

-- No external integration. Only a fixed scenario and a canonical destination
-- can enter this copyable note. The edit box never feeds the booking model.
local outcomes={"pickup in 8s","decline in 2s","timeout in 12s"}
local results={"Picks you up","Says no","No answer"}
function pages.Together()
    local route=A.place or T.Find("Scarlet Monastery")
    local drivers=D.List(route)
    local index=A.scenario or 1
    local square=U.Square()
    local x,y,w=U.Area(true)
    U.Title("Test together",function() W.Show("Drivers") end)
    words("Pick a scenario for your group. Everyone runs a separate simulation, then you compare results.",x,y,w,40,13,"muted",WRAP)
    words("Choose a fictional driver",x,y+48,w,20,13,"accent",BOLD)
    local list={}
    for i=1,3 do
        list[i]={"scenario"..i,function() A.scenario=i draw() end,"Expect a "..outcomes[i]..".",function(bx,tw,c,b)
            badge(drivers[i].name,bx+tw/2,y+100,17,i==index,b.tapped)
            words(drivers[i].name,bx+3,y+120,tw-6,20,14,c,BOLDC)
            words(results[i],bx+3,y+138,tw-6,18,12,"muted",CENTRE)
        end}
    end
    tiles("scenario",x,y+72,w,92,list,index)
    local note="Wuber RX3 "..W.VERSION.." simulation. Run `/wuber drivers "..route.name..
        "` and click Book next to "..drivers[index].name..". Expect a "..outcomes[index].."."
    words("Your test plan",x,y+176,w,20,13,"accent",BOLD)
    local ch=square and 62 or 86
    card(x,y+200,w,ch,{r=14,flat=true})
    words(note,x+14,y+204,w-28,ch-8,13,"text",WRAP)
    K.Field("testPlan",x,y+210+ch,w,40,note,{max=180,size=12,hint="Select the plan, then press Ctrl+C to copy it."})
    local by,bh=foot(square)
    btn("returnDrivers",x,by,(w-12)/2,bh,"Back to drivers","card",{act=function() W.Show("Drivers") end})
    btn("copyPlan",x+(w+12)/2,by,(w-12)/2,bh,"Select plan","accent",{act=function() selectText(U.controls.testPlan,note) end,
        hint="Highlights the plan so you can copy it."})
    tell("Paste it yourself. Wuber never connects to Discord.")
end

---------------------------------------------------------------------------
-- Add trip
---------------------------------------------------------------------------
local tasks={"summon","food","water"}
local function cancelTrip() A.amount="0" W.Show("Trips") end
local function record()
    if not A.place then tell("Pick a destination first.") return end
    local ok,why=W.Record(name(),A.kind,A.role,A.amount)
    if not ok then M.Kick("fare",0,260,"set",0) tell(why) return end
    A.amount,A.log="0",1
    -- The note flies to the top of your trips, and lands there.
    local b=U.controls.record
    Art.Fly(b.atX+b.atW/2,b.atY+22,290,142,70)
    M.Mark("trip")
    W.Show("Trips","Saved your manual note. No payment was made or verified.")
end
-- Whole gold at a time. What you typed after the point stays.
local function fare(d)
    local v=tonumber(A.amount) or 0
    v=math.max(0,math.min(99999,v+d))
    A.amount=(("%.4f"):format(v):gsub("0+$",""):gsub("%.$",""))
    M.Kick("coin",nil,d*9,"release",0)
    for _,a in pairs(U.fields) do if a:HasFocus() then a:ClearFocus() end end
    draw()
end
-- The picture of a kind: a portal that spins, a roll or a bottle that tips.
local function kindPic(kind,cx,cy,t)
    if kind=="summon" then
        local p=pic("swirl",cx-20,cy-20,40,40)
        K.Portal(p)
        p.turned=true
        M.Since(t,.8,function(k) p:SetRotation(k<1 and -M.Out(k)*math.pi*3 or 0) end)
        return
    end
    local p=Art.Loose(kind,cx,cy,50)
    local move=K.Mover(p,0,0)
    M.Since(t,.5,function(k)
        move(cx-25,cy-25-math.sin(k*math.pi)*8)
        p:SetRotation(k<1 and math.sin(k*9.4248)*.3*(1-k) or 0)
    end)
end
function pages.Record()
    local square=U.Square()
    local x,y,w=U.Area(true)
    U.Title("Add trip",cancelTrip)
    local half=(w-12)/2
    -- Where
    local ph=square and 92 or 102
    card(x,y,w,ph,{r=16})
    pic("pin",x+8,y+8,34,34,"accent")
    words(name(),x+46,y+9,w-60,32,19,A.place and "text" or "muted",{d=true,min=13,name=true})
    btn("route",x+10,y+ph-50,half-10,38,"Choose a destination","hover",{size=13,min=11,act=function() W.Search("","Record") end,hint="Opens the list, then comes back here."})
    btn("here",x+half+12,y+ph-50,half-10,38,"My location","hover",{size=13,act=located,hint="Uses your zone. It’s never sent."})
    -- What
    local ky=y+ph+10
    local kh=square and 76 or 84
    local list,now={},1
    for i,key in ipairs(tasks) do
        if A.kind==key then now=i end
        list[i]={"kind"..i,function() A.kind=key draw() end,nil,function(bx,tw,c,b)
            kindPic(key,bx+tw/2,ky+(square and 27 or 32),b.tapped)
            words(W.kinds[key],bx+3,ky+kh-27,tw-6,20,13,c,BOLDC)
        end}
    end
    tiles("kind",x,ky,w,kh,list,now)
    -- Which side
    local sy=ky+kh+10
    local function role(r) return function() A.role=r draw() end end
    K.Segment("role",x,sy,w,42,{{"role1","Ride","Someone else drove.",role("Ride")},{"role2","Drive","You were the driver.",role("Drive")}},A.role=="Drive" and 2 or 1)
    -- How much
    local gy=sy+50
    words("Gold already exchanged",x,gy,w-110,20,13,"accent",BOLD)
    words("Personal note",x+w-110,gy,110,20,12,"muted",RIGHT)
    local fy=gy+24
    local fw=square and 250 or w
    local amount=tonumber(A.amount) or 0
    local g=K.Group(x,fy,fw,44,nil,function()
        btn("fareLess",x,fy,46,42,"","hover",{r=13,off=amount<=0,act=function() fare(-1) end,hint="One gold less",draw=function(c) K.Sign(x+23,fy+19.5,c) end})
        btn("fareMore",x+fw-46,fy,46,42,"","hover",{r=13,off=amount>=99999,act=function() fare(1) end,hint="One gold more",draw=function(c) K.Sign(x+fw-23,fy+19.5,c,true) end})
        local cx,cy=x+fw-74,fy+20
        K.Group(cx-10,cy-10,20,20,{up=8},function()
            local rim=pic(nil,cx-10,cy-10,20,20,{.62,.42,.08},{z=1,file="circle"})
            local face=pic(nil,cx-8.5,cy-8.5,17,17,{.98,.78,.28},{z=2,file="circle"})
            local shine=pic(nil,cx-5,cy-6,8,6,{1,.93,.62},{z=3,file="circle",alpha=.75})
            local a,b,c=K.Mover(rim,0,0),K.Mover(face,0,0),K.Mover(shine,0,0)
            M.Bind("coin",0,"release",function(v) a(cx-10,cy-10-v*12) b(cx-8.5,cy-8.5-v*12) c(cx-5,cy-6-v*12) end,.01)
        end)
    end)
    local box=K.Field("amount",x+54,fy,fw-108,42,A.amount,{max=10,size=18,pad=34,hint="0 is a free trip. Up to four decimal places.",
        changed=function(v) A.amount=v end,submit=record})
    M.Bind("fare",0,"release",function(v)
        g.Move(x+v,fy)
        box:ClearAllPoints()
        box:SetPoint("TOPLEFT",U.frame,"TOPLEFT",x+54+v,-fy)
    end,.05)
    local help="Use 0 for a no-fare trip. Only enter an amount after checking it yourself."
    if square then words(help,x+264,fy-1,w-264,44,12,"muted",WRAP)
    else words(help,x+w/2-146,fy+47,292,32,12,"muted",WRAPC) end
    local by,bh=foot(square)
    btn("back",x,by,square and 110 or 104,bh,"Cancel","card",{act=cancelTrip,hint="Nothing is saved."})
    btn("record",x+(square and 122 or 116),by,w-(square and 122 or 116),bh,"Save","gold",{act=record,hint="Adds the note to Trips. No names are saved."})
    tell("A note for yourself. Wuber can’t confirm a payment.")
end

---------------------------------------------------------------------------
-- Privacy
---------------------------------------------------------------------------
function pages.Privacy()
    local square=U.Square()
    local x,y,w=U.Area(true)
    U.Title("Privacy",function() A.purge=nil U.Sheet(nil) end)
    local half=(w-12)/2
    local rows={"Date,Role,Task,Place,Copper"}
    for _,r in ipairs(W.journal) do
        rows[#rows+1]=date("%Y-%m-%d %H:%M",r.at)..","..r.role..","..r.kind..',"'..r.place..'",'..r.copper
    end
    local data=table.concat(rows,"\n")
    -- This version
    local h=square and 62 or 88
    card(x,y,w,h,{r=14})
    words("What others can see",x+14,y+8,w-28,20,14,"text",BOLD)
    words("Searches share your character and destination with the test channel. Leaving clears results. Ignore lasts until undone or reloaded.",x+14,y+28,w-26,h-34,12,"muted",WRAP)
    -- Your notes
    local ny=y+h+12
    words("Your trip notes",x,ny,w,20,13,"accent",BOLD)
    K.Field("csv",x,ny+24,w,40,"",{max=4096,size=12,empty="Your notes as a list, to copy",hint="Local export only. Text you type here is ignored."})
    btn("exportTrips",x,ny+72,half,38,"Copy trip data","card",{size=13,hint="Selects your notes in CSV format. Only you can copy it.",act=function()
        local e=U.controls.csv
        e:SetText(data)
        e:SetFocus()
        e:HighlightText()
        tell("Press Ctrl+C. Names and bookings are never in it.")
    end})
    btn("back",x+half+12,ny+72,half,38,"Trips","card",{size=13,act=function() W.Show("Trips") end})
    -- Older data
    local oy=ny+(square and 120 or 124)
    words("Older Wuber data",x,oy,w,20,13,"accent",BOLD)
    words("It stays inactive for rollback. Removing it erases older settings, contacts and records. Back up Wuber.lua before removal.",x,oy+22,w,square and 34 or 50,12,"muted",WRAP)
    local by,bh=foot(square)
    if A.purge then
        local function remove()
            if not A.purge or A.purge~="ERASE" then M.Kick("erase",0,260,"set",0) tell("Type ERASE in uppercase first.") return end
            WuberDB={rx3Local=W.db}
            A.purge=nil
            draw("Older saved data cleared. Your RX3 settings and notes remain.")
        end
        local ey=square and oy+60 or 414
        local box=K.Field("erase",x,ey,half,square and 34 or 42,"",{max=5,size=15,empty="Type ERASE",changed=function(v) A.purge=v end,
            hint="Type ERASE to confirm permanent removal of older Wuber data."})
        M.Bind("erase",0,"release",function(v) box:ClearAllPoints() box:SetPoint("TOPLEFT",U.frame,"TOPLEFT",x+v,-ey) end,.05)
        btn("eraseNow",x+half+12,ey,half,square and 34 or 42,"Erase older data","accent",{size=13,act=remove,hint="This can’t be undone."})
        btn("cancel",x,by,w,bh,"Cancel","card",{act=function() A.purge=nil draw() end})
        tell("Backup copies of your saved data are separate.")
    else
        btn("legacy",x,by,w,bh,"Manage older saved data","card",{act=function() A.purge="" draw() end,hint="Nothing is erased until you type ERASE."})
        tell("Nothing is submitted to RX3.")
    end
end
