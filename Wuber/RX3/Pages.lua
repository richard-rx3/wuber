-- SPDX-License-Identifier: GPL-3.0-only
-- Local search, practice rides, live setup entry points, journal and appearance.
local _, W = ...
local U, T, D, S = W.UI, W.Travel, W.Discovery, W.Studio
local A={query="",page=1,kind="summon",stacks=1,role="Ride",amount="0",slot=1,log=1}
W.view=A
local pages=W.Module("RX3.Pages", {"RX3.Interface", "RX3.Local", "RX3.Travel", "RX3.Discovery", "RX3.Studio", "RX3.PickupScene"})
W.Pages=pages
local text, button, field, draw, tell=U.Text,U.Button,U.Field,U.Draw,U.Message
local function heading(s) U.Text(22,128,466,27,s,18,"text",true) end
local function info(y,s,colour) return text(22,y,466,22,s,13,colour or "muted") end
local function hint(y,s) return text(22,y,466,43,s,13,"muted") end
local function strip(y,s) text(22,y,466,21,s,11,"accent",true) end
local function located()
    local p=T.Here()
    if p then
        A.place,A.query,A.page,A.only=p,p.name,1,false
        T.ClearPin()
        draw()
    else tell("Your position is unavailable. Pick a destination from the list.") end
end
local function name() return A.place and A.place.name or "Choose a destination" end
local function showMap()
    local _, msg = T.Pin(A.place)
    tell(msg)
end
local function pick(p)
    A.place=p
    T.ClearPin()
    draw()
