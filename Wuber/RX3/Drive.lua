-- SPDX-License-Identifier: GPL-3.0-only
-- Module: RX3.Drive
-- Setting up, the shift, and how it ended, in both layouts. This only draws.
-- RX3.Network runs the shift and RX3.Live keeps the riders' requests.
local _, W = ...
W.Module("RX3.Drive", {"RX3.Ride","RX3.Live","RX3.Network","RX3.Art"})
local B, U, K, A, M, V, L, pages = W.Board, W.UI, W.Kit, W.Art, W.Motion, W.view, W.Live, W.Pages
local text,btn,pic,card = K.Text,K.Btn,K.Pic,K.Card
local BOLD,BOLDC,HEAD,HEADC={b=true},{b=true,al="c"},{d=true},{d=true,al="c"}
local CENTRE,RIGHT,WRAP={al="c"},{al="r"},{wrap=true}
local CHANNEL="WuberRX3PvE"
local function plural(n,one) return n.." "..one..(n==1 and "" or "s") end
local function quiet() U.Sheet("Quiet") end
local QUIET="Do not disturb, quiet mode and ignored players."

---------------------------------------------------------------------------
-- Set up
---------------------------------------------------------------------------
-- One thing at a time, in the order you'd fix them.
local function missing(s)
    if s.ready.shards and s.ready.shards<1 then return "You need a Soul Shard" end
    if not s.ready.eligible then return s.ready.reason end
    if not s.connected then return "Join the channel first" end
    if not s.ready.confirmed then return "Confirm you’re ready first" end
end
local function queueStep(d) B.Adjust(d,0) end
local function paceStep(d) B.Adjust(0,d) end
local function chip(part,x,y,w,h)
    card(x,y,w,h,{r=12})
    text(part.title,x+10,y+3,w-26,18,12,"muted")
    text(part.text,x+10,y+h-24,w-26,18,13,part.ok and "text" or "warn",{b=true,min=11})
    K.Check("part "..part.title,part.ok,x+w-20,y+h/2-7,14)
    if not part.ok then text("!",x+w-22,y+h/2-11,18,22,18,"warn",BOLDC) end
end
-- The tick fills the button from wherever you tapped it.
local function confirm(s,x,y,w,h)
    local on=s.ready.confirmed
    local able=s.ready.eligible
    local C=W.palette
    btn("confirmReady",x,y,w,h,"","card",{r=14,on=on,hint="Ritual ready, right spot, two helpers with you.",
        act=function()
            if able then B.Confirm() else U.Message(s.ready.shards==0 and "You need a Soul Shard in your bags." or s.ready.reason) end
        end,draw=function(_,b)
            local lit=K.Mix(C.pick,C.accent,C.light and 0 or .1)
            local face=h-b.drop
            local fill=K.Fill(x,y,w,face,K.Radius(14),lit,nil,{layer="BACKGROUND",z=4})
            local fx,fy=x+(b.tapX or 28),y+(b.tapY or h/2)
            local disc,move
            K.Group(x+2,y+2,w-4,face-4,{clip=true},function()
                disc=pic(nil,fx,fy,1,1,lit,{file="circle",layer="BACKGROUND"})
                move=K.Mover(disc,0,0)
            end)
            -- A disc spreads from the tap. Once it covers the button the shape itself is lit.
            M.Bind("confirmed",on and 1 or 0,"slide",function(k)
                k=math.max(0,math.min(1,k))
                fill:SetShown(k>=.97)
                if k>=.97 then W.Phone.Ramp(fill,lit,lit) end
                if k<.02 or k>=.97 then disc:SetAlpha(0) return end
                local r=(w+20)*k
                disc:SetAlpha(1)
                move(fx-r,fy-r,2*r,2*r)
            end,.004)
            -- One step above the disc, so the words stay readable while it spreads.
            K.Group(x,y,w,face,{up=2},function()
                local cy=y+face/2
                pic("ring",x+13,cy-13,26,26,on and "accent" or "muted")
                K.Check("confirm",on,x+18,cy-8,16)
                text(on and "Ready confirmed" or "I’m ready to summon",x+50,cy-20,w-60,21,16,not able and "muted" or on and "accent" or "text",BOLD)
                text("Ritual ready, right spot, 2 helpers with me",x+50,cy+1,w-58,18,12,"muted")
            end)
        end})
