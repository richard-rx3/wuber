-- SPDX-License-Identifier: GPL-3.0-only
-- Live search and Warlock check-in use the handset's existing control pool.
-- Opening either setup view is local. Only the network model starts a session.
local _, W = ...
W.Module("RX3.Board", {"RX3.Network"})
local B, U, R = W.Board, W.UI, W.Readiness
local label, pill, tell = U.Label, U.Pill, U.Message

local function destination(state)
    local function resolve() B.Resolve(U.controls.boardPlace:GetText()) end
    label(26,88,324,20,state.driver and "SUMMON POINT" or "DESTINATION",11,"accent",true)
    U.Input("boardPlace",26,113,233,40,state.place and state.place.name or "",70,nil,resolve,
        "Type a place or alias like SM. Press Enter or tap Set.")
    pill("resolveBoard",267,113,83,40,"Set",resolve,"card","Check this destination without contacting anyone.")
end

local function channel(state,y)
    U.Pic(26,y+7,23,23,"chat","accent")
    local width=state.connected and 291 or 207
    local context=state.connected and "US Normal PvE   ·   Shared channel joined" or "US Normal PvE   ·   Shared channel"
    label(59,y,width,20,context,13,"text",true)
    local hint=state.connected and "Exit with /leave WuberRX3PvE" or state.hint
    if hint:find("/join ",1,true) then hint="Or type /join WuberRX3PvE" end
    label(59,y+21,width,20,hint,13,"accent")
    if not state.connected then
        pill("joinBoard",275,y,75,40,"Join",function() B.Join() end,"pick",
            "Join WuberRX3PvE. Other players can see your name. Type /leave WuberRX3PvE to leave.")
    end
end

local function search(state)
    destination(state)
    channel(state,175)
    U.Line(26,232,324,1,"line")
    U.Pic(26,253,23,23,"search","accent")
    label(59,246,291,22,"Search once",15,"text",true)
    label(59,269,291,54,"Anyone in the test channel can see your character and destination. Checked-in drivers reply with availability.",13,"muted",false,"LEFT",true)
    U.Pic(26,345,23,23,"clock","accent")
    label(59,338,291,22,"Compare estimated waits",15,"text",true)
    label(59,361,291,55,"Drivers report their queue and time per summon. You choose who to whisper. No group is needed to search.",13,"muted",false,"LEFT",true)
    U.Line(26,433,324,1,"line")
    pill("boardStop",26,459,100,48,"Back",function() W.Show("Home") end)
    local title=state.remaining>0 and "Search again in "..state.remaining.."s" or "Find drivers"
    pill("findLive",134,459,216,48,title,B.Find,state.remaining>0 and "card" or "gold",
        "Send one search to the test channel. No driver is booked.")
    tell("Drivers have 10s to answer. Results expire after 45s. You stay in the channel until you leave.")
end

local function stepper(key,y,title,value,queue,minutes)
    label(26,y,163,36,title,14,"text",true)
    pill(key.."Less",198,y,42,36,"-",function() B.Adjust(-queue,-minutes) end,"card","Reduce "..title:lower())
    label(244,y,60,36,tostring(value),16,"accent",true,"CENTER")
    pill(key.."More",308,y,42,36,"+",function() B.Adjust(queue,minutes) end,"card","Increase "..title:lower())
end
function W.Pages.EditWait()
    local edit=B.Editing()
    label(64,44,132,37,"Edit wait",20,"text",true)
    label(26,91,324,44,W.Services.Route().name,16,"accent",true,"LEFT",true)
    label(26,140,324,48,"Count riders already in line. Include setup time in your pace.",14,"muted",false,"LEFT",true)
    stepper("queue",208,"Riders ahead",edit.queue,1,0)
    stepper("pace",259,"Minutes per summon",edit.minutes,0,1)
    U.Line(26,322,324,1,"line")
    label(26,343,324,38,R.Describe(edit.queue,edit.minutes),18,"accent",true,"CENTER")
    label(26,384,324,44,"Includes the next rider’s summon.",13,"muted",false,"CENTER",true)
    pill("cancelWait",26,461,110,46,"Cancel",function() B.Finish(false) end)
    pill("saveWait",144,461,206,46,"Save wait",function() B.Finish(true) end,"gold")
    tell("Your shift continues. New searches use your previous estimate until you save. Requests stay in your inbox.")
end

