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
local text, button, field, draw, tell=U.Text,U.Button,U.Field,U.Draw,U.Message
local words,btn,pic,card=K.Text,K.Btn,K.Pic,K.Card
local BOLD,HEAD,HEADC,CENTRE,RIGHT={b=true},{d=true},{d=true,al="c"},{al="c"},{al="r"}
local function heading(s) U.Title(s,U.back) end
local function info(y,s,colour) return text(22,y,466,22,s,13,colour or "muted") end
local function hint(y,s) return text(22,y,466,43,s,13,"muted") end
local function strip(y,s) text(22,y,466,21,s,11,"accent",true) end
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

-- An optional second pane beside the driver list. Only the two authored
-- routes use terrain. Every other destination has an illustrative diagram.
function pages.Fold()
    local p=A.place
    if not p then return end
    local detail,estimate=T.Describe(p)
    local x=U.Square() and 510 or 375
    U.Line(x,90,1,436,"line")
    U.Label(x+20,98,314,23,"ROUTE PREVIEW   /   SIMULATION",12,"accent",true)
    U.Label(x+20,133,314,35,p.name,23,"text",true)
    local scene=U.foldScene
    if not scene then
        scene=W.PickupScene.New(U.page.f,314)
        U.foldScene=scene
    end
    scene.map:ClearAllPoints()
    scene.map:SetPoint("TOPLEFT",U.page.f,"TOPLEFT",x+20,-185)
    scene.map:Show()
    U.foldOn=true
    W.PickupScene.Booking(scene,p.name,"Ember",11,221,true)
    U.Label(x+20,425,314,26,detail,14,"text",true)
    U.Label(x+20,455,314,40,estimate,13,"muted",false,"LEFT",true)
    U.Pill("foldMap",x+20,498,150,34,"Map",function() local _,msg=T.Pin(p) tell(msg) end)
    U.Pill("foldFind",x+178,498,156,34,"All places",function() W.Search("","Drivers") end)