end
local function checklist() V.eats.page="bag" V.kind=V.kind=="summon" and "water" or V.kind W.Show("Eats") end
-- The dial: one arc per rider ahead, then the next rider in gold. 15 minutes round.
local function dial(s)
    local cx,cy,r=188,206,61
    A.Seal(cx,cy,60,{lit=.45,clock=1})
    local _,bars=A.Arc(cx,cy,r,true)
    local fit=(s.eta>15 and 15/s.eta or 1)*A.MINUTE/(math.pi/30)
    local C=W.palette
    local ahead,mine=K.Mix(C.accent,C.bg,C.light and .2 or .22),K.Colour("you")
    local gaps,was={},{}
    for i=0,9 do
        local t=pic(nil,0,0,13.4,13.4,C.bg,{z=-2,alpha=0,file="RX3Next\\arc_gap"})
        t.turned=true
        gaps[i]={t,K.Mover(t,0,0)}
    end
    -- Riders and minutes are two springs, so the arcs sweep to a new wait.
    local queue,minutes=s.queue,s.minutes
    local function sweep()
        local per=minutes*fit
        local last=(queue+1)*per
        for i=1,60 do
            local at=i-.5
            local state=at>last and 0 or math.floor(at/per)<queue-.001 and 1 or 2
            if was[i]~=state then
                was[i]=state
                local c=state==1 and ahead or mine
                bars[i]:SetVertexColor(c[1],c[2],c[3],1)
                bars[i]:SetShown(state>0)
            end
        end
        for i=0,9 do
            local a=i*per*math.pi/30
            gaps[i][1]:SetAlpha(i<=queue+.5 and 1 or 0)
            if i<=queue+.5 then
                local x,y=A.On(cx,cy,r,a)
                gaps[i][2](x-6.7,y-6.7)
                gaps[i][1]:SetRotation(-a)
            end
        end
    end
    M.Bind("dial q",s.queue,"slide",function(v) queue=v sweep() end,.004)
    M.Bind("dial m",s.minutes,"slide",function(v) minutes=v sweep() end,.004)
    K.Num("eta",s.eta,cx-40,cy-30,80,42,36,"text",HEAD)
    text("min for the",cx-45,cy+9,90,16,12,"muted",CENTRE)
    text("next rider",cx-45,cy+23,90,16,12,"muted",CENTRE)
end
local function side(key,x,title,v,lo,hi,step)
    card(x,142,92,130,{r=16})
    text(title,x+4,148,84,20,12,"muted",CENTRE)
    K.Num(key.."N",v,x+10,168,72,42,30,"accent",HEAD)
    for i,d in ipairs({-1,1}) do
        local bx=x+6+(i-1)*42
        btn(key..(d<0 and "Less" or "More"),bx,220,38,42,"","hover",{r=11,act=function() step(d) end,
            off=d<0 and v<=lo or d>0 and v>=hi,offAct=function() U.Message("That’s as far as it goes.") end,
            hint=title..(d<0 and ": one less" or ": one more"),draw=function(c) K.Sign(bx+19,239.5,c,d>0) end})
    end
end
local function online(s,x,y,w,h,size)
    local why=missing(s)
    btn("online",x,y,w,h,why or "Go online","gold",{size=size,off=why~=nil,act=B.Online,
        offAct=function() if s.ready.eligible and not s.connected then W.NeedJoin() else U.Message(why..".") end end,
        hint="Share your wait with matching riders for up to 15 minutes."})
