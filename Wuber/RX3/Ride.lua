-- SPDX-License-Identifier: GPL-3.0-only
-- Module: RX3.Ride
-- From a place to one request, on one page, in both layouts. Where to?, the
-- drivers who answered, your request and the list of places. This only draws.
-- RX3.Network decides what may be searched, picked or asked.
local _, W = ...
W.Module("RX3.Ride", {"RX3.Network","RX3.Art","RX3.Pages"})
local B, U, K, A, M, T, V, pages = W.Board, W.UI, W.Kit, W.Art, W.Motion, W.Travel, W.view, W.Pages
local text,btn,pic,card = K.Text,K.Btn,K.Pic,K.Card
local BOLD,BOLDC,BOLDR,HEAD,HEADC={b=true},{b=true,al="c"},{b=true,al="r"},{d=true},{d=true,al="c"}
local CENTRE,RIGHT,WRAP,WRAPC={al="c"},{al="r"},{wrap=true},{wrap=true,al="c"}
local PIN,CHANNEL="pin","WuberRX3PvE"
local function plural(n,one,many) return n.." "..(n==1 and one or many or one.."s") end
local function clip(v,a,b) return math.max(a,math.min(b,v)) end
local function mmss(s) return ("%d:%02d"):format(math.floor(s/60),math.floor(s)%60) end
local function home() W.Show("Home") end

