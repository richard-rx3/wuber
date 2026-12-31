-- SPDX-License-Identifier: GPL-3.0-only
-- Local search, party review, read-only stock, journal and appearance.
local _, W = ...
local U, T, P, S = W.UI, W.Travel, W.Party, W.Studio
local A={query="",page=1,kind="summon",stacks=1,role="Ride",amount="0",slot=1,log=1}
W.view=A
local pages=W.Module("RX3.Pages", {"RX3.Interface", "RX3.Local", "RX3.Travel", "RX3.Party", "RX3.Studio"})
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
function W.Search(raw)
    A.query=raw:sub(1,70):gsub("[%c|]","")
    A.page,A.only=1,false
    local items=T.Search(A.query)
    A.place=T.Find(A.query) or (#items==1 and items[1] or nil)
    T.ClearPin()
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
    button("map",22,454,86,34,"Map",showMap,false,"Toggle a small, private map preview.")
    button("star",114,454,91,34,A.place and W.db.favourites[A.place.name] and "Remove" or "Save",function()
        if not selection() then return end
        local list=W.db.favourites
        list[name()]=not list[name()] or nil
        draw(list[name()] and "Saved to favourites." or "Removed from favourites.")
    end,false,"Toggle favourite destination")
    button("here",211,454,133,34,"My location",located)
    button("use",350,454,138,34,"Use route",function()
        if selection() then W.Show("Party") end
    end,true,"Plan with an existing party member.")
    tell("No public listings. Use Party for private plans or Practice for the walkthrough.")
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
    heading("Driver checklist")
    selector(166)
    strip(211,"DESTINATION   /   MEETING POINT")
    text(22,233,466,24,name(),15,"text",true)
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
    button("plan",321,454,167,34,"Party",function()
        if selection() then W.Show("Party") end
    end,true,"Create a manual plan for a named party member.")
    tell("Read-only checklist. No public ads, automated actions or payment requests.")
end

local function resetEntry()
    A.input,A.reply,A.clear=nil,nil,nil
end
function W.EndSession()
    if P.State() then P.Cancel() end
    resetEntry()
    A.partner,A.active,A.draft,A.amount=nil,nil,nil,"0"
    A.purge,A.themeCode,A.overwrite,A.query,A.only,A.page=nil,nil,nil,"",false,1
end
local function proceed(s,why)
    if not s then
        if A.active and not P.State() then W.EndSession() draw(why) else tell(why) end
        return
    end
    A.active=true
    resetEntry()
    draw()
end
local function cancel()
    P.Cancel()
    W.EndSession()
    draw("Closed here. Tell your partner separately.")
end
local function accept()
    proceed(P.Accept())
end
local function confirm()
    proceed(P.Confirm(A.reply))
end
local function review()
    proceed(P.Review(A.partner,A.input))
end
local function offer()
    if selection() then proceed(P.Offer(A.partner,A.kind,A.place,A.stacks)) end
end
local function finish()
    local s,why=P.State()
    if not s then W.EndSession() draw(why) return end
    if s.stage~="confirmed" and s.stage~="accepted" then return end
    A.kind,A.place,A.stacks=s.kind,s.place,s.stacks
    A.role=s.role=="provider" and "Drive" or "Ride"
    P.Cancel()
    W.EndSession()
    W.Show("Record","Optional personal entry. Only log a trip you actually completed.")
end
local function expiry(s)
    return ("Expires in %d:%02d"):format(math.floor(s.remaining/60),s.remaining%60)
end
function W.RefreshPlan()
    if not A.active then return end
    local s,why=P.State()
    if s then
        if U.timer then U.timer:SetText(expiry(s)) end
    else
        W.EndSession()
        draw(why or "Plan closed.")
    end
end
local function current(s)
    A.active=true
    text(22,165,292,22,s.role=="provider" and "YOUR OFFER" or "YOUR REQUEST",12,"accent",true)
    U.timer=text(315,165,173,22,expiry(s),13,"muted",true,"RIGHT")
    text(22,193,466,26,s.name,16,"text",true)
    info(222,W.kinds[s.kind].."   /   "..s.place.name..(s.kind=="summon" and "" or ("   /   "..s.stacks.." stacks")))
    U.Rect(22,255,466,1,"line")
    if s.stage=="offer" then
        strip(265,"GIVE THESE DIGITS TO THE RIDER YOURSELF")
        text(22,290,466,34,s.code,23,"accent",true)
        hint(332,"Ask the rider to review the details and give you their six reply digits. Enter the reply below.")
        field("reply",22,388,232,A.reply,20,function(v) A.reply=v end,confirm,"Enter the rider’s six reply digits.")
        button("confirm",260,388,228,33,"Confirm",confirm,true)
    elseif s.stage=="review" then
        strip(269,"REVIEW TOGETHER")
        hint(300,"Check the provider, location and task with your partner. Accept to display your six reply digits.")
        hint(358,"This is a no-fare plan. You will make all gameplay decisions yourself.")
        button("accept",255,454,233,34,"Accept",accept,true)
    else
        if s.stage=="accepted" then
            strip(265,"TELL YOUR PARTNER YOUR REPLY DIGITS")
            text(22,289,466,34,s.response,23,"accent",true)
            hint(328,"Ask your partner to confirm. Check the provider and destination again in the game.")
        else
            text(22,273,466,27,"Reply matched",18,"accent",true)
            hint(313,"Confirm the recipient again in the game. Each player controls their own actions.")
        end
        hint(383,s.kind=="summon" and "Check that both helpers are present. Cast, help or accept through the game only." or "Check item rank and quantity, then complete both sides of the trade manually.")
        button("finish",255,454,233,34,"Finish plan",finish,true,"Close and optionally log a completed trip.")
    end
    button("cancel",22,454,226,34,"Cancel",cancel,false,"Stop this plan locally and notify your partner yourself.")
    tell("Only you see this plan. Closing Wuber cancels it here. Tell your partner if you stop.")
end
function pages.Party()
    heading("Private party")
    local s=P.State()
    if s then current(s) return end
    local members,why=P.Members()
    if #members==0 then
        A.partner=nil
        info(172,why or "Form a party first.","accent")
        hint(211,"Start with your own group on one server and faction. The Warlock needs a rider and two helpers. A Mage needs one recipient.")
        hint(270,"Choose a destination in Ride. Providers choose a task in Drive. Both players then select each other here.")
        hint(326,"The provider reads out the plan code. The rider reviews it and gives six digits back. Nothing is sent by Wuber.")
        button("again",22,454,222,34,"Refresh party",function() draw() end)
        button("demo",250,454,238,34,"Practice",W.Lesson,true)
        tell("No party required for local practice or travel planning.")
        return
    end
    local found
    for i,v in ipairs(members) do
        if A.partner==v then found=true end
        button("member"..i,22+236*((i-1)%2),166+36*math.floor((i-1)/2),230,31,v,function()
            A.partner=v
            resetEntry()
            draw()
        end,A.partner==v,"Select "..v)
    end
    if not found then A.partner=nil end
    strip(246,"PROVIDER   /   CHOOSE TASK IN DRIVE")
    info(268,W.kinds[A.kind].."   /   "..name()..(A.kind=="summon" and "" or "   /   "..A.stacks.." stacks"))
    button("edit",22,297,230,33,"Drive",function() W.Show("Drive") end)
    button("offer",258,297,230,33,"New code",offer,true,"Make a three-minute no-fare plan for the selected player.")
    strip(349,"RIDER   /   ENTER THE 12 OFFER DIGITS")
    field("input",22,377,230,A.input,20,function(v) A.input=v end,review,"Ask the provider for the three groups of four digits.")
    button("review",258,377,230,33,"Review",review,true)
    hint(433,"Select each other first. Exchange codes yourself by voice or a private message. Double-check the plan together.")
    tell("These codes help catch typos. They cannot verify another person’s identity.")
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
        hint(225,"Add a local note after your trip. Practice never writes to this journal. Your last 25 entries can be kept on this device.")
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
    strip(207,"ACCENT                BACKGROUND             WINDOW SIZE")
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
    strip(171,"01   /   START WITH PRACTICE")
    hint(193,"Try a pickup using made-up offers, a simulated flight and practice gold. No other player is contacted.")
    strip(249,"02   /   PLAN A TRIP")
    hint(271,"Search Ride for a destination. In Drive, check items or select a task. Use Party with people already in your group.")
    strip(327,"03   /   STAY IN CONTROL")
    hint(349,"Invite, cast, accept and trade in the game yourself. Trips is an optional local notebook. No public directory or automatic invites.")
    info(410,"/wuber practice     /wuber find Ratchet     /wuber studio")
    button("skip",22,454,142,34,"Ride",function() W.Show("Ride") end)
    button("privacy",170,454,150,34,"Privacy",function() W.Show("Privacy") end)
    button("try",326,454,162,34,"Practice",W.Lesson,true)
    tell("Click ? to reopen this guide. Drag the header to move the window.")
end

function pages.Privacy()
    heading("Privacy and local data")
    strip(166,"CURRENT VERSION")
    hint(189,"Party identities and codes stay in memory during a plan. Close Wuber to end it. Only your settings, favourite places and optional journal are saved.")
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
        tell("Press Ctrl+C to copy your trip notes. This export omits names and codes.")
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
            draw("Older saved data cleared. Your 4.4 settings and notes remain.")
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