end
local function phoneSetup(s)
    U.Title("Drive")
    W.PlaceField(26,88,324,38,0,"Where you’re summoning to")
    dial(s)
    side("queue",26,"Riders ahead",s.queue,0,9,queueStep)
    side("pace",258,"Minutes each",s.minutes,1,10,paceStep)
    for i,part in ipairs(s.parts) do chip(part,26+(i-1)*110,282,104,44) end
    confirm(s,26,334,324,58)
    W.JoinRow(s.connected,26,400,324,46)
    online(s,26,466,324,48,15)
    btn("goLive",26,521,104,34,"Whispers","card",{size=12,act=W.Whispers,hint="The private inbox. Listening starts only when you turn it on."})
    btn("quiet",136,521,104,34,"Quiet tools","card",{size=12,act=quiet,hint=QUIET})
    btn("checklist",246,521,104,34,"Checklist","card",{size=12,act=checklist,hint="The food and water in your bags, for a Mage run."})
end
local function windowSetup(s)
    W.PlaceField(22,128,300,34,0,"Where you’re summoning to")
    K.Check("join",s.connected,334,138,14)
    if s.connected then text("Test channel joined",354,128,134,34,12,"muted")
    else
        local b=btn("joinBoard",328,128,160,34,"Join test channel","accent",{size=13,act=B.Join,hint="Others in it can see your name."})
        M.Bind("nudge",0,"release",function(v) b.view:ClearAllPoints() b.view:SetPoint("TOPLEFT",b,"TOPLEFT",v,0) end,.05)
    end
    for i,part in ipairs(s.parts) do chip(part,22+(i-1)*157,172,152,44) end
    text("Your line",22,226,200,30,20,"text",HEAD)
    K.Num("eta",s.eta,238,224,64,34,27,"accent",{d=true,al="r"})
    text("min for the next rider",310,228,178,28,14,"text",BOLD)
    for _,q in ipairs({{"queue",22,"Riders ahead",s.queue,0,9,queueStep},{"pace",258,"Minutes each",s.minutes,1,10,paceStep}}) do
        card(q[2],262,230,42)
        text(q[3],q[2]+12,262,100,42,13,"text")
        K.Stepper(q[1],q[2]+112,266,112,34,q[4],{name=q[3],lo=q[5],hi=q[6],size=17,step=q[7]})
    end
    local most=math.max(15,math.ceil(s.eta/5)*5)
    local step=most>50 and 20 or most>25 and 10 or 5
    A.Line(nil,30,318,446,20,s.queue,s.minutes,most,"line w")
    for q=0,most,step do text(q,30+q/most*446-15,341,30,16,12,"muted",CENTRE) end
    K.Rect(30,363,9,9,A.LineColour(),{layer="ARTWORK"})
    text("Riders in line",44,359,90,16,12,"muted")
    K.Rect(136,363,9,9,"you",{layer="ARTWORK"})
    text("The next rider",150,359,100,16,12,"muted")
    confirm(s,22,388,466,56)
    online(s,288,494,200,34,14)
    btn("goLive",22,494,82,34,"Whispers","card",{size=12,act=W.Whispers,hint="The private inbox. Listening starts only when you turn it on."})
    btn("quiet",110,494,82,34,"Quiet tools","card",{size=12,act=quiet,hint=QUIET})
    btn("checklist",198,494,82,34,"Checklist","card",{size=12,act=checklist,hint="The food and water in your bags, for a Mage run."})
end

---------------------------------------------------------------------------
-- The shift
---------------------------------------------------------------------------
local function ago(s) return s<60 and math.max(0,math.floor(s)).."s ago" or math.floor(s/60).." min ago" end
local DUTY_HINT={"Answer matching searches.","Pause. New searches skip you.","Pause. New searches skip you.",
    "Do not disturb. Pauses everything, and stays on next time."}
local function duties()
    local out={}
    for i,name in ipairs(L.DUTIES) do out[i]={"duty"..i,name,DUTY_HINT[i],function() L.SetShift(i) end} end
    return out
end
-- A status line under a name: what you did, or what to do next.
local function status(r)
    if r.replied then return r.lined and "In your line" or "You answered in chat","muted" end
    if r.drafted then return "Press Enter in WoW chat","accent" end
