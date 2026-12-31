-- SPDX-License-Identifier: GPL-3.0-only
-- RX3 pickup lesson. This frame has no chat, party, cast or trading capabilities.
-- Its routes and props never share a clock or player state with Live.
local _,W=...
local M=W.Module("RX3.Practice",{"RX3.PickupScene","Theme.Tokens"})
W.Practice=M
local Scene,P=W.PickupScene,W.PickupData
local L=W.L or function(s) return s end
local f,p
local render,go,action,update,paintFlight,arm
local stops={0,10,20,20.8,21.8,24}
local trips={
    iron={who="Ember",to="Ironforge",land="Inside the city",fare=2},
    khar={who="Ashveil",to="Kharanos",land="Outside the city",fare=1},
}
local lime,ink,white,quiet={.682,1,.075,1},{.027,.035,.031,1},{1,1,1,1},{.663,.706,.69,1}
local edge,face,panel={.255,.306,.286,1},{.108,.137,.13,1},{.067,.082,.082,1}
local floor,ceil,min,max=math.floor,math.ceil,math.min,math.max
local circle="Interface\\AddOns\\Wuber\\Media\\circle"

local function at(t,parent,x,y,w,h)
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    t:SetSize(w,h)
    t:Show()
    return t
end
local function tile(parent,level,x,y,w,h,color)
    local t=parent:CreateTexture(nil,"BACKGROUND",nil,level)
    at(t,parent,x,y,w,h)
    t:SetColorTexture(unpack(color))
    return t
end
local function box(b,w,h,r,level,color)
    -- Nine-slice corners reuse the same circle as the flight trail.
    tile(b,level,r,0,w-r*2,h,color)
    tile(b,level,0,r,r,h-2*r,color)
    tile(b,level,w-r,r,r,h-2*r,color)
    for i=0,3 do
        local x,y=i%2,floor(i/2)
        local t=b:CreateTexture(nil,"BACKGROUND",nil,level)
        at(t,b,x*(w-r),y*(h-r),r,r)
        t:SetTexture(circle)
        t:SetTexCoord(x*.5,x*.5+.5,y*.5,y*.5+.5)
        t:SetVertexColor(unpack(color))
    end
end
local function font(t,value,size,bold,c,align,wrap)
    local px=size+(p.large and (size>=18 and 3 or 2) or 0)
    t:SetJustifyH(align or "LEFT")
    t:SetJustifyV("MIDDLE")
    t:SetWordWrap(wrap or false)
    W.Theme.Font(t,bold,px)
    t:SetTextColor(unpack(c or white))
    t:SetText(value)
    while px>10 and ((t.IsTruncated and t:IsTruncated()) or (not wrap and t:GetStringWidth()>t:GetWidth()-1) or t:GetStringHeight()>t:GetHeight()+.5) do
        px=px-1
        W.Theme.Font(t,bold,px)
    end
    return t
end
-- Recycle body regions on transitions, never allocate frames per animation tick.
local function text(x,y,w,h,value,size,bold,c,align,wrap)
    local i=f.nt+1
    f.nt=i
    if not f.labels[i] then f.labels[i]=f:CreateFontString(nil,"OVERLAY") end
    local a=at(f.labels[i],f,x,y,w,h)
    a:SetAlpha(1)
    return font(a,value,size,bold,c,align,wrap)
end
local function rect(x,y,w,h,c)
    local i=f.nr+1
    f.nr=i
    if not f.rects[i] then f.rects[i]=f:CreateTexture(nil,"BACKGROUND",nil,3) end
    local a=at(f.rects[i],f,x,y,w,h)
    a:SetColorTexture(unpack(c))
    return a
end
local function release()
    if not p then return end
    if p.guard then p.guard:Cancel() p.guard=nil end
    if p.timer then p.timer:Cancel() p.timer=nil end
    f:SetScript("OnUpdate",nil)
end
local function clear()
    release()
    for _,b in pairs(f.controls) do b:Hide() end
    for i=1,f.nt do f.labels[i]:Hide() end
    for i=1,f.nr do f.rects[i]:Hide() end
    f.nt,f.nr=0,0
    f.wu:Hide()
    f.slider:Hide()
    f.gold.edit:ClearFocus()
    f.gold.edit:SetText("")
    f.gold.edit:Hide()
    f.fill,f.head,f.timeout,f.hint,f.crew,f.counter=nil,nil,nil,nil,nil,nil
    f.controls={}