end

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
    local fh=square and 34 or 40
    local fw=w-(square and 190 or 158)
    K.Field("destination",x,y,fw,fh,route.name,{max=70,icon="pin",submit=find,size=square and 15 or 14,
        hint="Type a place or nickname and press Enter."})
    btn("findDrivers",x+fw+6,y,square and 84 or 62,fh,"Set","card",{size=13,act=find,hint="Show practice drivers for these words."})
    btn("change",x+fw+(square and 96 or 74),y,square and 94 or 84,fh,"All places","card",{size=12,act=function() W.Search("","Drivers") end,
        hint="Browse all "..#T.places.." places."})
    words("Practice rides to "..route.name,x,y+fh+8,w-44,22,14,"accent",{b=true,name=true})
    btn("fold",x+w-34,y+fh+4,34,30,"","card",{act=function() U.wide=not U.wide draw() end,hint="Open or close the route preview.",
        draw=function() pic(U.wide and "fold" or "unfold",x+w-28,y+fh+8,22,22,"text") end})
    local step,rh=square and 56 or 70,square and 50 or 62
    for i,driver in ipairs(D.List(route)) do
        local ry=y+fh+42+(i-1)*step
        card(x,ry,w,rh)
        pic("summon",x+12,ry+rh/2-14,28,28,driver.busy and "muted" or "accent")
        words(driver.name,x+50,ry+rh/2-21,w-160,22,16,"text",BOLD)
        words(scenarios[i],x+50,ry+rh/2,w-150,18,12,"muted")
        if driver.busy then words("Busy",x+w-96,ry,82,rh,13,"muted",{b=true,al="c"})
        else
            btn("book"..i,x+w-94,ry+rh/2-19,84,38,"Book","gold",{act=function()
                if typed()~=route.name then find() return end
                local session,why=D.Book(route,driver.id,GetTime())
                if session then A.quick=nil M.Mark("island") U.dir=1 draw() else tell(why) end
            end,hint="A practice pickup with "..driver.name.."."})
        end
    end
    local by,bh=square and 494 or 466,square and 34 or 44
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
function pages.Together()
    U.back=function() W.Show("Drivers") end
    local route=A.place or T.Find("Scarlet Monastery")
    local drivers=D.List(route)
    local index=A.scenario or 1
    heading("Test together")
    hint(163,"Pick a scenario for your group. Everyone runs a separate simulation. You can compare results in a private Discord channel.")
    strip(222,"01   /   CHOOSE A FICTIONAL DRIVER")
    for i=1,3 do
        button("scenario"..i,22+157*(i-1),249,152,33,drivers[i].name,function()
            A.scenario=i
            draw()
        end,index==i)
    end
    local note="Wuber RX3 "..W.VERSION.." simulation. Run `/wuber drivers "..route.name..
        "` and click Book next to "..drivers[index].name..". Expect a "..outcomes[index].."."
    strip(299,"02   /   PREVIEW THE TEST PLAN")
    hint(323,note)
    field("testPlan",22,379,466,note,180,nil,nil,"Select the plan, then press Ctrl+C to copy it.")
    button("copyPlan",22,454,220,34,"Select plan",function()
        selectText(U.controls.testPlan,note)
    end,false,"Highlight the original plan for manual copying.")
    button("returnDrivers",248,454,240,34,"Back to drivers",function() W.Show("Drivers") end,true)
    tell("Select plan, press Ctrl+C and paste it yourself. Wuber never connects to Discord.")
end

local tasks={"summon","food","water"}
local function selector(y)
    for i,key in ipairs(tasks) do
        button("kind"..i,22+157*(i-1),y,152,33,W.kinds[key],function()
            A.kind=key
            draw()
        end,A.kind==key)
    end
end
local function selection()
    if not A.place then
        tell("Pick a destination first.")
        return false
    end
    return true
end
local function record()
    if not selection() then return end
    local ok,why=W.Record(name(),A.kind,A.role,A.amount)
    if not ok then tell(why) return end
    A.amount,A.log="0",1
    W.Show("Trips","Saved your manual note. No payment was made or verified.")
end
function pages.Record()
    U.back=function() A.amount="0" W.Show("Trips") end
    heading("Add trip")
    info(165,name(),"accent")
    button("route",22,194,220,32,"Choose a destination",function() W.Search("","Record") end)
    button("here",248,194,240,32,"My location",located)
    selector(238)
    for i,role in ipairs({"Ride","Drive"}) do
        button("role"..i,22+(i-1)*236,283,230,31,role,function() A.role=role draw() end,A.role==role)
    end
    strip(332,"PERSONAL NOTE   /   GOLD ALREADY EXCHANGED")
    field("amount",22,360,151,A.amount,10,function(v) A.amount=v end,nil,"Use 0 for a free trip. Four decimal places capture silver and copper.")
    text(189,357,299,40,"Use 0 for a no-fare trip. Only enter an amount after checking it yourself.",12,"muted")
    info(409,"No names, trading actions or balance checks.")
    button("back",22,454,226,34,"Cancel",function() A.amount="0" W.Show("Trips") end)
    button("record",254,454,234,34,"Save",record,true)
    tell("Entries are personal notes. Wuber cannot confirm a payment.")
end
function pages.Privacy()
    U.back=function() A.purge=nil U.Sheet(nil) end
    heading("Privacy")
    strip(166,"CURRENT VERSION")
    hint(189,"Searches share your character and destination with the test channel. Leaving clears results. Ignore lasts until undone or reloaded.")
    local rows={"Date,Role,Task,Place,Copper"}
    for _,r in ipairs(W.journal) do
        rows[#rows+1]=date("%Y-%m-%d %H:%M",r.at)..","..r.role..","..r.kind..',"'..r.place..'",'..r.copper
    end
    local data=table.concat(rows,"\n")
    button("exportTrips",22,245,225,33,"Copy trip data",function()
        local e=U.controls.csv
        e:SetText(data)
        e:SetFocus()
        e:HighlightText()
        tell("Press Ctrl+C to copy your trip notes. This export omits names and bookings.")
    end,false,"Select your journal in CSV format. Only you can copy it.")
    button("back",253,245,235,33,"Trips",function() W.Show("Trips") end)
    field("csv",22,286,466,"",4096,nil,nil,"Local export only. Text you type here is ignored.")
    strip(330,"OLDER WUBER DATA")
    hint(354,"Old data stays inactive for rollback. Removing it erases older settings, contacts and records. Back up Wuber.lua before removal.")
    if A.purge then
        local function remove()
            if not A.purge or A.purge~="ERASE" then tell("Type ERASE in uppercase first.") return end
            WuberDB={rx3Local=W.db}
            A.purge=nil
            draw("Older saved data cleared. Your RX3 settings and notes remain.")
        end
        field("erase",22,411,224,"",5,function(v) A.purge=v end,nil,"Type ERASE to confirm permanent removal of older Wuber data.")
        button("eraseNow",252,411,236,33,"Erase older data",remove)
        button("cancel",22,455,466,33,"Cancel",function() A.purge=nil draw() end)
        tell("Type ERASE to remove older data on this account. Backup copies are separate.")
    else
        button("legacy",22,419,466,33,"Manage older saved data",function() A.purge="" draw() end)
        tell("Nothing is submitted to RX3. The journal is off by default between sessions.")
    end
end
