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

-- One tap picks a driver. Only the Request button below can whisper.
local function offer(row,picked)
    local n=row.slot
    local name=row.name:gsub("-"," ")
    local b=pill("row"..n,26,324+(n-1)*34,324,32,"",function() B.Pick(row) end,picked and "pick" or "card",
        name,": "..row.queue.." ahead, "..row.minutes.." min each")
    U.Row(b,"~"..row.eta.." min",name,row.queue.." ahead",picked)
end
-- The wait clock goes here in step 4. Until then the pick is spelled out.
local function readout(row)
    label(26,140,324,24,"YOUR PICK",12,"accent",true,"CENTER")
    label(26,166,324,54,"~"..row.eta.." min",40,"text",true,"CENTER")
    label(26,222,324,28,(row.name:gsub("-"," ")),18,"text",true,"CENTER",true)
    label(26,250,324,22,row.queue.." ahead, "..row.minutes.." min each",13,"muted",false,"CENTER")
end
local function empty(state)
    local waiting=state.age<10
    if not state.pick then U.Pic(164,190,48,48,"summon","accent") end
    local title,body
    if state.found>0 then
        title="This page is empty"
        body="Every driver here is hidden. See the next page."
    elseif waiting then
        title="Asking drivers"
        body="Ready Warlocks have 10 seconds to answer. Nobody is booked."
    elseif state.age>=45 then
        title="Results expired"
        body="Search again to see who is still ready."
    else
        title="No one answered"
        body="Nobody is ready here right now. Try again in a moment, or pick a busier place."
    end
    local y=state.found>0 and 340 or 312
    label(26,y,324,32,title,20,"text",true,"CENTER")
    label(46,y+34,284,46,body,13,"muted",false,"CENTER",true)
end
local function results(state)
    local place=state.place.name
    label(26,88,126,36,place,15,"accent",true,"LEFT",true)
    pill("changeBoard",158,88,78,36,"Change",function() B.Open(place,false) end,"card","Pick another place. This ends the search.")
    if state.pick then readout(state.pick) end
    if state.found>0 then
        label(30,300,170,20,state.found==1 and "1 driver answered" or state.found.." drivers answered",13,"text",true)
        if state.pages>1 then
            pill("more",262,298,88,24,state.page<state.pages and "More" or "First page",function() B.Page(1) end,
                "card","See the other drivers.")
        else
            label(190,300,156,20,state.age<10 and (10-state.age).."s for more replies" or "Fresh for "..(45-state.age).."s",
                12,"muted",false,"RIGHT")
        end
    end
    for _,row in ipairs(state.rows) do offer(row,row==state.pick) end
    if #state.rows==0 then empty(state) end
    local row=state.pick
    local ignore=pill("ignore",26,466,74,48,"Ignore",function() if row then B.Ignore(row) end end,"card",
        row and "Hide "..(row.name:gsub("-"," ")) or "Pick a driver first.",
        row and " until you undo it in Quiet tools.")
    if not row then ignore.caption:SetTextColor(unpack(W.palette.muted)) end
    local draft=B.Request(112,466,238,48)
    pill("mode",244,88,106,36,draft and "Draft" or "One click",B.Mode,
        draft and "pick" or "card",draft and "Draft: you press Enter to send." or "One click sends one whisper.")
    local again=state.remaining>0 and "Search again in "..state.remaining.."s" or "Search again"
    pill("findLive",26,521,216,34,again,B.Find,state.remaining==0 and state.found==0 and "gold" or "card",
        "Clear these results and send one new search.")
    pill("boardStop",250,521,100,34,"Stop",function() W.Show("Home") end,"card","Clear the results and go back.")
    U.LowHint()
    tell(draft and "Draft opens a whisper in chat. Enter sends it." or "Request sends one real whisper. It isn’t a booking.")
end

function W.Pages.Board()
    local state=B.State()
    label(26,44,172,37,state.driver and "Drive live" or "Live drivers",20,"text",true)
    if state.driver then driver(state)
    elseif state.searched then results(state)
    else search(state) end
end