end
local function clicked(b)
    if p and f.controls[b.id]==b and b:IsEnabled() and b:IsVisible() and not InCombatLockdown() then action(b.id) end
end
local function active(b,on)
    b:SetEnabled(on)
    b:SetAlpha(on and 1 or .42)
end
local function button(id,x,y,w,h,label,primary)
    local key=id.."/"..w.."/"..h..(primary and "/go" or "")
    local b=f.buttons[key]
    if not b then
        b=CreateFrame("Button",nil,y<48 and f.bar or f)
        f.buttons[key]=b
        b.id=id
        box(b,w,h,h>38 and 8 or 5,0,primary and lime or face)
        local hilite=b:CreateTexture(nil,"HIGHLIGHT")
        hilite:SetAllPoints(b)
        hilite:SetColorTexture(1,1,1,.1)
        b.label=b:CreateFontString(nil,"OVERLAY")
        at(b.label,b,5,0,w-10,h)
        b:SetScript("OnClick",clicked)
    end
    f.controls[id]=b
    at(b,f,x,y,w,h)
    font(b.label,L(label),h>38 and 14 or 12,true,primary and ink or white,"CENTER")
    active(b,true)
    return b
end
local function guard(...)
    local list={...}
    local current=p
    for _,b in ipairs(list) do active(b,false) end
    p.guard=C_Timer.NewTimer(.65,function()
        if current~=p then return end
        p.guard=nil
        for _,b in ipairs(list) do active(b,true) end
    end)
end
local function row(y,k,v,highlight)
    text(18,y,128,23,k,14,false,quiet)
    text(150,y,192,23,v,14,true,highlight and lime or white,"RIGHT")
end
local function heading(y,value)
    f.head=text(18,y,324,31,value,21,true,white)
end
local function note(y,h,s)
    f.hint=text(18,y,324,h,s,14,false,quiet,"LEFT",true)
end
local function pair(a,b,left,right)
    return button(a,18,538,122,46,left),button(b,148,538,194,46,right,true)
end
local function single(id,label)
    return button(id,18,538,324,46,label,true)
end
local function top(step,caption)
    local y=p.mapH+11
    text(18,y,153,20,step and ("Step "..step.." of 6") or caption,13,true,quiet)
    f.counter=text(174,y,168,20,p.sent and L("1 simulated request") or "0 simulated requests",12,true,p.sent and lime or white,"RIGHT")
end
local function main()
    at(f.wu,f,18,265,200,49)
    note(318,30,"No messages sent. No gold spent.")
    button("calm",18,355,167,40,p.calm and "Reduced motion  On" or "Reduced motion  Off",p.calm)
    button("large",193,355,149,40,p.large and "Large text  On" or "Large text  Off",p.large)
    button("watch",18,410,324,48,"Watch the flight",true)
    button("practice",18,468,324,48,"Practise a pickup")
    button("live",18,526,324,44,"Live design, still")
    text(18,574,324,19,"PRIVATE TEST    /    LOCAL ONLY",11,true,quiet,"CENTER")
end
local function offers()
    top(1)
    heading(318,"Meet friends in Ironforge")
    for i,key in ipairs({"khar","iron"}) do
        local y=359+(i-1)*79
        local o=trips[key]
        rect(18,y,324,70,edge)
        rect(19,y+1,322,68,ink)
        text(30,y+7,129,27,o.to,17,true)
        text(164,y+7,43,27,o.fare.."g",18,true,lime,"RIGHT")
        text(30,y+35,179,24,o.who.." · "..o.land,12,false,quiet)
        button(key,216,y+12,116,46,"Summon me")
    end
    note(521,60,p.feedback or "Pick a landing to review it first. No request goes out during practice.")