end
local function lookup(raw)
    A.query=raw:sub(1,70):gsub("[%c|]","")
    A.page,A.only=1,false
    local items=T.Search(A.query)
    A.place=T.Find(A.query) or (#items==1 and items[1] or nil)
    T.ClearPin()
end
function W.Search(raw)
    lookup(raw)
    W.Show("Ride")
end
local function search() W.Search(A.query) end
local function selection()
    if not A.place then
        tell("Pick a destination first.")
        return false
    end
    return true
end
function pages.Ride()
    heading("Choose a destination")
    local shownQuery=A.query
    field("query",22,167,244,A.query,70,function(t) A.query=t:gsub("[%c|]","") end,search,"Try a city, dungeon, zone or abbreviation. Press Enter to search.")
    button("search",272,167,91,33,"Search",search)
    button("saved",369,167,119,33,"Favourites",function()
        A.only,A.page,A.query=not A.only,1,""
        A.place=nil
        T.ClearPin()
        draw()
    end,A.only)
    local results={}
    for _,p in ipairs(T.Search(A.query)) do
        if not A.only or W.db.favourites[p.name] then results[#results+1]=p end
    end
    local last=math.max(1,math.ceil(#results/4))
    A.page=math.min(last,A.page)
    if #results==0 then
        hint(236,A.only and "Save a route to find it here next time." or "No locations found. Try another spelling or clear the search.")
    end
    for i=1,4 do
        local p=results[(A.page-1)*4+i]
        if p then
            local y=209+31*(i-1)
            button("route"..i,22,y,365,28,p.name,function() pick(p) end,p==A.place,"Select "..p.name)
            text(394,y,94,28,p.kind or "place",11,"muted",true,"CENTER")
        end
    end
    button("prev",22,337,104,28,"Previous",function() A.page=math.max(1,A.page-1) draw() end)
    text(134,337,242,28,#results.." places     /     "..A.page.." of "..last,12,"muted",false,"CENTER")
    button("next",384,337,104,28,"Next",function() A.page=math.min(last,A.page+1) draw() end)
    local detail, estimate=T.Describe(A.place)
    text(22,373,466,23,name(),15,"accent",true)
    info(399,detail)
    info(421,estimate)
    button("map",22,454,78,34,"Map",showMap,false,"Toggle a small, private map preview.")
    local saved=A.place and W.db.favourites[A.place.name]
    local star=button("star",106,454,62,34,"",function()
        if not selection() then return end
        local list=W.db.favourites
        list[name()]=not list[name()] or nil
        draw(list[name()] and "Saved to favourites." or "Removed from favourites.")
    end,false,saved and "Remove from favourites" or "Save to favourites")
    U.Glyph(star,saved and "star" or "star_outline",10,10,23,23,saved and "gold" or "text")
    local here=button("here",174,454,62,34,"",located,false,"Use my location")
    U.Glyph(here,"pin",1,1,41,41,"text")
    button("use",242,454,113,34,"Sim list",function()
        if A.query~=shownQuery then
            if A.query:find("%S") then W.Discover(A.query) else W.Search("") end
        elseif selection() then W.Discover(A.place.name) end
    end,false,"Show simulated drivers for this destination.")
    button("network",361,454,127,34,"Find live",function()
        if A.query~=shownQuery then
            if not T.Find(A.query) then W.Search(A.query) return end
            W.Board.Open(A.query,false)
        elseif selection() then W.Board.Open(A.place.name,false) end
    end,true,"Review the live search for this destination. No messages yet.")
    tell("Pick a place, then open Sim list to practice or Find live to review the test channel.")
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
local function stacks(y)
    text(22,y,285,32,"Stacks requested   /   "..A.stacks,13,"text",true)
    button("less",334,y,74,32,"-",function() A.stacks=math.max(1,A.stacks-1) draw() end,false,"One fewer stack")
    button("more",414,y,74,32,"+",function() A.stacks=math.min(6,A.stacks+1) draw() end,false,"One more stack")
end
local function count(kind) return tostring(W.Stock(kind) or "?") end
function pages.Drive()
    heading("Drive")
    U.Pill("runDuty",26,93,101,36,"Drive live",function() W.Board.Open(A.place and A.place.name,true) end,"accent",
        "Check your summon point and queue. You decide when to go online.")
    U.Pill("driverTest",135,93,106,36,"Private inbox",function() W.Live.Open(nil,true) end,"pick",
        "Review the private test. Enable listening, then choose On duty.")
    U.Pill("quiet",249,93,101,36,"Quiet tools",function() W.Show("Quiet") end,"card","Quiet mode, Do not disturb and ignored drivers.")
    selector(190)
    text(22,232,466,24,name(),15,"text",true)
    button("choose",22,266,151,31,"Ride",function() W.Show("Ride") end,false,"Search for the meeting point.")
    button("here",179,266,151,31,"My location",located)
    button("map",336,266,152,31,"Map",showMap)
    if A.kind=="summon" then
        strip(312,"WARLOCK   /   ONE RIDER AND TWO HELPERS")
        info(337,"Soul Shards in bags   /   "..count("shard"))
        hint(364,"Check the rider, both helpers and the landing. Use the game’s own spell buttons. Each person acts independently.")
    else
        strip(310,"MAGE   /   CONJURED ITEMS IN BAGS")
        info(331,"Food   "..count("food").."        Water   "..count("water").."        Counts are individual items.")
        stacks(362)
        hint(398,"Check the rank, quantity and recipient. Place items and confirm the trade yourself.")
    end
    button("refresh",22,454,146,34,"Refresh bags",function() draw() end)
    button("add",174,454,141,34,"Add trip",function() A.role="Drive" W.Show("Record") end)
    button("plan",321,454,167,34,"Simulated list",function()
        if selection() then W.Discover(A.place.name) end
    end,false,"See simulated Warlocks for the selected route.")
    tell("Drive live opens Warlock checks. Private inbox only listens for requests when you enable it.")
end

function pages.Eats()
    heading("Wuber Eats")
    if A.kind=="summon" then A.kind="water" end
    strip(163,"CONJURED ITEMS   /   LOCAL PLANNER")
    for i=2,3 do
        local kind=tasks[i]
        button("kind"..i,22+236*(i-2),193,230,36,W.kinds[kind].."   ·   "..count(kind).." in bags",
            function() A.kind=kind draw() end,A.kind==kind)
    end
    stacks(242)
    strip(298,"MEETING POINT")
    text(22,322,466,24,name(),15,"text",true)
    button("choose",22,356,228,33,"Choose place",function() W.Search("") end)
    button("here",260,356,228,33,"My location",located)
    hint(399,"Arrange the handoff yourself. Check the rank and recipient before trading.")
    button("refresh",22,454,228,34,"Refresh bags",function() draw() end)
    button("add",260,454,228,34,"Add trip",function() A.role="Drive" W.Show("Record") end,true)
    tell("Private checklist. Changing the quantity never sends a message or starts a trade.")
end

function W.EndSession()
    if W.Live then W.Live.Stop() end
    D.Reset()
    A.scenario=nil
    A.draft,A.clear,A.amount,A.place=nil,nil,"0",nil
    A.purge,A.themeCode,A.overwrite,A.query,A.only,A.page=nil,nil,nil,"",false,1
end

-- The directory resolves only catalogue places. A partial search never books
-- an old result, and a second destination cannot replace an active pickup.
function W.Discover(raw)
    if D.Active() then
        W.Show("Drivers","A simulation is in progress. Cancel it to choose another driver.")
        return
    end
    if raw and raw~="" then
        lookup(raw)
        if not A.place then
            W.Show("Ride","Choose a destination from the results, then select Sim list.")
            return
        end
        D.Reset()
    end
    W.Show("Drivers")
end

-- The original handset uses three destinations and a fourth tile for search.
-- Keep the selected tile stable between clicks. These are local scenarios.
local function homePlaces()
    local choices={}
    local function add(p)
        if not p or #choices==3 then return end
        for _,item in ipairs(choices) do if item==p then return end end
        choices[#choices+1]=p
    end
    for _,p in ipairs(T.places) do if W.db.favourites[p.name] then add(p) end end
    for _,town in ipairs({"Ironforge","Scarlet Monastery","Ratchet"}) do add(T.Find(town)) end
    if A.place and A.place~=choices[1] and A.place~=choices[2] then choices[3]=A.place end
    A.place=A.place or choices[1]
    return choices
end

function pages.Home()
    local choices=homePlaces()
    U.Label(26,49,205,37,"Where to?",26,"text",true)
    U.Label(26,90,324,22,"3 simulated drivers available",14,"muted")
    for i,p in ipairs(choices) do
        local active=A.place==p
        local b=U.Pill("tile"..i,i==2 and 192 or 26,i==3 and 207 or 121,158,78,"",
            function() pick(p) end,active and "pick" or "card",p.name)
        U.Pair(b,p.name,p.zone or p.kind,12,active and "accent" or "text")
        if active then U.Glyph(b,"check",132,52,16,16,"accent") end
    end
    local more=U.Pill("tile4",192,207,158,78,"",function() W.Search("") end)
    U.Pair(more,"Somewhere else","Search all places",12,"text","accent")
    local active=D.Active()
    local go=U.Pill("summon",26,303,324,62,"",function()
        if not D.Active() then
            local row=D.List(A.place)[1]
            if not row or not D.Book(A.place,row.id,GetTime()) then W.Show("Drivers") return end
        end
        W.Show("Drivers")
    end,"gold")
    U.Pair(go,active and "Return to ride" or "Summon me",
        "to "..(active and D.Current().place.name or A.place.name).."  ·  Simulation",nil,"ink","ink",true)
    U.Label(26,376,324,20,"Practice ride with a simulated driver",13,"text",false,"CENTER")
    U.Label(26,398,324,20,"No whispers, invites or gold",12,"muted",false,"CENTER")
    U.Pill("Drivers",26,427,158,39,"Simulated list",function() W.Discover(A.place.name) end,
        "card","Try a pickup, decline or timeout without contacting anyone.")
    U.Pill("network",192,427,158,39,"Find live drivers",function() W.Board.Open(A.place.name,false) end,
        "accent","Review the live search before sending anything.")
    U.Line(26,476,324,1,"line")
    U.Pill("practice",26,492,101,39,"Practice",W.Lesson)
    U.Pill("goLive",135,492,106,39,"Whispers",function() W.Live.Open(A.place.name,true) end)
    U.Pill("quiet",249,492,101,39,"Quiet tools",function() W.Show("Quiet") end)
    U.last="Wuber RX3  "..W.VERSION.."    ·    Private test"
    U.status=U.Label(26,540,324,24,U.last,12,"muted",false,"CENTER")
end

-- An optional second pane for the folded handset. Only the two authored
-- routes use terrain. Every other destination has an illustrative diagram.
function pages.Fold()
    local p=A.place
    if not p then return end
    local detail,estimate=T.Describe(p)
    U.Line(375,90,1,464,"line")
    U.Label(395,98,314,23,"ROUTE PREVIEW   /   SIMULATION",12,"accent",true)
    U.Label(395,133,314,35,p.name,23,"text",true)
    local scene=U.foldScene
    if not scene then
        scene=W.PickupScene.New(U.frame,314)
        scene.map:ClearAllPoints()
        scene.map:SetPoint("TOPLEFT",U.frame,"TOPLEFT",395,-185)
        U.foldScene=scene
    end
    scene.map:Show()
    W.PickupScene.Booking(scene,p.name,"Ember",11,221,true)
    U.Label(395,425,314,26,detail,14,"text",true)
    U.Label(395,455,314,40,estimate,13,"muted",false,"LEFT",true)
    U.Pill("foldMap",395,508,150,41,"Map",showMap)
    U.Pill("foldFind",553,508,156,41,"All places",function() W.Search("") end)
end

local states={
    requested={"Request sent in simulation","Waiting for the fictional driver to respond.",1},
    accepted={"Booking accepted","Driver in flight",2},
    ready={"Ready for pickup","At the summoning point",3},
    complete={"Pickup complete","The simulated ride is over. Your gold and trip journal are unchanged.",4},
    cancelled={"Booking cancelled","The simulation stopped. Try another driver when you’re ready.",0},
    declined={"Driver declined","The driver declined this test request. Choose another driver to retry.",0},
    expired={"Request timed out","No response in 12 seconds. Choose another driver to retry.",0},
}
local function selectText(box,value)
    if not box or not value then return end
    box:SetText(value)
    box:SetFocus()
    box:HighlightText()
    tell("Press Ctrl+C, then paste into your private test channel. Nothing is sent automatically.")
end
local function copyRecap()
    if not D.Active() then selectText(U.controls.recap,D.Recap()) end
end
local function again()
    if D.Active() then return end
    local last=D.Current()
    if last and not A.place then A.place=last.place end
    D.Reset()
    draw()
end
-- Only the successful local simulation embeds a flight. Reuse the exact booking
-- clock even after a tab change. The scene never advances or completes a booking.
local function flight(s)
    local scene=U.bookingScene
    if not scene then
        scene=W.PickupScene.New(U.frame,324)
        scene.map:ClearAllPoints()
        scene.map:SetPoint("TOPLEFT",U.frame,"TOPLEFT",26,-240)
        U.bookingScene=scene
    end
    local map,calm=scene.map,W.ReduceMotion()
    map:Show()
    local function paint(t)
        W.PickupScene.Booking(scene,s.place.name,s.driver.name,t,188,calm)
    end
    if calm then return paint(s.state=="accepted" and 10 or 24) end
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
local function booking(s)
    local details=states[s.state]
    heading(details[1])
    strip(163,"SIMULATED SUMMON   /   "..s.driver.name)
    text(22,187,466,27,s.place.name,17,"text",true)
    for i,label in ipairs({"Requested","Accepted","Ready","Complete"}) do
        local colour=i<=details[3] and "accent" or "muted"
        U.Rect(22+(i-1)*118,234,112,4,i<=details[3] and "accent" or "line")
        text(22+(i-1)*118,244,112,22,label,12,colour,true,"CENTER")
    end
    local showFlight=s.state=="accepted" or s.state=="ready"
    if not showFlight then hint(276,details[2]) end
    if D.Active() then
        if showFlight then
            flight(s)
            U.timer=text(22,426,196,21,"",11,"accent",true)
            text(222,426,266,21,details[2],12,"muted",false,"RIGHT")
        else
            U.timer=text(22,341,466,21,"",11,"accent",true)
            hint(365,"You can browse other tabs while you wait. Return to Drivers to see the result. Closing Wuber clears this run.")
        end
        U.started=s.started
        W.UpdateClock(GetTime())
        button("cancel",22,454,466,34,"Cancel",function()
            D.Tick(GetTime())
            D.Cancel()
            draw()
        end,false,"End this simulation immediately.")
        tell("No player has been contacted. No party or booking code is needed.")
    else
        strip(330,"TEST RECAP   /   OPTIONAL")
        field("recap",22,356,466,D.Recap(),180,nil,nil,"Use Select recap to restore the original text and highlight it.")
        hint(396,"To compare results, select the recap, press Ctrl+C and paste it into your private test channel.")
        button("copyRecap",22,454,220,34,"Select recap",copyRecap,false,"Highlight the result for manual copying.")
        button("again",248,454,240,34,"Back to drivers",again,true)
        tell("This result is local. No messages were sent and no trip was recorded.")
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

-- No external integration. Only a fixed scenario and a canonical destination
-- can enter this copyable note. The edit box never feeds the booking model.
local outcomes={"pickup in 8s","decline in 2s","timeout in 12s"}
function pages.Together()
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

local scenarios={"Available   /   Pickup","Available   /   Decline test","Available   /   Timeout test","On another ride"}
function pages.Drivers()
    local s=D.Current()
    if s then booking(s) return end
    A.place=A.place or T.Find("Scarlet Monastery")
    local route=A.place
    heading("Simulated drivers")
    local function find()
        local query=U.controls.destination:GetText()
        if not query:find("%S") then W.Search("") else W.Discover(query) end
    end
    U.Input("destination",26,94,151,41,route.name,70,nil,find,"Enter a destination or abbreviation and press Enter.")
    U.Pill("findDrivers",183,94,68,41,"Search",find)
    U.Pill("change",257,94,93,41,"All places",function()
        A.query,A.only,A.page="",false,1
        W.Show("Ride")
    end,"card","Browse all destinations, favourites and maps.")
    U.Label(26,146,324,23,"Summon to "..route.name,15,"accent",true)
    for i,driver in ipairs(D.List(route)) do
        local y=179+(i-1)*70
        local b=U.Pill("driver"..i,26,y,235,62,"",function() tell(scenarios[i]) end)
        U.Pair(b,driver.name,scenarios[i],46)
        U.Glyph(b,"summon",10,17,28,28,driver.busy and "muted" or "accent")
        if driver.busy then
            U.Label(269,y,81,62,"Busy",13,"muted",true,"CENTER")
        else
            U.Pill("book"..i,269,y+9,81,44,"Book",function()
                if U.controls.destination:GetText()~=route.name then find() return end
                local session,why=D.Book(route,driver.id,GetTime())
                if session then draw() else tell(why) end
            end,"gold","Start one simulated pickup with "..driver.name.." at "..route.name..".")
        end
    end
    U.Pill("network",26,467,158,44,"Find live drivers",function()
        if U.controls.destination:GetText()~=route.name then find() return end
        W.Board.Open(route.name,false)
    end,"pick","Review the live search before sending anything.")
    U.Pill("together",192,467,158,44,"Test together",function()
        if U.controls.destination:GetText()~=route.name then find() return end
        A.scenario=1
        W.Show("Together")
    end,"card","Prepare a test plan you can copy to a private channel.")
    tell("Book starts a simulation. No party, code or Discord account required. No messages are sent.")
end

local function record()
    if not selection() then return end
    local ok,why=W.Record(name(),A.kind,A.role,A.amount)
    if not ok then tell(why) return end
    A.amount,A.log="0",1
    W.Show("Trips","Saved your manual note. No payment was made or verified.")
end
function pages.Record()
    heading("Add trip")
    info(165,name(),"accent")
    button("route",22,194,220,32,"Choose a destination",function() W.Show("Ride") end)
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
function pages.Trips()
    heading("Trip history")
    local rows=W.journal
    local pagesN=math.max(1,math.ceil(#rows/4))
    A.log=math.min(A.log,pagesN)
    local income,spent=0,0
    for _,r in ipairs(rows) do
        if r.role=="Drive" then income=income+r.copper else spent=spent+r.copper end
    end
    info(162,"Received   "..W.Gold(income).."        Spent   "..W.Gold(spent),"accent")
    for i=1,4 do
        local index=(A.log-1)*4+i
        local r,y=rows[index],192+(i-1)*45
        if r then
            U.Rect(22,y,466,1,"line")
            text(22,y+2,306,20,r.place,13,"text",true)
            text(22,y+22,306,18,r.role.."  /  "..W.kinds[r.kind].."  /  "..date("%d %b %H:%M",r.at),11,"muted")
            text(332,y+6,156,28,W.Gold(r.copper),12,"accent",true,"RIGHT")
        end
    end
    if #rows==0 then
        hint(225,"Add a local note after your trip. Simulations never write to this journal. Your last 25 entries can be kept on this device.")
        hint(279,"Saving between sessions is off by default. No player names, messages or exact positions are included.")
    end
    button("prev",22,373,108,29,"Previous",function() A.log=math.max(1,A.log-1) draw() end)
    text(134,373,242,29,A.log.." of "..pagesN.."    /    "..#rows.." entries",12,"muted",false,"CENTER")
    button("next",380,373,108,29,"Next",function() A.log=math.min(pagesN,A.log+1) draw() end)
    button("retain",22,412,304,30,W.db.keep and "Keep on this device   /   ON" or "Keep on this device   /   OFF",function()
        W.HistoryPreference(not W.db.keep)
        draw(W.db.keep and "Saving up to 25 trip notes across this account." or "Trip notes will disappear when you reload or log out.")
    end,false,"Turning this off clears the saved list. Session notes remain until reload.")
    button("privacy",332,412,156,30,"Privacy",function() W.Show("Privacy") end)
    button("clear",22,454,226,34,A.clear and "Confirm clear" or "Clear",function()
        if A.clear then W.ForgetTrips() A.clear=nil draw("Cleared trip notes.") else A.clear=true draw("Select Confirm clear to erase the journal.") end
    end,false,"Clear all local trip notes.")
    button("add",254,454,234,34,"Add trip",function() W.Show("Record") end,true)
    tell("Manual notes only. Totals cover these entries. No trades are verified.")
end

local function applyTheme(d)
    local normalized,why=S.Normalize(d)
    if not normalized then tell(why) return end
    W.db.theme=normalized
    W.palette=S.Palette(normalized)
    A.draft=nil
    draw("Theme applied.")
end
local function cycleTheme(dir)
    local n=S.Identify(W.db.theme) or 1
    applyTheme(S.Preset(1+((n-1+dir)%#S.presets)))
end
local function rescale(dir)
    local n=math.floor(W.Scale()*10+.5)+dir
    W.db.scale=math.max(8,math.min(12,n))/10
    draw()
end
function pages.Studio()
    heading("Theme Studio")
    local d=W.db.theme
    button("prev",22,164,98,33,"Previous",function() cycleTheme(-1) end)
    text(128,164,254,33,W.palette.name,15,"accent",true,"CENTER")
    button("next",390,164,98,33,"Next",function() cycleTheme(1) end)
    text(22,207,109,21,"ACCENT",11,"accent",true)
    text(137,207,109,21,"BASE",11,"accent",true)
    text(252,207,236,21,"WINDOW SIZE",11,"accent",true,"CENTER")
    A.draft=A.draft or S.Normalize(d)
    field("accent",22,232,109,A.draft.accent,7,function(v) A.draft.accent=v end,nil,"Enter a six-digit hex colour.")
    field("base",137,232,109,A.draft.base,7,function(v) A.draft.base=v end,nil,"Enter a six-digit hex colour.")
    button("minus",252,232,64,33,"-",function() rescale(-1) end,false,"Reduce the window size")
    text(322,232,94,33,math.floor(W.Scale()*100+.5).."%",13,"text",true,"CENTER")
    button("plus",422,232,66,33,"+",function() rescale(1) end,false,"Increase the window size")
    button("apply",22,275,154,33,"Apply",function() applyTheme(A.draft) end,true)
    button("motion",182,275,153,33,W.ReduceMotion() and "Motion off" or "Motion on",function()
        if W.ReduceMotion() then d.motion,d.variant="normal","full" else d.motion="off" end
        applyTheme(d)
    end)
    button("icon",341,275,147,33,W.db.icon and "Hide launcher" or "Show launcher",function()
        W.db.icon=not W.db.icon
        W.Launcher()
        draw()
    end,false,"Toggle a small minimap button. No large circle is added.")
    strip(322,"12 LOCAL SLOTS   /   STORE APPLIED THEME")
    button("slot",22,350,147,32,"Slot "..A.slot..(W.db.slots[A.slot] and "  •  Saved" or "  •  Empty"),function()
        A.slot=A.slot%12+1
        A.overwrite=nil
        draw()
    end,false,"Cycle through 12 local slots.")
    button("store",175,350,151,32,A.overwrite and "Overwrite?" or "Save theme",function()
        if W.db.slots[A.slot] and not A.overwrite then A.overwrite=true draw("Select Overwrite to replace this saved theme.") return end
        W.db.slots[A.slot]={value=S.Normalize(d)}
        A.overwrite=nil
        draw("Saved to slot "..A.slot..".")
    end)
    button("load",332,350,156,32,"Load theme",function()
        local slot=W.db.slots[A.slot]
        if slot then applyTheme(slot.value) else tell("This slot is empty.") end
    end)
    field("code",22,402,466,A.themeCode,80,function(v) A.themeCode=v end,nil,"Import or copy an RX3 version 1 colour profile.")
    button("import",22,454,146,34,"Import",function()
        local nextTheme,why=S.Decode(A.themeCode)
        if not nextTheme then tell(why) else applyTheme(nextTheme) end
    end)
    button("export",174,454,148,34,"Export",function()
        local edit=U.controls.code
        edit:SetText(S.Encode(d))
        edit:SetFocus()
        edit:HighlightText()
        tell("Copy with Ctrl+C. This code contains only appearance options.")
    end)
    button("reset",328,454,160,34,"Reset look",function()
        W.db.scale=1
        A.themeCode=nil
        U.Center()
        applyTheme(S.Preset(1))
    end)
    tell("All looks are free. Custom files, corner and glass settings are not rendered.")
end
function pages.Help()
    heading("Welcome to Wuber RX3")
    strip(171,"01   /   PRACTICE")
    hint(193,"Summon me runs an eight-second simulation. Tap Simulated list to try a decline or timeout.")
    strip(249,"02   /   FIND A LIVE DRIVER")
    hint(271,"Pick a destination on Ride and tap Find live drivers. Review the test channel before searching. Request sends one real whisper.")
    strip(327,"03   /   DRIVE LIVE")
    hint(349,"Open Drive, then Drive live. Check your location, helpers and queue before going online. Leaving the inbox takes you offline.")
    info(410,"Whispers opens private offers. Quiet tools manages spam.")
    button("skip",22,454,142,34,"Drivers",function() W.Show("Drivers") end,true)
    button("privacy",170,454,150,34,"Privacy",function() W.Show("Privacy") end)
    button("try",326,454,162,34,"Practice",W.Lesson)
    tell("Click ? to reopen this guide. Drag the header to move the window.")
end

function pages.Privacy()
    heading("Privacy and local data")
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