end
local function buttons(slot,r,x1,x2,y,w1,w2,h)
    local name=r.label
    if not r.replied then
        btn("accept"..slot,x1,y,w1,h,"Accept","accent",{size=13,act=function() L.Accept(r.row) end,
            hint="Drafts a reply. Press Enter in chat to send it."})
    elseif not r.lined then
        btn("accept"..slot,x1,y,w1,h,"Add to line","pick",{size=12,tc="accent",act=function() L.AddToLine(r.row) end,
            hint="Adds one rider ahead, so new waits stay honest."})
    else K.Check("lined"..slot,true,x1+w1/2-8,y+h/2-9,16) end
    btn("dismiss"..slot,x2,y,w2,h,r.replied and "Done" or "Dismiss",U.Square() and "card" or "hover",{size=13,act=function() L.Dismiss(r.row) end,
        hint="Takes "..name.." off this list. Nothing is sent."})
end
local function phoneRider(slot,r,lines)
    local y=284+(slot-1)*58
    local words,c=status(r)
    local g=K.Group(26,y,324,52,nil,function()
        card(26,y,324,51,{r=13})
        text(r.label,38,y+5,146,22,14,"text",{b=true,min=12,name=true})
        local sub=text(words or "Asked "..ago(GetTime()-r.at),38,y+25,148,18,12,c or "muted")
        if not r.replied then
            K.Rect(38,y+47,300,1.5,"line",{z=1})
            local bar=K.Rect(38,y+47,300,1.5,"accent",{z=2})
            lines[#lines+1]=function(now)
                local k=math.max(0,1-(now-r.at)/90)
                bar:SetWidth(math.max(.5,300*k))
                bar:SetColorTexture(unpack(W.palette[k<.25 and "warn" or "accent"]))
                if not words then sub:SetText("Asked "..ago(now-r.at)) end
            end
        end
    end)
    M.Since(r.at,.28,function(k) g.Move(26,y+10*(1-M.Out(k)),.5+.5*M.Smooth(k)) end)
    buttons(slot,r,188,272,y+6,80,70,36)
end
local function windowRider(slot,r,lines)
    local y=282+(slot-1)*38
    local words,c=status(r)
    if r.replied and not r.lined then words,c="Answered","accent" elseif r.lined then c="accent" elseif r.drafted then words="Press Enter" end
    local g=K.Group(22,y,466,38,nil,function()
        text(r.label,30,y,154,37,14,"text",{b=true,min=12,name=true})
        local when=text(ago(GetTime()-r.at),190,y,64,37,12,"muted")
        text(words or "Waiting",256,y,72,37,12,c or "text")
        K.Rule(22,y+37,466,.7)
        lines[#lines+1]=function(now) when:SetText(ago(now-r.at)) end
    end)
    M.Since(r.at,.28,function(k) g.Move(22,y,.5+.5*k) end)
    buttons(slot,r,330,412,y+4,76,76,30)
end
-- A dismissed row fades where it was. The others never move.
local function leaving(q,square)
    local y=square and 282+(q.slot-1)*38 or 284+(q.slot-1)*58
    local x=square and 22 or 26
    local g=K.Group(x,y,square and 466 or 324,square and 38 or 52,nil,function()
        if not square then card(26,y,324,51,{r=13}) end
        text(q.label,square and 30 or 38,square and y or y+5,square and 154 or 146,square and 37 or 22,14,"text",{b=true,min=12,name=true})
    end)
    M.Since(q.at,.18,function(k) g.Move(x,y,1-k) end)
end
function pages.Shift()
    local s,riders=B.Setup(),L.Riders()
    U.View("Shift")
    local square=U.Square()
    local paused=L.ShiftDuty()~=1
    local lines={}
    local function left(now) return math.max(0,B.SHIFT-(now-s.started)) end
    local now=GetTime()
    local mins=math.ceil(left(now)/60)
    local place=s.place.name
    local gone=function() B.End("stop") end
    local pagesN=riders.pages
    local many=pagesN>1
    local function turn(d) L.TurnPage(d) end
    if many then U.wheel=turn end
    local eyes
    if square then
        text(place,22,126,276,30,21,"text",{d=true,min=14,name=true})
        text(mins.." min left in your shift",300,126,188,30,13,left(now)<120 and "warn" or "muted",RIGHT)
        K.Rect(22,160,466,4,"line",{layer="BACKGROUND",z=3})
        local bar=K.Rect(22,160,466,4,"accent",{layer="BACKGROUND",z=4})
        lines[#lines+1]=function(t)
            bar:SetWidth(math.max(.5,466*left(t)/B.SHIFT))
            bar:SetColorTexture(unpack(W.palette[left(t)<120 and "warn" or "accent"]))
        end
        for _,q in ipairs({{"queue",22,"Ahead",s.queue,0,9,queueStep},{"pace",178,"Min each",s.minutes,1,10,paceStep}}) do
            card(q[2],174,150,38)
            text(q[3],q[2]+8,174,59,38,12,"muted")
            K.Stepper(q[1],q[2]+66,177,80,32,q[4],{name=q[3],lo=q[5],hi=q[6],size=16,step=q[7],less="New searches see it at once",more="New searches see it at once"})
        end
        text("~"..s.eta.." min",340,174,148,20,16,paused and "muted" or "accent",BOLD)
        text("for the next rider",340,193,148,18,12,"muted")
        K.Segment("duty",22,222,466,32,duties(),L.ShiftDuty())
        for _,c in ipairs({{"Rider",30},{"Asked",190},{"Status",256}}) do text(c[1],c[2],262,100,18,12,"muted") end
        K.Rule(22,281,466)
        for slot,r in pairs(riders.rows) do windowRider(slot,r,lines) end
        if riders.left and not riders.rows[riders.left.slot] then leaving(riders.left,true) end
        if riders.count==0 then
            eyes=A.Imp("impI",92,412,1,paused and "sleep" or "stand",{eyes=not paused,hint=paused and "Resting while you’re paused." or "He’ll hop when a rider asks."})
            text(paused and "You’re paused" or "Waiting for riders",164,340,320,30,21,"text",HEAD)
            text(paused and "New searches skip you and your list is cleared. Your shift clock keeps running."
                or "A rider’s whisper shows up here: “"..W.Services.Line(s.place).."”",164,372,310,44,13,"muted",WRAP)
        end
        btn("endShift",22,494,96,34,"End shift","card",{size=13,act=gone,hint="Go offline and see your shift."})
        btn("quiet",124,494,96,34,"Quiet tools","card",{size=13,act=quiet,hint="Opens on top. Your shift keeps running."})
        btn("tidy",226,494,96,34,many and "Page "..riders.page.."/"..pagesN or "Close gaps","card",{size=13,off=not many and not riders.gap,
            act=many and function() turn(1) end or L.CloseGaps,hint="Rows never move by themselves."})
        btn("oneDone",328,494,160,34,s.queue>0 and "One rider done" or "Nobody in line","gold",{size=14,off=s.queue==0,
            act=function() queueStep(-1) end,hint="Takes one rider off your line. New searches see the shorter wait."})
    else
        U.Title("Your shift")
        card(26,90,324,84,{r=18})
        local ring=A.Arc(70,131,28,true,"line")
        local new=now-s.started<.5 and not M.Has("ring")
        M.Bind("ring",1,"soft",function(v) ring(v*left(now)/B.SHIFT,left(now)<120 and "warn" or "accent") end,.004)
        if new then M.Kick("ring",0,0,"soft",1) end
        text(mins,46,106,48,26,21,"text",HEADC)
        text("min left",40,129,60,16,12,"muted",CENTRE)
        text(place,112,96,226,24,17,"text",{b=true,min=13,name=true})
        text("New riders wait about "..s.eta.." min",112,119,226,20,14,paused and "muted" or "accent",BOLD)
        for i=0,9 do
            local p=A.Person(119+i*14,152,1.5,i<s.queue and "accent" or "you")
            local move=K.Mover(p,0,0)
            M.Bind("head"..i,i<=s.queue and 1 or 0,"pop",function(v)
                if v<.03 then p:SetAlpha(0) return end
                p:SetAlpha(1)
                move(119+i*14-8.7*v,152-8.7*v,17.4*v,17.4*v)
            end,.01)
        end
        for _,q in ipairs({{"queue",26,"Ahead",s.queue,0,9,queueStep},{"pace",192,"Min each",s.minutes,1,10,paceStep}}) do
            card(q[2],182,158,44,{r=13})
            text(q[3],q[2]+9,182,58,44,12,"muted")
            K.Stepper(q[1],q[2]+66,186,88,36,q[4],{name=q[3],lo=q[5],hi=q[6],size=17,step=q[7],less="New searches see it at once",more="New searches see it at once"})
        end
        K.Segment("duty",26,234,324,40,duties(),L.ShiftDuty())
        for slot,r in pairs(riders.rows) do phoneRider(slot,r,lines) end
        if riders.left and not riders.rows[riders.left.slot] then leaving(riders.left) end
        if riders.count==0 then
            if A.ImpOn() then
                eyes=A.Imp("impI",188,382,.92,paused and "sleep" or "stand",{eyes=not paused,hint=paused and "Resting while you’re paused." or "He’ll hop when a rider asks."})
            else pic(paused and "pause" or "clock",168,322,40,40,"muted") end
            text(paused and "You’re paused" or "Waiting for riders",26,392,324,28,20,"text",HEADC)
            text(paused and "New searches skip you. Your shift clock keeps running." or "A rider’s whisper shows up here.",16,420,344,20,13,"muted",CENTRE)
        end
        btn("endShift",26,466,104,48,"End shift","card",{act=gone,hint="Go offline and see your shift."})
        btn("oneDone",142,466,208,48,s.queue>0 and "One rider done" or "Nobody in line","gold",{off=s.queue==0,
            act=function() queueStep(-1) end,hint="Takes one rider off your line. New searches see the shorter wait."})
        btn("quiet",26,521,159,34,"Quiet tools","card",{size=13,act=quiet,hint="Opens on top. Your shift keeps running."})
        btn("tidy",191,521,159,34,many and "Page "..riders.page.." of "..pagesN or "Close the gaps","card",{size=13,off=not many and not riders.gap,
            act=many and function() turn(1) end or L.CloseGaps,hint="Rows never move by themselves."})
    end
    for _,fn in ipairs(lines) do fn(now) end
    U.Message(paused and "Tap Available to answer searches again." or "Accept drafts a reply. You press Enter and invite by hand.")
    U.Tick(function(t)
        if math.ceil(left(t)/60)~=mins or left(t)<120 and left(now)>=120 then return true end
        for _,fn in ipairs(lines) do fn(t) end
        if eyes then eyes() end
    end)
end

---------------------------------------------------------------------------
-- How it ended
---------------------------------------------------------------------------
local REASON={time={"Your 15 minutes are up","Shifts end so riders never see an old wait."},
    escape={"You closed Wuber","Closing it takes you offline."},
    combat={"You entered combat","Wuber closes in combat."},
    summon={"A summon popup opened","Wuber closed so you could answer it."},
    area={"You changed area","Go back to your spot to check in again."},
    stop={"You went offline","New searches can’t find you now."},
    dead={"You died","Wuber closes when you die."},
    world={"You left the world","Loading screens end a shift."}}
local function endedPage(e)
    U.View("Ended")
    local r=REASON[e.why] or {"Your shift ended",(e.words or "Something changed")..(e.words and not e.words:find("%p$") and "." or "")}
    U.Title("Shift ended")
    local square=U.Square()
    local stats={{e.minutes,e.minutes==1 and "minute online" or "minutes online"},{e.asked,e.asked==1 and "request" or "requests"},
        {e.answered,"answered"}}
    local function count(n,x,y,w,h,size)
        local t=text(n,x,y,w,h,size,"text",HEADC)
        M.Run("ended",.6,.1,function(k) t:SetText(math.floor(n*M.Out(k)+.5)) end)
    end
    local joined=B.Connected()
    local notes={{e.open>0 and "chat" or "check",e.open>0 and plural(e.open,"rider").." never got an answer" or "No one is waiting on you",
            e.open>0 and "Their whispers are still in your WoW chat." or "Every request was answered or dismissed.",e.open>0 and "warn" or "accent"},
        {"speaker",joined and "You’re still in the test channel" or "You’re not in the test channel",
            joined and "Type /leave "..CHANNEL.." to leave it." or "Join it again before your next shift.","accent"}}
    local function done() B.ClearEnded() U.dir=-1 U.Draw() end
    local function again() B.ClearEnded() U.dir=-1 U.Draw("Same place, queue and pace. Confirm you’re ready again.") end
    if square then
        card(22,168,466,74)
        if A.ImpOn() then A.Imp("impE",64,236,.74,e.why=="time" and "cheer" or "stand") else pic("clock",48,188,32,32,"accent") end
        text(r[1],110,178,360,30,20,"text",HEAD)
        text(r[2],110,208,360,20,13,"muted")
        for i,q in ipairs(stats) do
            local x=22+(i-1)*157
            card(x,252,152,66)
            count(q[1],x,256,152,36,27)
            text(q[2],x,291,152,18,12,"muted",CENTRE)
        end
        for i,q in ipairs(notes) do
            local y=328+(i-1)*60
            card(22,y,466,52)
            pic(q[1],36,y+15,22,22,q[4])
            text(q[2],74,y+6,400,22,14,"text",BOLD)
            text(q[3],74,y+27,400,18,12,"muted")
        end
        btn("endDone",22,494,108,34,"Done","card",{act=done})
        btn("endAgain",318,494,170,34,"Check in again","gold",{act=again,hint="Same place, queue and pace. You confirm again."})
    else
        card(26,90,324,148,{r=18})
        -- What was left of the shift runs out while the totals count up.
        local ring=A.Arc(188,136,34,true,"line")
        M.Run("ended",.6,.1,function(k) ring(e.left*(1-M.Smooth(k)),"accent") end)
        if A.ImpOn() then A.Imp("impE",188,168,.66,e.why=="time" and "cheer" or "stand") else pic("clock",172,120,32,32,"accent") end
        text(r[1],36,176,304,28,20,"text",HEADC)
        text(r[2],36,204,304,20,13,"muted",CENTRE)
        for i,q in ipairs(stats) do
            local x=26+(i-1)*110
            card(x,248,104,68)
            count(q[1],x+4,253,96,36,28)
            text(q[2],x+4,289,96,18,12,"muted",CENTRE)
        end
        for i,q in ipairs(notes) do
            local y=326+(i-1)*62
            card(26,y,324,54)
            pic(q[1],38,y+16,22,22,q[4])
            text(q[2],72,y+7,268,22,14,"text",BOLD)
            text(q[3],72,y+28,268,18,12,"muted")
        end
        btn("endDone",26,466,104,48,"Done","card",{act=done})
        btn("endAgain",142,466,208,48,"Check in again","gold",{act=again,hint="Same place, queue and pace. You confirm again."})
    end
    U.Message("Your place, queue and pace are kept.")
end

function pages.Drive()
    if B.OnDuty() then return pages.Shift() end
    local ended=B.Ended()
    if ended then return endedPage(ended) end
    V.place=V.place or W.Travel.Find("Scarlet Monastery")
    V.query=V.query or V.place.name
    local s=B.Setup()
    if U.Square() then windowSetup(s) else phoneSetup(s) end
    U.Message("Nothing is shared until you go online.")
    local function shape(q)
        local parts=""
        for _,p in ipairs(q.parts) do parts=parts..p.text..":" end
        return parts..tostring(q.connected)..tostring(q.ready.confirmed)..q.ready.reason
    end
    local was=shape(s)
    U.Tick(function() return shape(B.Setup())~=was end)
end