end
local function review()
    local o=p.trip
    top(2)
    heading(282,"Review your pickup")
    row(321,"Driver",o.who)
    row(347,"From","Stormwind")
    row(373,"Landing",o.to..(p.route=="iron" and ", inside" or ", outside"))
    row(399,"Fare",o.fare.."g",true)
    f.timeout=text(18,435,135,34,p.timed and "30s left" or "No time limit",14,true,quiet)
    button("timer",156,434,186,35,p.timed and "Turn off the timer" or "Use the 30s timer")
    note(474,56,"In game, a Warlock may spend a Soul Shard right away. Confirm the landing first.")
    local _,confirm=pair("cancel","confirm","Cancel","Confirm pickup")
    guard(confirm)
    if p.timed then
        -- A parent-hidden window pauses the clock. Reduced motion never installs OnUpdate.
        local current=p
        p.left=300
        p.timer=C_Timer.NewTicker(.1,function()
            if p~=current or p.step~="review" or not f:IsVisible() then return end
            p.left=p.left-1
            if p.left<=0 then
                p.feedback="Review expired. Nothing was sent. Choose a landing to try again."
                go("offers")
            elseif p.left%10==0 then f.timeout:SetText(ceil(p.left/10).."s left") end
        end)
    end
end
local function invite()
    local o=p.trip
    top(3)
    heading(340,o.who.." invited you to a group")
    row(390,"Invite from",o.who)
    row(422,"You booked",o.who.."   /   Same name",true)
    note(459,62,"Check the name before accepting. Your Warlock may already have spent a Soul Shard.")
    local _,join=pair("noinvite","join","Decline","Accept invite")
    guard(join)
end
local function decline()
    local invited=p.step=="noinvite"
    top(nil,L(invited and "Invite declined" or "Summon declined"))
    heading(352,"You stayed in Stormwind")
    note(405,95,"Your request still counts. In a real group, tell "..p.trip.who.." you aren't coming. No gold was spent.")
    single("again","Try again")
end
local function compare()
    top(5)
    heading(341,"Is this the right summon?")
    for i,item in ipairs({{"","You booked","Incoming"},{"Driver",p.trip.who,p.trip.who},{"Landing",p.trip.to,p.trip.to}}) do
        local y=386+29*(i-1)
        text(18,y,77,25,item[1],13,false,quiet)
        text(98,y,115,25,item[2],14,i>1,i>1 and white or quiet)
        text(218,y,124,25,item[3],14,i>1,i>1 and lime or quiet)
    end
    note(479,49,"Check the driver and landing. Decline if either looks wrong.")
    guard(pair("nosummon","accept","Decline","Accept summon"))
end
local function pay()
    local o=p.trip
    top(6)
    heading(306,"Pay "..o.who.." for the ride")
    row(346,"Trade with",o.who)
    row(373,"Agreed fare",o.fare.."g",true)
    text(18,415,115,43,"Gold to offer",14,true)
    rect(137,415,125,43,edge)
    rect(138,416,123,41,ink)
    at(f.gold.edit,f,143,419,111,35)
    f.gold.edit:SetFocus()
    button("clear",268,415,74,43,"Clear")
    note(469,58,"Enter the sample amount. In a real trade, both players have to accept.")
    single("paid","Check the amount")
end
local function done()
    local outside=p.route=="khar"
    top(nil,L("Practice complete"))
    heading(306,outside and "You're in Kharanos" or "You're inside Ironforge")
    note(342,52,outside and "You saved 1g. Follow the road up to meet your friends inside Ironforge." or "You landed beside your friends.")
    row(399,"Destination",p.trip.to)
    row(425,"Practice fare",p.trip.fare.."g")
    row(451,"Real gold","0g real gold spent",true)
    button("again",18,490,324,44,"Try again",true)
    button("watch",18,542,324,44,"Watch the flight")
end
local function liveSample()
    heading(264,p.stale and "Waiting for update" or "Your ride to Ironforge")
    note(301,50,p.stale and "Sample last updated 3 minutes ago. Details may be out of date." or "Design preview only. These fictional details represent a driver report.")
    row(356,"Landing","Ironforge, inside")
    row(381,"Queue",p.stale and "Was 2nd in line" or "2nd in line")
    row(406,"Queue estimate",p.stale and "Unknown" or "About 4 min")
    row(431,"Summon",p.stale and "Unknown" or "1 of 2 helpers ready")
    note(465,55,"The pin marks the landing. No driver location or flight time is available.")
    single("stale",p.stale and "Show a fresh report" or "Show an old report")
end
local function flightBar()
    if p.calm then return end
    rect(18,468,324,5,edge)
    f.fill=rect(18,468,1,5,lime)
    if p.watch then
        f.slider:Show()
        f.controls.scrub=f.slider
    end