local function driver(state)
    destination(state)
    channel(state,165)
    U.Line(26,217,324,1,"line")
    local check=state.ready
    U.Pic(26,230,22,22,"soulshard","accent")
    local stock=check.shards and check.shards>0 and ("Shards "..check.shards.."   ·   ") or ""
    label(57,222,293,39,stock..check.reason,13,check.ready and "accent" or "text",true,"LEFT",true)
    stepper("queue",269,"Riders ahead",state.queue,1,0)
    stepper("pace",312,"Minutes per summon",state.minutes,0,1)
    label(26,355,324,22,"Estimated pickup    ·    "..R.Describe(state.queue,state.minutes),13,"accent",true,"CENTER")
    local confirmed=state.confirmed
    local confirm=pill("confirmReady",26,385,324,65,"",B.Confirm,confirmed and "pick" or "card",
        "Confirm you can cast the Ritual and both helpers are with you at the selected pickup.")
    U.Pair(confirm,confirmed and "Readiness confirmed" or "Confirm readiness",
        "Ritual, pickup point and 2 helpers ready",45,confirmed and "accent" or "text")
    U.Glyph(confirm,confirmed and "check" or "summon",12,20,23,23,"accent")
    pill("boardStop",26,466,100,46,"Back",function() W.Show("Drive") end)
    pill("online",134,466,216,46,"Go online",B.Online,check.ready and state.connected and "gold" or "card",
        "Open your inbox and share your queue and estimate with matching riders.")
    tell("For up to 15 minutes, Wuber replies to matching searches with your queue and pace. Leaving the inbox stops replies.")
end

local function offer(row)
    local n=row.slot
    local y=181+(n-1)*76
    U.Line(26,y,324,1,"line")
    label(26,y+4,164,39,(row.name:gsub("-"," ")),14,"text",true,"LEFT",true)
    label(26,y+43,164,21,R.Describe(row.queue,row.minutes),12,"accent",true)
    pill("ignore"..n,195,y+14,62,42,"Ignore",function() B.Ignore(row) end,"card",
        "Hide "..row.name.." in Wuber until you undo it in Quiet tools or reload.")
    B.Bind(row,263,y+14,87,42)
end
local function results(state)
    local place=state.place.name
    label(26,89,226,38,place,16,"accent",true,"LEFT",true)
    pill("changeBoard",260,89,90,38,"Change",function() B.Open(place,false) end,"card","End this search and choose another destination.")
    local waiting=state.age<10
    local summary=waiting and "Checking availability" or "Search complete"
    if #state.rows>0 then summary="Ready   ·   Searched "..state.age.."s ago" end
    label(26,136,192,35,summary,13,"text",true)
    pill("mode",222,136,128,35,state.draft and "Draft mode" or "One-click mode",B.Mode,
        "pick","Toggle between drafting and sending one whisper when you click a driver’s request button.")
    if #state.rows>0 then
        for _,row in ipairs(state.rows) do offer(row) end
    else
        U.Pic(170,220,36,36,"summon","accent")
        local title,body
        if waiting then
            title="Waiting for drivers"
            body="Ready Warlocks have 10 seconds to respond. No one has been booked."
        elseif state.pages>1 then
            title="This page is empty"
            body="Try another page or search again for fresh estimates."
        elseif state.age>=45 then
            title="Results expired"
            body="Search again to see who is still ready."
        else
            title="No ready drivers replied"
            body="Check that a tester is online at this destination, then search again."
        end
        label(26,266,324,29,title,18,"text",true,"CENTER")
        label(50,299,276,65,body,13,"muted",false,"CENTER",true)
    end
    U.Line(26,409,324,1,"line")
    if state.pages>1 then
        pill("older",26,420,97,34,"Previous",function() B.Page(-1) end)
        label(131,420,114,34,state.page.." / "..state.pages,13,"muted",true,"CENTER")
        pill("newer",253,420,97,34,"Next",function() B.Page(1) end)
    else
        label(26,420,324,34,"Driver estimates include your summon.",13,"muted",false,"CENTER")
    end
    pill("boardStop",26,466,100,46,"Stop",function() W.Show("Home") end,"card","Clear results and return to Ride.")
    local again=state.remaining>0 and "Search again in "..state.remaining.."s" or "Search again"
    pill("findLive",134,466,216,46,again,B.Find,state.remaining>0 and "card" or "gold","Clear results and send one new search.")
    tell(state.draft and "Draft opens a whisper for review. Enter sends it. Results expire after 45s."
        or "Request attempts one real whisper. Check your chat. Results expire after 45s.")
end

function W.Pages.Board()
    local state=B.State()
    label(26,44,172,37,state.driver and "Drive live" or "Live drivers",20,"text",true)
    if state.driver then driver(state)
    elseif state.searched then results(state)
    else search(state) end
end
