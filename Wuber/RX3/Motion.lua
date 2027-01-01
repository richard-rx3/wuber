-- SPDX-License-Identifier: GPL-3.0-only
-- Module: RX3.Motion
-- One spring behind every press, slide and count, plus short one-shot moves.
-- Springs are named by what they are ("tab", "row Mira Dusk"), never by widget,
-- because a redraw hands widgets out again. Closed form, so a slow or skipped
-- frame lands on the same path. One OnUpdate, set only while something moves.
-- It only ever sets places, sizes, colours and alpha. Nothing here is secure.
local _,W=...
local M=W.Module("RX3.Motion",{"RX3.Studio"})
W.Motion=M
local SPRING={press={52,1},release={30,.5},slide={24,.78},page={22,.95},pop={25,.52},soft={14,.9},throw={13,.72},hop={17,.62},set={20,.8}}
local exp,sin,cos,sqrt,abs=math.exp,math.sin,math.cos,math.sqrt,math.abs
local springs,marks,binds,runs,loops,free={},{},{},{},{},{}
local frame=CreateFrame("Frame")
local awake=false

-- Motion off in Theme Studio, or Quiet mode. Both show each change at once.
function M.Still() return W.ReduceMotion() end

-- WoW reads a picture from disk the first time it is painted, so a new sheet is blank
-- for a frame: the drake blinked out in mid-air. One unseen unit of each keeps them ready.
function M.Warm(parent,files)
    local f=CreateFrame("Frame",nil,parent)
    f:SetSize(1,1)
    f:SetPoint("CENTER")
    for _,name in ipairs(files) do
        local t=f:CreateTexture(nil,"BACKGROUND")
        t:SetAllPoints(f)
        t:SetTexture("Interface\\AddOns\\Wuber\\Media\\"..name)
        t:SetAlpha(.003)
    end
    return f
end

local function at(o,t)
    local d=t-o.t
    if d<0 then d=0 end
    local w,z,x0=o.w,o.z,o.x-o.to
    if z<1 then
        local wd=w*sqrt(1-z*z)
        local e,b=exp(-z*w*d),(o.v+z*w*x0)/wd
        local c,s=cos(wd*d),sin(wd*d)
        return o.to+e*(x0*c+b*s),e*((b*wd-z*w*x0)*c-(x0*wd+z*w*b)*s)
    end
    local e,b=exp(-w*d),o.v+w*x0
    return o.to+e*(x0+b*d),e*(b-w*(x0+b*d))
end
-- A new target keeps the current place and speed, so any tap can turn a move round.
local function go(key,to,kind,now)
    local o,p=springs[key],SPRING[kind or "slide"]
    if not o or M.Still() then
        springs[key]={x=to,v=0,t=now,to=to,w=p[1],z=p[2],done=true}
        return
    end
    if o.to==to then return end
    local x,v=at(o,now)
    o.x,o.v,o.t,o.to,o.w,o.z,o.done=x,v,now,to,p[1],p[2],nil
end
local function read(key,now,eps)
    local o=springs[key]
    if o.done then return o.to,false end
    local x,v=at(o,now)
    eps=eps or .002
    if abs(x-o.to)<eps and abs(v)<eps*12 then
        o.done=true
        return o.to,false
    end
    return x,true
end

local function step()
    local now,busy=GetTime(),false
    for i=1,#binds do
        local b=binds[i]
        if b.moving then
            local v,moving=read(b.key,now,b.eps)
            b.moving=moving
            b.fn(v)
            busy=busy or moving
        end
    end
    for i=1,#runs do
        local r=runs[i]
        if not r.done then
            local k=(now-r.t)/r.dur
            if k>=1 then r.done=true r.fn(1)
            else
                busy=true
                if k>=0 then r.fn(k) end
            end
        end
    end
    for i=#free,1,-1 do
        local r=free[i]
        local k=(now-r.t)/r.dur
        if k>=1 then table.remove(free,i) r.fn(1)
        else busy=true if k>=0 then r.fn(k) end end
    end
    for i=1,#loops do
        if loops[i] and loops[i](now) then busy=true else loops[i]=false end
    end
    if not busy then
        awake=false
        frame:SetScript("OnUpdate",nil)
    end
end
local function wake()
    if awake then return end
    awake=true
    frame:SetScript("OnUpdate",step)
end
function M.Active() return awake end

-- Start of a redraw. Springs and marks live on, what they were drawing does not.
function M.Begin() binds,runs,loops={},{},{} end
-- Hide, combat, a summon popup, a layout switch: everything stops where it was going.
function M.Stop()
    M.Begin()
    local last=free
    springs,marks,free={},{},{}
    for i=1,#last do last[i].fn(1) end
    awake=false
    frame:SetScript("OnUpdate",nil)
end

-- fn(value) now, and again on each frame until the spring rests.
function M.Bind(key,to,kind,fn,eps)
    local now=GetTime()
    go(key,to,kind,now)
    local v,moving=read(key,now,eps)
    binds[#binds+1]={key=key,fn=fn,eps=eps,moving=moving}
    fn(v)
    if moving then wake() end
end
function M.To(key,to,kind)
    if not springs[key] then return end
    go(key,to,kind,GetTime())
    for i=1,#binds do
        local b=binds[i]
        if b.key==key then
            if springs[key].done then b.moving=false b.fn(to)
            else b.moving=true wake() end
        end
    end
end
-- Push a spring without moving its target. A key not seen yet starts from there.
function M.Kick(key,x,v,kind,to)
    if M.Still() then return end
    local p,now=SPRING[kind or "release"],GetTime()
    local o=springs[key]
    local x0,v0=0,0
    if o then x0,v0=at(o,now) end
    springs[key]={x=x or x0,v=(v or 0)+(x and 0 or math.max(-60,math.min(120,v0))),t=now,
        to=o and o.to or to or 0,w=p[1],z=p[2]}
    for i=1,#binds do if binds[i].key==key then binds[i].moving=true wake() end end
end
function M.Has(key) return springs[key]~=nil end
function M.Forget(key) springs[key]=nil end
function M.Value(key) return springs[key] and read(key,GetTime()) end

-- fn(k) with k from 0 to 1, once, counted from a moment in game time.
function M.Since(t,dur,fn)
    local now=GetTime()
    local k=t and (now-t)/dur or 1
    if k>=1 or M.Still() then fn(1) return end
    runs[#runs+1]={t=t,dur=dur,fn=fn}
    fn(math.max(0,k))
    wake()
end
-- The same, but a redraw doesn't cut it short. For light that crosses a page change.
-- A new one with the same key ends the old one first.
function M.Free(key,dur,fn)
    for i=#free,1,-1 do if free[i].key==key then table.remove(free,i).fn(1) end end
    if M.Still() then fn(1) return end
    free[#free+1]={key=key,t=GetTime(),dur=dur,fn=fn}
    wake()
end
function M.Cancel(key)
    for i=#free,1,-1 do if free[i].key==key then table.remove(free,i).fn(1) end end
end
function M.Mark(name) marks[name]=GetTime() end
function M.Unmark(name) marks[name]=nil end
function M.Marked(name) return marks[name] end
function M.Run(name,dur,wait,fn) M.Since(marks[name] and marks[name]+(wait or 0),dur,fn) end
-- fn(now) on each frame for as long as it returns true.
function M.Every(fn)
    if M.Still() then return end
    loops[#loops+1]=fn
    wake()
end
function M.Smooth(t) t=math.max(0,math.min(1,t)) return t*t*(3-2*t) end
function M.Out(t) t=1-math.max(0,math.min(1,t)) return 1-t*t*t end