end
paintFlight=function()
    local o,t=p.trip,p.T
    local n=t>=21.8 and 2 or t>=20.8 and 1 or 0
    local phase=t>=24 and "open" or t>=20 and "land" or "air"
    if phase~=p.phase then
        p.phase=phase
        p.fade=phase=="land" and not p.calm and p.play and 0 or 1
        local label=phase=="air" and (o.who.." flies to "..o.to) or phase=="land" and (o.who.." has arrived") or "The portal is open"
        font(f.head,label,21,true,white,"LEFT")
    end
    f.head:SetAlpha(min(1,p.fade/.28))
    local value=phase=="air" and ceil(20-t).."s" or n.."/2"
    if value~=p.last then
        p.last=value
        f.eta:SetText(value)
        f.prefix:SetText(phase=="air" and "About" or "Helpers")
        font(f.suffix,phase=="air" and "to the summoning point" or "Still in Stormwind",14,false,quiet,"LEFT")
        for i,v in ipairs(f.crew) do
            local on=(i==1 and t>=20) or (i==2 and n>=1) or (i==3 and n>=2)
            v.border:SetColorTexture(unpack(on and lime or edge))
            v.pip:SetVertexColor(unpack(on and lime or quiet))
            v.label:SetTextColor(unpack(on and white or quiet))
        end
    end
    if f.fill then
        f.fill:SetWidth(max(.5,324*t/24))
        if p.watch then
            f.sync=true
            f.slider:SetValue(t)
            f.sync=false
        end
    end
end
local function fly()
    top(4)
    heading(339,"")
    f.prefix=text(18,374,65,34,"",14,false,quiet)
    f.eta=text(83,371,58,38,"",25,true,lime,"CENTER")
    f.suffix=text(148,374,194,34,"",14,false,quiet)
    f.crew={}
    for i,name in ipairs({p.trip.who,"Helper 1","Helper 2"}) do
        local x=18+(i-1)*110
        local v={}
        f.crew[i]=v
        v.border=rect(x,416,104,34,edge)
        rect(x+1,417,102,32,panel)
        v.pip=rect(x+9,428,10,10,white)
        v.pip:SetTexture(circle)
        v.label=text(x+26,417,75,32,name,13,true,quiet)
    end
    flightBar()
    if p.T>=24 then
        if p.watch then
            guard(button("check",18,487,324,44,"Check the summon",true))
            button("replay",18,540,158,44,"Replay")
            if p.calm then button("back",184,540,158,44,"Back")
            else button("fast",184,540,158,44,"Replay in 6s") end
        else
            note(483,45,"Both helpers are ready. Check who sent the summon before you accept.")
            guard(single("check","Check the summon"))
        end
    elseif p.calm then
        note(463,57,"Reduced motion is on. Advance the flight one stage at a time.")
        active(button("back",18,538,100,46,"Back"),p.stop>1)
        button("skip",126,538,96,46,"Skip")
        button("next",230,538,112,46,"Next",true)
    elseif p.watch then
        button("toggle",18,487,324,44,p.play and "Pause" or p.T>0 and "Resume" or "Play",not p.play)
        button("replay",18,540,158,44,"Replay")
        button("fast",184,540,158,44,"Watch in 6s")
    else
        note(483,45,"You stay in Stormwind while your Warlock flies ahead.")
        button("skip",18,538,144,46,"Skip flight")
        button("toggle",170,538,172,46,p.play and "Pause flight" or "Resume flight",not p.play)
    end
    p.phase,p.last=nil,nil
    paintFlight()
end
local function warp()
    top(5)
    heading(360,"Travelling to "..p.trip.to)
    note(412,55,"Stepping through the portal.")
end
local sheets={home=main,offers=offers,review=review,invite=invite,noinvite=decline,
    fly=fly,summon=compare,nosummon=decline,warp=warp,pay=pay,done=done,live=liveSample}
local heights={home=250,offers=278,review=240,pay=264,done=264,live=246}
arm=function()
    local animate=p and not p.calm and (p.play or p.step=="warp" or p.cam)
    f:SetScript("OnUpdate",animate and update or nil)