---------------------------------------------------------------------------
-- Shared by Where to? and Drive
---------------------------------------------------------------------------
-- Three quick picks: favourites first, then the usual ones. The place you have
-- set is always among them, and a chip never moves under the pointer.
local function quick()
    local list={}
    local function add(p)
        if not p or #list==3 then return end
        for _,q in ipairs(list) do if q==p then return end end
        list[#list+1]=p
    end
    for _,p in ipairs(T.places) do if W.db.favourites[p.name] then add(p) end end
    for _,name in ipairs({"Ironforge","Scarlet Monastery","Ratchet"}) do add(T.Find(name)) end
    if V.place and V.place~=list[1] and V.place~=list[2] then list[3]=V.place end
    return list
end
function W.PlaceField(x,y,w,h,pad,label)
    K.Field("place",x,y,w,h,V.query or V.place and V.place.name or "",{icon=PIN,pad=pad,empty=label or "Type a place",
        max=70,hint="Type a place or a nickname like SM. Enter sets it.",
        changed=function(s) V.query=s:gsub("[%c|]","") end,
        submit=function() B.SetPlace(V.query) end})
end
-- Joining is its own click and never starts a search.
function W.NeedJoin()
    M.Kick("nudge",0,260,"set",0)
    U.Message("Join the test channel first. It’s its own click.")
end
function W.JoinRow(connected,x,y,w,h)
    local g=K.Group(x,y,w,h,nil,function()
        card(x,y,w,h,{r=13})
        if not connected then pic("chat",x+11,y+h/2-10,20,20,"accent") end
        K.Check("join",connected,x+12,y+h/2-8,16)
        text(connected and "Test channel joined" or "Shared test channel",x+40,y+h/2-19,w-130,20,14,"text",BOLD)
        text("Others in it can see your name",x+40,y+h/2-1,w-130,18,12,"muted")
    end)
    M.Bind("nudge",0,"release",function(v) g.Move(x+v,y) end,.05)
    if not connected then
        btn("joinBoard",x+w-78,y+h/2-17,72,35,"Join","accent",{act=B.Join,
            hint="Join "..CHANNEL..". Joining never starts a search."})
    end
end
function W.Whispers() W.Live.Open(nil,true) end

---------------------------------------------------------------------------
-- Where to?
---------------------------------------------------------------------------
local function find(state)
    if state.connected then B.Find() else W.NeedJoin() end
end
local function browse() V.from="Home" V.query,V.page,V.only="",1,false W.Show("Ride") end
local function chips(list,x,y,h,limit,window)
    local gap=window and 4 or 8
    local wide,over={},gap*(#list-1)-limit
    for i,p in ipairs(list) do
        wide[i]=K.Width(p.name,window and 12 or 13,BOLD)+(window and 16 or 22)
        over=over+wide[i]
    end
    -- Too wide together: the widest gives way first, and its name is shortened.
    while over>0 do
        local most=1
        for i=2,#wide do if wide[i]>wide[most] then most=i end end
        wide[most],over=wide[most]-2,over-2
    end
    for i,p in ipairs(list) do
        local w=wide[i]
        local on=p==V.place
        btn("tile"..i,x,y,w,h,p.name,on and "pick" or window and "bare" or "card",{size=window and 12 or 13,on=on,name=true,
            tc=on and "accent" or window and "muted" or nil,act=function() B.SetPlace(p.name) end,
            hint=on and p.name.." is set" or "Go to "..p.name})
        x=x+w+gap
    end
end
local function askButton(x,y,w,h,kind)
    local ask=B.Ask()
    btn("askOpen",x,y,w,h,"Your request",ask and kind or "card",{size=12,off=not ask,
        act=function() V.asked=true U.dir=1 U.Draw() end,hint=ask and "You asked "..ask.label or "You haven’t asked anyone yet"})
end
local function phoneHome(state)
    local p=V.place
    local wait=state.remaining
    local ready=state.connected and wait==0
    U.Title("Where to?")
    W.PlaceField(26,88,324,42,96)
    btn("change",256,93,88,32,"All places","hover",{r=10,size=12,act=browse,hint="Browse all "..#T.places.." places."})
    chips(quick(),26,138,34,324)
    local seal=A.Seal(188,272,74,{lit=.4})
    local y,r=272,74
    M.Bind("seal y",272,"page",function(v) y=v seal.Place(y,r) end,.05)
    M.Bind("seal r",74,"page",function(v) r=v seal.Place(y,r) end,.05)
    M.Forget("clock")
    M.Forget("portal")
    local glow=ready and pic("glow",104,188,168,168,"gold",{z=-4,alpha=.3,add=true})
    local big,small
    local find_=btn("findLive",143,227,90,93,"",ready and "gold" or "hover",{r=45,act=function() find(state) end,
        hint=state.connected and (p and "Send one search for "..p.name.."." or "Pick a place first.") or "Join the test channel below first.",
        draw=function(c)
            if ready then K.Fill(143,227,90,90,45,K.Mix("gold",{1,1,1},.3),"gold",{layer="BACKGROUND",z=3}) end
            if wait>0 and state.connected then
                big=text(wait.."s",148,246,80,30,24,c,HEADC)
                small=text("then find",148,274,80,18,12,c,CENTRE)
            else
                text(state.connected and "Find" or "Join",148,247,80,26,21,c,HEADC)
                text(state.connected and "drivers" or "first",148,269,80,26,21,c,HEADC)
            end
        end})
    if glow then M.Bind("h:findLive",U.hover==find_ and 1 or 0,"press",function(v) glow:SetAlpha(.26+.24*v) end,.01) end
    local line="One search asks every driver at "..(p and p.name or "your place").."."
    if K.Width(line,12,BOLD)>318 then line="One search asks every driver there." end
    text(line,26,352,324,20,14,"text",BOLDC)
    text("They see your name and destination. Nobody is booked.",12,372,352,18,12,"muted",CENTRE)
    W.JoinRow(state.connected,26,398,324,46)
    if state.connected and B.Ask() then askButton(254,403,90,35,"hover") end
    text("PRACTICE",26,449,100,18,12,"accent",BOLD)
    text("No real players",200,449,150,18,12,"muted",RIGHT)
    btn("summon",26,470,104,38,"Quick ride","card",{size=13,act=W.QuickRide,hint="An 8-second simulated pickup."})
    btn("Drivers",136,470,104,38,"Driver list","card",{size=13,act=function() W.Show("Drivers") end,hint="Simulated drivers. Try a decline."})
    btn("practice",246,470,104,38,"Lesson","card",{size=13,act=function() W.Lesson() end,hint="The six-step pickup lesson."})
    btn("goLive",26,516,159,36,"Whispers","card",{size=13,act=W.Whispers,hint="Private offers. Listening starts only when you turn it on."})
    btn("quiet",191,516,159,36,"Quiet tools","card",{size=13,act=function() U.Sheet("Quiet") end,
        hint="Do not disturb, quiet mode and ignored players."})
    return big,small,A.Imp("imp",66,344,.74,state.connected and "seal" or "down",{eyes=state.connected})
end
-- Redraw only when something changes shape. A countdown just changes its words.
local function watchIdle(state,put,eyes)
    U.Tick(function()
        if eyes then eyes() end
        local now=B.State()
        if now.connected~=state.connected or (now.remaining==0)~=(state.remaining==0) then return true end
        if now.remaining>0 and put then put(now.remaining) end
    end)
end

---------------------------------------------------------------------------
-- Drivers, phone: the wait clock
---------------------------------------------------------------------------
local function clockFace(state,cy,fresh)
    -- A number on the face steps aside for a driver sitting next to it.
    local function covered(a)
        for i=1,math.min(8,#state.every) do
            local row=state.every[i]
            if row and math.abs(row.angle-a)<.36 then return true end
        end
    end
    for _,m in ipairs({3,6,9,12}) do
        if not covered(A.Angle(m)) then
            local x,y=A.On(188,cy,55,A.Angle(m))
            local t=text(m,x-12,y-9,24,18,12,"muted",CENTRE)
            M.Bind("clock",1,"slide",function(k) t:SetAlpha(clip(k,0,1)*.9) end)
        end
    end
    local pick=state.pick
    if pick then A.Hand("hand",188,cy,54,pick.angle,not A.ImpOn(),"warn") end
    for i=1,math.min(8,#state.every) do
        local row=state.every[i]
        if row then
            local on=row==pick
            local x,y=A.On(188,cy,70,row.angle)
            local C=W.palette
            local back=pic(nil,x-15,y-15,30,30,K.Mix(C.bg,{0,0,0},C.light and .15 or .6),{z=0,file="circle",alpha=fresh and 1 or .5})
            local disc=pic(nil,x-13,y-13,26,26,on and C.gold or K.Mix(C.hover,C.accent,.25),{z=1,file="circle",alpha=fresh and 1 or .5})
            local a,b=K.Mover(back,0,0),K.Mover(disc,0,0)
            local t=text(row.eta,x-14,y-9,28,18,row.eta>99 and 12 or 14,on and "ink" or "text",{b=true,al="c",min=10})
            local key="marker "..row.name
            local new=not M.Has(key)
            local grow,pickSize,over=1,1,0
            local function size()
                local z=math.max(.01,grow*pickSize*(1+.08*over))
                a(x-15*z,y-15*z,30*z,30*z)
                b(x-13*z,y-13*z,26*z,26*z)
                t:SetAlpha(clip(grow,0,1)*(fresh and 1 or .6))
            end
            M.Bind(key,1,"pop",function(v) grow=v size() end,.01)
            if new then M.Kick(key,0,0,"set",1) end
            M.Bind("big "..row.name,on and 1.18 or 1,"pop",function(v) pickSize=v size() end,.01)
            A.Burst(i,x,y,row.at)
            if fresh then
                local b=K.Hit("rune"..i,x-12.5,y-12.5,25,25,function() B.Pick(row) end,
                    row.label..": "..row.queue.." ahead, "..row.minutes.." min each")
                M.Bind("h:rune"..i,U.hover==b and 1 or 0,"press",function(v) over=v size() end,.01)
            end
        end
    end
end
-- Two long names can shorten to the same letters. When the pick is cut, the line
-- under the page spells it out, so Request never stands for an unclear name.
local spelled
local function nameOf(row,t,on) if on and t:GetText()~=row.label then spelled=row.label end end
local function resting(draft)
    local s=spelled or draft and "Draft opens a whisper in chat. Enter sends it." or "Request sends one real whisper. It isn’t a booking."
    spelled=nil
    return s
end
local function rider(row) return row.queue.." ahead, "..row.minutes.." min each" end
local function phoneRows(state,fresh)
    local C=W.palette
    local shortest
    for _,r in ipairs(state.every) do if r and (not shortest or r.eta<shortest) then shortest=r.eta end end
    local pick=state.pick
    if pick and math.ceil(pick.index/4)==state.page then
        local top=324+(pick.slot-1)*34
        -- The mark slides under the other rows, so it never covers a name on its way.
        local mark=K.Fill(26,top,324,32,11,K.Mix(C.pick,C.accent,C.light and 0 or .08),nil,{z=0})
        M.Bind("pick y",top,"slide",function(y) mark:Move(26,y,324,32) end,.05)
    end
    for slot,row in ipairs(state.all) do
        if row then
            local y=324+(slot-1)*34
            local on=row==pick
            if not on then K.Fill(26,y,324,32,11,"card",nil,{z=1}) end
            local hint=row.label..": "..rider(row)
            btn("row"..slot,26,y,324,32,"","bare",{r=11,on=on,hint=fresh and row.label or "Search again to see who is still ready.",
                tail=fresh and ": "..rider(row)..(row.eta==shortest and ". Shortest wait" or "") or nil,
                act=fresh and function() B.Pick(row) end or function() end,draw=function(_,b)
                    b.say=hint
                    local g=K.Group(26,y,324,32,nil,function()
                        text("~"..row.eta.." min",38,y,64,32,15,on and "accent" or "text",BOLD)
                        nameOf(row,text(row.label,104,y,142,32,14,"text",{min=13,name=true}),on)
                        A.Beads(342,y+16,row.queue,1,on and "accent" or "muted",true)
                    end)
                    M.Since(row.at,.24,function(k) g.Move(26+14*(1-M.Out(k)),y,(.55+.45*k)*(fresh and 1 or .5)) end)
                end})
        end
    end
end
local function phoneDrivers(state)
    local cy=214
    local age=GetTime()-state.sent
    local any,asking=state.total>0,age<B.WINDOW
    local fresh=any and age<B.TTL
    local dead=not asking and not fresh
    U.Title("Live drivers",home,"Stop and go back")
    btn("change",26,88,210,36,"","card",{act=home,hint="Pick another place. This ends the search.",draw=function(c)
        pic(PIN,26+2,88+2,30,30,"accent")
        text(state.place.name,58,88,118,33,15,c,{b=true,min=12,name=true})
        text("Change",176,88,50,33,12,"accent",BOLDR)
    end})
    local seal=A.Seal(188,cy,68,{lit=dead and .1 or asking and 1 or .55})
    if not M.Has("clock") then M.Bind("clock",any and 1 or 0,"slide",function() end) end
    M.Bind("clock",any and 1 or 0,"slide",seal.Clock)
    local line,_,carry=A.Arc(188,cy,69)
    local function left(t)
        if any then return fresh and 1-t/B.TTL or 0 end
        return asking and 1-t/B.WINDOW or 0
    end
    local function warn(t) return any and t>34 and "warn" or "accent" end
    line(left(age),warn(age))
    -- The portal opens while nobody has answered, and shuts behind the first reply.
    -- It rides up inside the seal, and so does the time line around it.
    local count
    local waiting=asking and not any
    local swirl=pic("swirl",142,cy-46,92,92,nil,{z=-2,alpha=0,turn=age*2.4})
    K.Portal(swirl)
    do
        local move=K.Mover(swirl,0,0)
        local sy,sr,wide=cy,68,waiting and 1 or 0
        local function portal()
            if wide<.02 then swirl:SetAlpha(0) return end
            swirl:SetAlpha(.85*math.min(1,wide))
            move(188-46*wide,sy-46*wide,92*wide,92*wide)
        end
        local function ring() seal.Place(sy,sr) carry(sy,sr+1) portal() end
        M.Bind("seal y",cy,"page",function(v) sy=v ring() end,.05)
        M.Bind("seal r",68,"page",function(v) sr=v ring() end,.05)
        M.Bind("portal",wide,"pop",function(v) wide=v portal() end,.01)
    end
    if waiting then
        count=text(math.max(1,math.ceil(B.WINDOW-age)),148,cy-27,80,54,42,W.palette.light and "text" or {1,1,1},HEADC)
        M.Since(state.sent+.3,.25,function(k) count:SetAlpha(k) end)
        M.Every(function(now)
            local t=now-state.sent
            seal.Turn(t*1.25-.9*(1-math.exp(-t*1.4)))
            swirl:SetRotation(t*2.4)
            line(left(t),"accent")
            return t<B.WINDOW
        end)
    end
    if any then clockFace(state,cy,fresh) end
    -- The line over the list: who answered, and how long it stays true.
    local timer
    local function words(t)
        if t>=B.TTL then return "" end
        if t<B.WINDOW then return math.ceil(B.WINDOW-t).."s for more replies" end
        return "Fresh for "..math.ceil(B.TTL-t).."s"
    end
    if any then
        local said=fresh and (state.found==1 and "1 driver answered" or state.found.." drivers answered") or "These waits are old now"
        text(said,30,300,200,20,13,"text",BOLD)
        if state.pages>1 then
            btn("more",262,298,88,24,state.page<state.pages and (state.total-state.page*4).." more" or "First page","hover",{r=12,size=12,
                act=function() B.Page(1) end,hint="See the other drivers. The mouse wheel works too."})
            U.wheel=function(d) B.Page(d) end
        else timer=text(words(age),190,300,156,20,12,warn(age)=="warn" and "warn" or "muted",RIGHT) end
        phoneRows(state,fresh)
        if fresh and #state.rows==0 and state.found>0 then
            text("This page is empty",26,340,324,32,20,"text",HEADC)
            text("Every driver here is hidden. See the next page.",46,374,284,40,13,"muted",WRAPC)
        elseif fresh and state.found==0 then
            text("Every driver is hidden",26,340,324,32,20,"text",HEADC)
            text("Undo it in Quiet tools, or search again.",46,374,284,40,13,"muted",WRAPC)
        end
    else
        text(asking and "Asking drivers" or "No one answered",26,312,324,32,23,"text",HEADC)
        text(asking and "Ready Warlocks at "..state.place.name.." have 10 seconds to answer. Nobody is booked."
            or "Nobody is ready at "..state.place.name.." right now. Try again in a moment, or pick a busier place.",
            46,344,284,46,13,"muted",WRAPC)
    end
    local pick=state.pick
    btn("ignore",26,466,74,48,"Ignore","card",{size=13,off=not pick,act=function() B.Ignore(pick) end,
        hint=pick and "Hide "..pick.label or "Pick a driver first",tail=pick and " until you undo it in Quiet tools." or nil})
    B.Request(112,466,238,48)
    local draft=B.Draft()
    btn("mode",244,88,106,36,draft and "Draft" or "One click",draft and "pick" or "card",{size=13,act=B.Mode,
        hint=draft and "Draft: you press Enter to send." or "One click sends one whisper."})
    local wait=state.remaining
    local again=btn("findLive",26,521,216,34,wait>0 and "Search again in "..wait.."s" or "Search again",wait==0 and dead and "gold" or "card",
        {size=13,off=wait>0,act=B.Find,offAct=function() U.Message("Searches are 12 seconds apart.") end,
        hint="Clear these results and send one new search."})
    btn("boardStop",250,521,100,34,"Stop","card",{size=13,act=home,hint="Clear the results and go back."})
    U.Message(resting(draft))
    if any and fresh then
        A.Imp("imp",188,cy+38,.78,pick and pick.angle/A.MINUTE or "stand",{letter=true})
    elseif any then A.Imp("imp",188,cy+36,.78,"sleep")
    elseif asking then A.Imp("imp",188,cy+8,0,"jump",{hit=false,spin=true,move="slide"})
    else A.Imp("imp",188,cy+40,.92,"shrug") end
    local cooling=pick and math.ceil(W.Live.Cooling(pick.name,GetTime())) or 0
    U.Tick(function(now)
        local t=now-state.sent
        line(left(t),warn(t))
        if count then count:SetText(math.max(1,math.ceil(B.WINDOW-t))) end
        if timer then
            timer:SetText(words(t))
            timer:SetTextColor(unpack(W.palette[warn(t)=="warn" and "warn" or "muted"]))
        end
        local r=B.State().remaining
        if (r==0)~=(wait==0) then return true end
        if r>0 then again.caption:SetText("Search again in "..r.."s") end
        local c=pick and math.ceil(W.Live.Cooling(pick.name,now)) or 0
        if (c==0)~=(cooling==0) then return true end
        if c>0 and U.controls.requestOff then U.controls.requestOff.caption:SetText("Wait "..c.."s") end
    end)
end

---------------------------------------------------------------------------
-- Ride, window: one page before and after a search
---------------------------------------------------------------------------
local function windowRow(state,slot,row,fresh)
    local y=264+(slot-1)*30
    K.Rect(22,y+29,466,1,"line",{layer="BACKGROUND",z=4,alpha=.7})
    if not row then text("Ignored. Undo it in Quiet tools",30,y,300,29,12,"muted") return end
    local on=row==state.pick
    if on then K.Rect(22,y,466,29,"pick",{layer="BACKGROUND",z=3,alpha=.95}) end
    btn("row"..slot,22,y,366,29,"","bare",{r=0,on=on,act=fresh and function() B.Pick(row) end or function() end,
        hint=row.label,tail=": "..rider(row)..". The gold block is you",draw=function()
            local g=K.Group(22,y,366,29,nil,function()
                text("~"..row.eta.." min",30,y,66,29,14,"accent",BOLD)
                nameOf(row,text(row.label,98,y,106,29,13,"text",{min=12,name=true}),on)
                text(row.queue,206,y,42,29,13,"text",CENTRE)
                text(row.minutes,248,y,40,29,13,"text",CENTRE)
                A.Line("line "..row.name,296,y+9,92,11,row.queue,row.minutes,15)
            end)
            M.Since(row.at,.24,function(k) g.Move(22,y,(.5+.5*k)*(fresh and 1 or .5)) end)
        end})
    btn("ignore"..slot,394,y+2,24,25,"","bare",{off=not fresh,act=function() B.Ignore(row) end,
        hint="Hide "..row.label,tail=" until you undo it in Quiet tools.",draw=function() pic("close",400,y+8,12,12,"muted") end})
    B.RowRequest(slot,row,424,y+2,64,25)
end
local function windowRide(state)
    local searched=state.searched
    local age=searched and GetTime()-state.sent or 0
    local any,asking=state.total>0,searched and age<B.WINDOW
    local fresh=any and age<B.TTL
    local wait=state.remaining
    local p=state.place and state.place.name or "your place"
    W.PlaceField(22,128,206,34,0)
    btn("change",234,128,82,34,"All places","card",{size=13,act=browse,hint="Browse all "..#T.places.." places."})
    local joined=state.connected
    local again=btn("findLive",322,128,166,34,not joined and "Join first" or wait>0 and "Search again in "..wait.."s"
            or searched and "Search again" or "Find drivers","gold",{size=14,off=not joined or wait>0,act=function() find(state) end,
        offAct=joined and function() U.Message("Searches are 12 seconds apart.") end or W.NeedJoin,
        hint="Send one search for "..p..". Nobody is booked."})
    chips(quick(),22,168,26,294,true)
    K.Check("join",joined,322,173,14)
    if joined then text("Test channel joined",342,168,146,26,12,"muted")
    else
        local b=btn("joinBoard",322,168,166,28,"Join test channel","accent",{size=13,act=B.Join,
            hint="Others in it can see your name. Joining never searches."})
        M.Bind("nudge",0,"release",function(v) b.view:ClearAllPoints()
            b.view:SetPoint("TOPLEFT",b,"TOPLEFT",v,0) end,.05)
    end
    text(any and plural(state.answered,"driver").." at "..p or asking and "Asking "..p or "Drivers at "..p,22,206,292,28,20,"text",
        {d=true,min=14,name=true})
    if searched then btn("boardStop",322,207,62,26,"Stop","card",{size=12,act=home,hint="Clear the results."}) end
    K.Rect(22,239,466,1.5,"line",{layer="BACKGROUND",z=3})
    local bar=K.Rect(22,239,1,1.5,"accent",{layer="BACKGROUND",z=5})
    local function left(t) return not searched and 0 or any and (fresh and 1-t/B.TTL or 0) or asking and 1-t/B.WINDOW or 0 end
    local function time(t)
        local k=clip(left(t),0,1)
        bar:SetShown(k>0)
        bar:SetWidth(math.max(.5,466*k))
        bar:SetColorTexture(unpack(W.palette[t>34 and "warn" or "accent"]))
    end
    time(age)
    if asking then M.Every(function(now) time(now-state.sent) return now-state.sent<B.WINDOW end) end
    if any or not searched then
        for _,c in ipairs({{"Wait",30,56},{"Driver",98,100},{"Ahead",206,42,true},{"Each",248,40,true}}) do
            text(c[1],c[2],244,c[3],18,12,"muted",c[4] and CENTRE or nil)
        end
        for q=0,15,5 do
            text(q,296+q/15*92-12,244,24,18,12,"muted",CENTRE)
            K.Rect(296+q/15*92,264,1,any and 180 or 66,"line",{layer="BACKGROUND",z=3,alpha=.55})
        end
    end
    local number,note
    local function words(t)
        if t>=B.TTL then return "Results expired. Search again to see who’s still ready." end
        if t<B.WINDOW then return math.ceil(B.WINDOW-t).."s left for more replies. A request isn’t a booking." end
        return "Fresh for "..math.ceil(B.TTL-t).."s. A request isn’t a booking."
    end
    if any then
        for slot,row in ipairs(state.all) do windowRow(state,slot,row,fresh) end
        if state.pages>1 then
            btn("more",398,446,90,24,state.page<state.pages and (state.total-state.page*6).." more" or "First page","hover",{size=12,
                act=function() B.Page(1) end,hint="The mouse wheel works too."})
            U.wheel=function(d) B.Page(d) end
        end
        note=text(words(age),30,446,364,24,12,age>34 and "warn" or "muted")
    elseif asking then
        local seal=A.Seal(92,350,48,{lit=1})
        local arc=A.Arc(92,350,49)
        arc(1-age/B.WINDOW)
        number=text(math.max(1,math.ceil(B.WINDOW-age)),62,328,60,44,36,"text",HEADC)
        M.Every(function(now)
            local t=now-state.sent
            seal.Turn(t*1.25)
            arc(1-t/B.WINDOW)
            return t<B.WINDOW
        end)
        text("Waiting for drivers",164,316,320,30,21,"text",HEAD)
        text("Ready Warlocks have 10 seconds to answer. Nobody is booked.",164,350,310,40,13,"muted",WRAP)
        U.Tick(function(now) arc(1-(now-state.sent)/B.WINDOW) end)
    elseif searched then
        if A.ImpOn() then A.Imp("impW",92,392,1,"shrug") else A.Seal(92,350,44,{lit=.15}) end
        text("No one answered",164,316,320,30,21,"text",HEAD)
        text("Nobody is ready at "..p.." right now. Try again in a moment, or pick a busier place.",164,348,310,46,13,"muted",WRAP)
    else
        K.Group(22,264,466,70,nil,function()
            A.Line(nil,296,272,92,11,0,3,15)
            A.Line(nil,296,302,92,11,2,3,15)
        end).Move(22,264,.5)
        text("Waits show up here",30,276,240,30,21,"text",HEAD)
        text("Each block is a rider ahead of you. The gold block is your own summon.",30,308,240,40,13,"muted",WRAP)
        K.Rule(22,366,466)
        text("One search asks every driver once. They see your name and destination.",30,374,458,20,12,"muted")
    end
    local draft=B.Draft()
    btn("mode",390,207,98,26,draft and "Draft mode" or "One click",draft and "pick" or "card",{size=12,act=B.Mode,
        hint=draft and "Draft: you press Enter to send." or "One click sends one whisper."})
    text("Practice",22,476,100,18,12,"accent",BOLD)
    text("Tools",210,476,100,18,12,"muted")
    btn("Drivers",22,496,88,32,"Driver list","card",{size=13,act=function() W.Show("Drivers") end,hint="Practice. Simulated drivers, try a decline."})
    btn("practice",116,496,88,32,"Lesson","card",{size=13,act=function() W.Lesson() end,hint="Practice. The six-step pickup lesson."})
    btn("goLive",210,496,88,32,"Whispers","card",{size=13,act=W.Whispers,hint="Private offers. Listening starts only when you turn it on."})
    btn("quiet",304,496,90,32,"Quiet tools","card",{size=13,act=function() U.Sheet("Quiet") end,hint="Do not disturb, quiet mode and ignored players."})
    askButton(400,496,88,32,"pick")
    U.Message(not joined and "Join the test channel, then find drivers." or resting(draft))
    U.Tick(function(now)
        local s=B.State()
        if s.connected~=joined or (s.remaining==0)~=(wait==0) then return true end
        if s.remaining>0 and joined then again.caption:SetText("Search again in "..s.remaining.."s") end
        if not searched then return end
        local t=now-state.sent
        if not asking or W.ReduceMotion() then time(t) end
        if number then number:SetText(math.max(1,math.ceil(B.WINDOW-t))) end
        if note then
            note:SetText(words(t))
            note:SetTextColor(unpack(W.palette[t>34 and "warn" or "muted"]))
        end
        for slot,row in ipairs(state.all) do
            local b=row and U.controls["requestOff"..slot]
            if b and fresh then
                local c=math.ceil(W.Live.Cooling(row.name,now))
                if c==0 and now-row.at>=B.HOLD then return true end
                if c>0 then b.caption:SetText("Wait "..c.."s") end
            end
        end
    end)
end

---------------------------------------------------------------------------
-- Your request. Kept in memory until Done. It never claims more than "sent".
---------------------------------------------------------------------------
local function asked()
    local a=B.Ask()
    U.View("Asked")
    local square=U.Square()
    local now=GetTime()
    local first=a.label:match("^%S+")
    local draft=a.draft and not a.seen and now<(a.untilTime or 0)
    local line="“"..W.Services.Line(a.place).."”"
    local steps={
        {draft and "Press Enter in WoW chat" or a.seen and "Your whisper is in chat" or "Look for your whisper",
            draft and "That sends it. Escape throws it away." or a.seen and "It left your game. That’s all Wuber knows." or "Not there? Try Draft mode."},
        {first.." whispers back","Wuber can’t see it. Read it in chat."},
        {"They invite you by hand","Then accept the summon in WoW."}}
    U.Title("Your request")
    local timer
    local function done() B.ClearAsk() V.asked=nil U.dir=-1 U.Draw("Cleared here. Nothing is cancelled in WoW.") end
    local function back() V.asked=nil U.dir=-1 U.Draw() end
    if square then
        card(22,168,220,210)
        text(draft and "Draft for" or "You asked",36,176,190,20,13,"accent",BOLD)
        text(a.label,36,196,194,30,21,"text",{d=true,min=14,name=true})
        text("for a summon to "..a.place.name,36,226,194,20,13,"muted",{name=true})
        K.Rule(36,254,192)
        text("~"..a.eta.." min",36,262,108,26,19,"accent",BOLD)
        text("the wait they gave",36,286,112,18,12,"muted")
        timer=text(mmss(now-a.at),156,262,70,26,19,"text",BOLD)
        text(draft and "since opening" or "since asking",156,286,80,18,12,"muted")
        A.Line(nil,36,318,186,14,a.queue,a.minutes,15)
        text("Gold is your own summon",36,340,190,20,12,"muted")
        card(22,388,220,54,{col="pick"})
        text(line,36,390,196,50,13,"text",WRAP)
        text("Now watch your WoW chat",266,168,222,26,18,"text",HEAD)
        for i,s in ipairs(steps) do
            local y,ok=204+(i-1)*72,i==1 and a.seen or false
            K.Fill(266,y+6,28,28,3,ok and "pick" or "card")
            if not ok then text(i,266,y+6,28,28,14,"accent",BOLDC) end
            K.Check("seen"..i,ok,272,y+12,16)
            text(s[1],306,y,182,20,14,"text",{b=true,name=true})
            text(s[2],306,y+20,182,34,12,"muted",WRAP)
        end
        btn("askDone",22,494,108,34,"Done","card",{act=done,hint="Clears this page. It cancels nothing in WoW."})
        btn("askBack",318,494,170,34,"Back to drivers","accent",{act=back,hint="See the other drivers, or search again."})
    else
        card(26,90,324,132,{r=18})
        A.Seal(76,140,36,{lit=.6,clock=1,z=-8})
        A.SmallHand(76,140,A.Angle(a.eta))
        text(draft and "DRAFT FOR" or "YOU ASKED",126,98,200,18,12,"accent",BOLD)
        text(a.label,126,115,214,30,23,"text",{d=true,min=15,name=true})
        text("for a summon to "..a.place.name,126,145,214,18,13,"muted",{name=true})
        K.Rule(40,180,296)
        text("~"..a.eta.." min",40,184,120,22,17,"accent",BOLD)
        text("the wait they gave",40,202,140,16,12,"muted")
        timer=text(mmss(now-a.at),196,184,100,22,17,"text",BOLD)
        text(draft and "since you opened it" or "since you asked",196,202,140,16,12,"muted")
        card(26,232,324,46,{col="pick",r=13})
        pic("chat",38,245,20,20,"accent")
        text(line,68,233,274,44,14,"text",WRAP)
        text("Now watch your WoW chat",26,288,324,24,18,"text",HEAD)
        for i,s in ipairs(steps) do
            local y,ok=318+(i-1)*46,i==1 and a.seen or false
            K.Fill(27,y+6,28,28,14,ok and "pick" or "card")
            if not ok then text(i,27,y+6,28,28,14,"accent",BOLDC) end
            K.Check("seen"..i,ok,33,y+12,16)
            text(s[1],66,y+1,i>1 and 216 or 280,20,14,"text",{b=true,name=true})
            text(s[2],66,y+20,i>1 and 224 or 280,18,12,"muted")
        end
        A.Imp("impA",318,452,.72,"chat",{hint="He’s pointing at your WoW chat."})
        btn("askDone",26,466,108,48,"Done","card",{act=done,hint="Clears this page. It cancels nothing in WoW."})
        btn("askBack",146,466,204,48,"Back to drivers","accent",{act=back,hint="See the other drivers, or search again."})
    end
    U.Message("This isn’t a booking. It stays until you tap Done or reload.")
    U.Tick(function(t)
        timer:SetText(mmss(t-a.at))
        return draft and t>=(a.untilTime or 0)
    end)
end

---------------------------------------------------------------------------
-- The pages
---------------------------------------------------------------------------
function pages.Home()
    V.place=V.place or quick()[1]
    V.query=V.query or V.place.name
    if V.asked and B.Ask() then return asked() end
    V.asked=nil
    local state=B.State()
    U.View("Where to")
    if U.Square() then windowRide(state) return end
    local big,_,eyes=phoneHome(state)
    U.Message("Wuber RX3 "..W.VERSION..". Private test.")
    watchIdle(state,big and function(s) big:SetText(s.."s") end,eyes)
end
function pages.Board()
    if V.asked and B.Ask() then return asked() end
    V.asked=nil
    local state=B.State()
    if not state.searched then return pages.Home() end
    U.View("Where to")
    if U.Square() then windowRide(state) else phoneDrivers(state) end
end
-- All places. Picking one sends nothing and goes back to where you were.
function pages.Ride()
    local square=U.Square()
    local x,y,w,bottom=U.Area(true)
    local list={}
    for _,p in ipairs(T.Search(V.query or "")) do
        if not V.only or W.db.favourites[p.name] then list[#list+1]=p end
    end
    local function leave() V.query=V.place and V.place.name W.Show(V.from or "Home") end
    U.Title("All places",leave)
    K.Field("query",x,y,w,40,V.query or "",{icon="search",empty="Name, zone or nickname",max=70,hint="Press Enter to pick a single match.",
        changed=function(s)
            s=s:gsub("[%c|]","")
            if s~=V.query then V.query,V.page=s,1 U.Later() end
        end,
        submit=function()
            local p,why=B.Resolve(V.query)
            if p then W.Pick(p) else U.Draw(why) end
        end})
    local step=square and 28 or 36
    local per=math.floor((bottom-(square and 34 or 54)-y-70)/step)
    local last=math.max(1,math.ceil(#list/per))
    V.page=clip(V.page or 1,1,last)
    local title=#list==0 and (V.only and "No favourites yet" or "No place by that name") or plural(#list,V.only and "favourite" or "place")
    text(title,x,y+46,200,22,12,"muted")
    if last>1 then text("Page "..V.page.." of "..last,x+w-140,y+46,140,22,12,"muted",RIGHT) end
    for i=1,per do
        local p=list[(V.page-1)*per+i]
        if p then
            local top=y+70+(i-1)*step
            local on=p==V.place
            btn("route"..i,x,top,w,step-3,"",on and "pick" or "bare",{r=10,on=on,act=function() W.Pick(p) end,
                hint=p.name..": "..(p.kind or "place")..(p.zone and p.zone~=p.name and " in "..p.zone or ""),draw=function()
                    local cy=top+(step-3)/2-12
                    local kind=(p.kind or "place"):gsub("^%l",string.upper)
                    text(p.name,x+12,cy,w*.56,22,14,on and "accent" or "text",{b=true,name=true})
                    text(p.zone==p.name and kind or p.zone or kind,x+w*.6,cy,w*.36,22,12,"muted",{al="r",name=true})
                end})
        end
    end
    if #list==0 then A.Imp("impP",x+w/2,y+200,.9,"shrug") end
    local function turn(d) V.page=clip(V.page+d,1,last) U.Draw() end
    if last>1 then U.wheel=turn end
    local half=(w-12)/2
    local place=V.place
    local saved=place and W.db.favourites[place.name]
    local tools={
        {"saved","Favourites",function() V.only,V.page=not V.only,1 V.query="" U.Draw() end,"Only the places you starred.",V.only},
        {"here","My location",function()
            local p=T.Here()
            if p then W.Pick(p) else U.Message("Your position is unavailable. Pick a place from the list.") end
        end,"Uses your zone. It’s never sent."},
        {"map","Map",function() local _,msg=T.Pin(place) U.Message(msg) end,place and "A small private map of "..place.name.."." or "Pick a place first."},
        {"star",saved and "Unstar" or "Star",function()
            if not place then U.Message("Pick a place first.") return end
            W.db.favourites[place.name]=not saved or nil
            U.Draw(saved and "Removed from favourites." or place.name.." is a favourite.")
        end,place and (saved and "Remove " or "Save ")..place.name or "Pick a place first."}}
    local ty=square and bottom-32 or 521
    local tx=square and x+196 or x
    local tw=square and {76,82,46,54} or {86,92,60,68}
    for i,t in ipairs(tools) do
        btn(t[1],tx,ty,tw[i],square and 32 or 34,t[2],t[5] and "pick" or "card",{size=12,act=t[3],hint=t[4],on=t[5]})
        tx=tx+tw[i]+(square and 4 or 6)
    end
    local nav=square and {x,bottom-32,92,32,98} or {x,bottom-46,half,48,half+12}
    btn("prev",nav[1],nav[2],nav[3],nav[4],"Previous","card",{off=V.page<2,act=function() turn(-1) end,size=square and 13 or 14})
    btn("next",nav[1]+nav[5],nav[2],nav[3],nav[4],"Next","card",{off=V.page>=last,act=function() turn(1) end,size=square and 13 or 14})
    U.Message("Picking a place sends nothing.")
end
-- From the list, or Map and My location: set it and go back. Never searches.
function W.Pick(p)
    T.ClearPin()
    V.place,V.query,V.only=p,p.name,false
    B.Unconfirm()
    U.dir=-1
    W.Show(V.from or "Home",p.name.." is set. Nothing was sent.")
end