end
render=function()
    clear()
    f.stage=p.step
    p.mapH=heights[p.step] or 300
    f.badge:SetText(p.step=="live" and "Still  /  Sample" or "Practice  /  Simulation")
    if p.step~="home" and p.step~="live" then button("restart",201,7,91,32,"Restart") end
    if p.step=="home" then button("leave",246,7,108,32,"Close")
    else button("leave",298,7,56,32,"Leave") end
    rect(0,p.mapH,360,1,edge)
    sheets[p.step]()
    Scene.Paint(f.scene,p)
    arm()
end
go=function(stage)
    p.cam=nil
    if not p.calm and f.scene.x and stage~="warp" and stage~="fly" then
        p.cam={f.scene.x,f.scene.y,f.scene.z}
    end
    p.step,p.ease,p.play,p.acc=stage,0,false,0
    if stage=="offers" or stage=="home" or stage=="live" then
        p.sent,p.T,p.watch,p.warp,p.stale=false,0,false,0,false
        p.route,p.trip="iron",trips.iron
    end
    render()
end
local function startFlight(watch,rate)
    p.step,p.watch,p.play,p.rate,p.T,p.stop,p.acc,p.warp="fly",watch,not p.calm,rate,0,1,0,0
    p.sent,p.cam=true,nil
    render()
end
local function seek(time)
    if not p or p.step~="fly" then return end
    local wasOpen=f.controls.check~=nil
    p.T,p.play,p.cam,p.acc=min(24,max(time,0)),false,nil,0
    if wasOpen~=(p.T==24) or p.calm or not f.controls.toggle then render()
    else
        -- Keep the active slider alive while dragging.
        f.controls.toggle.label:SetText(p.T>0 and "Resume" or "Play")
        p.fade=1
        paintFlight()
        Scene.Paint(f.scene,p)
        arm()
    end
end
update=function(_,dt)
    if not p or not f:IsVisible() then return end
    local elapsed=min(.1,max(0,dt))
    p.acc=p.acc+elapsed
    if p.acc<1/30 then return end
    elapsed,p.acc=min(.1,p.acc),0
    if p.cam then
        p.ease=p.ease+elapsed
        if p.ease>=.52 then p.cam=nil end
    end
    if p.step=="fly" and p.play then
        p.T=min(24,p.T+elapsed*p.rate)
        if p.T>=24-.00001 then return seek(24) end
        p.fade=p.fade+elapsed
        paintFlight()
    elseif p.step=="warp" then
        p.warp=min(1,p.warp+elapsed/1.6)
        if p.warp>=1-.00001 then p.warp=0 return go("pay") end
    end
    Scene.Paint(f.scene,p)
    if not p.cam and not p.play and p.step~="warp" then arm() end
end
local function checkAmount()
    local raw=f.gold.edit:GetText()
    if not raw:match("^%d+$") or tonumber(raw)~=p.trip.fare then
        local hint="The fare is "..p.trip.fare.."g. Type "..p.trip.fare.." in the practice field, then check again."
        font(f.hint,hint,14,true,white,"LEFT",true)
        f.gold.edit:SetFocus()
        f.gold.edit:HighlightText()
        return
    end
    go("done")
end
action=function(id)
    if id=="leave" then
        if p.step=="home" then M.Close() W.Show("Ride") else go("home") end
    elseif id=="calm" then p.calm=not p.calm p.cam=nil render()
    elseif id=="large" then p.large=not p.large render()
    elseif id=="live" then go("live")
    elseif id=="stale" then p.stale=not p.stale render()
    elseif id=="watch" or (id=="restart" and p.watch) then
        p.route,p.trip="iron",trips.iron
        startFlight(true,1)
    elseif id=="practice" or id=="restart" or id=="again" or id=="cancel" then
        p.feedback=id=="cancel" and "Cancelled. Nothing was sent." or nil
        go("offers")
    elseif id=="iron" or id=="khar" then
        p.route,p.trip=id,trips[id]
        go("review")
    elseif id=="timer" then p.timed=not p.timed render()
    elseif id=="confirm" and not p.sent then p.sent=true go("invite")
    elseif id=="join" then startFlight(false,1)
    elseif id=="noinvite" or id=="nosummon" then go(id)
    elseif id=="toggle" then p.play=not p.play p.acc=0 render()
    elseif id=="fast" or id=="replay" then startFlight(true,id=="fast" and 4 or 1)
    elseif id=="next" or id=="back" then
        p.stop=min(#stops,max(1,p.stop+(id=="next" and 1 or -1)))
        seek(stops[p.stop])
    elseif id=="skip" then p.stop=#stops seek(24)
    elseif id=="check" and p.T==24 then go("summon")
    elseif id=="accept" then go(p.calm and "pay" or "warp")
    elseif id=="paid" then checkAmount()
    elseif id=="clear" then f.gold.edit:SetText("") f.gold.edit:SetFocus() end
end
local function resize()
    local scale=min(W.Scale(),(UIParent:GetWidth()-16)/360,(UIParent:GetHeight()-16)/600)
    f:SetScale(max(.1,scale))
end
local function reset()
    if f.moving then f:StopMovingOrSizing() f.moving=nil end
    clear()
    p=nil
    f.stage=nil
end
local function make()
    if f then return end
    f=CreateFrame("Frame","WuberPractice",UIParent)
    f:Hide()
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:SetSize(360,600)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) self:StartMoving() self.moving=true end)
    f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() self.moving=nil end)
    table.insert(UISpecialFrames,"WuberPractice")
    f.nt,f.nr,f.labels,f.rects,f.buttons,f.controls=0,0,{},{},{},{}
    tile(f,-4,0,0,360,600,panel)
    f.scene=Scene.New(f)
    f.bar=CreateFrame("Frame",nil,f.scene.map)
    at(f.bar,f,0,0,360,45)
    tile(f.bar,-2,0,0,360,45,{.027,.035,.031,.94})
    local rx=f.bar:CreateTexture(nil,"ARTWORK")
    at(rx,f.bar,10,11,50,22)
    Scene.Logo(rx,P.rx)
    f.badge=f.bar:CreateFontString(nil,"OVERLAY")
    at(f.badge,f.bar,68,6,129,34)
    font(f.badge,"Practice  /  Simulation",12,true,lime,"LEFT")
    f.wu=f:CreateTexture(nil,"ARTWORK")
    Scene.Logo(f.wu,P.wu)
    f.gold={edit=CreateFrame("EditBox",nil,f)}
    local edit=f.gold.edit
    edit:SetAutoFocus(false)
    edit:SetTextInsets(8,8,0,0)
    W.Theme.Font(edit,true,19)
    edit:SetTextColor(1,1,1)
    edit:SetMaxLetters(6)
    edit:SetScript("OnEscapePressed",M.Close)
    edit:SetScript("OnEnterPressed",function() if p and p.step=="pay" then checkAmount() end end)
    local slider=CreateFrame("Slider",nil,f)
    f.slider=slider
    at(slider,f,18,458,324,25)
    slider:SetOrientation("HORIZONTAL")
    slider:SetMinMaxValues(0,24)
    slider:SetValueStep(.05)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    local thumb=slider:CreateTexture(nil,"ARTWORK")
    thumb:SetTexture(circle)
    thumb:SetSize(18,18)
    slider:SetThumbTexture(thumb)
    slider:SetScript("OnValueChanged",function(_,value)
        if not f.sync and p and p.watch and not p.calm and p.step=="fly" and math.abs(value-p.T)>.0001 then seek(value) end
    end)
    f:SetScript("OnHide",function(self) if not self:IsShown() then reset() end end)
    for _,event in ipairs({"PLAYER_REGEN_DISABLED","PLAYER_LEAVING_WORLD","CONFIRM_SUMMON","DISPLAY_SIZE_CHANGED","UI_SCALE_CHANGED"}) do
        f:RegisterEvent(event)
    end
    f:SetScript("OnEvent",function(_,event)
        if not p then return end
        if event=="DISPLAY_SIZE_CHANGED" or event=="UI_SCALE_CHANGED" then resize() else M.Close() end
    end)
end
function M.IsShown() return p~=nil and f:IsShown() end
function M.Close()
    if p then
        f:Hide()
        if p then reset() end
    end
end
function M.Open(mode)
    if InCombatLockdown() then return false end
    M.Close()
    p={calm=W.ReduceMotion(),large=false,route="iron",trip=trips.iron,timed=true,warp=0,T=0,stop=1}
    make()
    resize()
    f:ClearAllPoints()
    f:SetPoint("CENTER",UIParent,"CENTER")
    f.scene.x=nil
    f:Show()
    if mode=="watch" then startFlight(true,1) else go(mode=="practice" and "offers" or "home") end
    return true
end
