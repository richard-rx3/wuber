-- SPDX-License-Identifier: GPL-3.0-only
-- Read-only renderer for two fictional flights and the simulated booking strip.
local _,W=...
local M=W.Module("RX3.PickupScene",{"RX3.PickupData","RX3.Motion","Theme.Tokens"})
W.PickupScene=M
local P=W.PickupData
local ROOT="Interface\\AddOns\\Wuber\\Media\\"
local assets=ROOT.."Pickup\\"
local clamp,min,max,floor=function(x,l,h) return math.max(l,math.min(h,x)) end,math.min,math.max,math.floor
local function smooth(t)
    t=clamp(t,0,1)
    return t*t*(3-2*t)
end
local function anchor(t,parent,x,y,w,h)
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    t:SetSize(w,h)
end
local function sheet(t,d)
    if t.sheet~=d[1] then t:SetTexture(assets..d[1]) t.sheet=d[1] end
end
-- Crop partial sprites with their matching UVs. No dependency on clipping APIs.
local function sprite(s,t,d,x,y,z,alpha)
    if not d or alpha<=0 then t:Hide() return end
    local w,h=d[4]*z,d[5]*z
    x,y=x+d[2]*z,y+d[3]*z
    local l,top,r,b=max(0,x),max(0,y),min(s.w,x+w),min(s.h,y+h)
    if r-l<.25 or b-top<.25 then t:Hide() return end
    sheet(t,d)
    local du,dv=(d[7]-d[6])/w,(d[9]-d[8])/h
    t:SetTexCoord(d[6]+(l-x)*du,d[6]+(r-x)*du,d[8]+(top-y)*dv,d[8]+(b-y)*dv)
    anchor(t,s.map,l,top,r-l,b-top)
    t:SetAlpha(alpha)
    t:Show()
end
local function tag(parent,width,kind)
    local t=CreateFrame("Frame",nil,parent)
    t:SetSize(width,23)
    t.edge=t:CreateTexture(nil,"BACKGROUND")
    t.edge:SetAllPoints(t)
    if kind=="driver" then t.edge:SetColorTexture(1,1,1,1)
    elseif kind=="dest" then t.edge:SetColorTexture(.68,1,.075,1)
    else t.edge:SetColorTexture(.36,.42,.39,1) end
    if kind~="driver" then
        local bg=t:CreateTexture(nil,"BORDER")
        anchor(bg,t,1,1,width-2,21)
        bg:SetColorTexture(.027,.035,.031,.98)
    end
    t.label=t:CreateFontString(nil,"OVERLAY")
    W.Theme.Font(t.label,true,12)
    t.label:SetPoint("CENTER")
    t.label:SetSize(width-6,21)
    t.label:SetWordWrap(false)
    t.label:SetJustifyH("CENTER")
    if kind=="driver" then t.label:SetTextColor(.03,.05,.03) else t.label:SetTextColor(1,1,1) end
    return t
end
local function move(t,x,y,value)
    if t.value~=value then t.value=value t.label:SetText(value) end
    if t.tagX~=x or t.tagY~=y then
        t.tagX,t.tagY=x,y
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT",t:GetParent(),"TOPLEFT",x,-y)
    end
    if not t:IsShown() then t:Show() end
end
-- The terrain and every drake sheet, loaded before the flight needs them.
local SHEETS={"Pickup\\map"}
for i=1,5 do SHEETS[i+1]="Pickup\\sheet"..i end
function M.Warm(parent) return W.Motion.Warm(parent,SHEETS) end
function M.New(parent,width)
    local map=CreateFrame("Frame",nil,parent)
    map:SetPoint("TOPLEFT",parent,"TOPLEFT",0,0)
    map:SetSize(width,180)
    local function tex(n) return map:CreateTexture(nil,"ARTWORK",nil,n) end
    local s={map=map,w=width,h=180,land=tex(-7),dots={},rings={tex(-2),tex(-2)},pin=tex(-1),
        drake=tex(0),fx=tex(1),warp=tex(2),dest=tag(map,94,"dest"),driver=tag(map,76,"driver"),
        you=tag(map,146,"you")}
    s.land:SetAllPoints(map)
    M.Warm(map)
    for i=1,101 do
        local t=tex(-4)
        t:SetTexture(ROOT.."circle")
        s.dots[i]=t
    end
    return s
end
local function mix(a,b,k) return a+(b-a)*k end
local function point(s,x,y)
    return s.w/2+(x-s.x)*s.z,s.h/2+(y-s.y)*s.z
end
-- The source camera was portrait-oriented. Frame the rider and landing
-- together in all three phone views without stretching the terrain.
local function camera(s,r,a,b,k,flyX,flyY,land)
    local rx,ry=r.ring[1],r.ring[2]
    local dx,dy=math.abs(flyX-rx),math.abs(flyY-ry)
    -- Leave room for the wings, the landing marker and the two name tags.
    local z=max(s.w/520,s.h/534,min(1.20,mix(a[5],b[5],k),
        (s.w-84)/max(1,dx),(s.h-109)/max(1,dy)))
    local w,h=s.w/(2*z),s.h/(2*z)
    -- Ease back to the authored close-up as the drake approaches the ring.
    local x=mix(mix(a[3],b[3],k),(flyX+rx)/2,smooth((dx*z/s.w-.125)/.46))
    x=clamp(clamp(x,max(flyX-w+60/z,rx-w+24/z),min(flyX+w-60/z,rx+w-24/z)),w,520-w)
    local edge=smooth((math.abs((flyX-x)*z)-s.w/2+165)/75)
    local y=flyY+(s.h/2-mix(s.h*.43+18*edge,s.h*.66,land))/z
    y=clamp(clamp(y,max(flyY-h+63/z,ry-h+24/z),min(flyY+h-58/z,ry+h-46/z)),h,534-h)
    s.x,s.y,s.z=x,y,z
    s.land:SetTexCoord((x-w)/520,(x+w)/520,(y-h)/534,(y+h)/534)
end
local function diagram(s,u)
    -- Generic route for destinations without artwork. Never substitute a
    -- different town or infer a character's position from the game.
    return 57+(s.w-166)*u,s.h*(.59+.07*u)-34*math.sin(u*math.pi)+14*math.sin(u*math.pi*2)
end
local function trail(s,r,progress,t,generic)
    for i,dot in ipairs(s.dots) do
        local u=(i-1)/100
        local passed=u<=progress
        local visible=false
        if passed or (i%2==1 and u>progress+.015 and t<20) then
            local x,y
            if generic then x,y=diagram(s,u)
            else x,y=point(s,r.path[i][1],r.path[i][2]) end
            local rad=(passed and 2.4 or 1.48)*s.z
            if x>=rad and x<=s.w-rad and y>=rad and y<=s.h-rad then
                anchor(dot,s.map,x-rad,y-rad,2*rad,2*rad)
                if passed then dot:SetVertexColor(.682,1,.075,.95-.56*smooth((t-20)/1.4))
                else dot:SetVertexColor(1,1,1,.93*(1-smooth((t-19.2)/.8))) end
                dot:Show()
                visible=true
            end
        end
        if not visible then dot:Hide() end
    end
end
local function paint(s,route,driver,t,h,calm,warp,booking)
    t=clamp(t,0,24)
    local generic=route==nil
    local r=P[route or "iron"]
    if s.generic~=generic then
        s.generic=generic
        if generic then
            s.land:SetTexture(ROOT.."skins\\layer_midnight_neon_1")
            s.land:SetVertexColor(.48,.5,.56)
            s.land:SetTexCoord(0,1,.34,.66)
        else
            s.land:SetTexture(assets.."map")
            s.land:SetVertexColor(1,1,1)
        end
    end
    if s.h~=h then s.h=h s.map:SetHeight(h) end
    local j=min(239,floor(t*10))
    local a,b,k=r.samples[j+1],r.samples[j+2],t*10-j
    local progress=mix(a[6],b[6],k)
    local land=smooth((t-15.8)/4.2)
    local x,y,rx,ry
    if generic then
        s.z=1.16
        x,y=diagram(s,progress)
        rx,ry=diagram(s,1)
        rx=rx+36*s.z
    else
        local fy=mix(a[2],b[2],k)
        local fx=mix(a[1],b[1],k)
        camera(s,r,a,b,k,fx,fy,land)
        x,y=point(s,fx,fy)
        rx,ry=point(s,r.ring[1],r.ring[2])
    end
    local z=s.z
    trail(s,r,progress,t,generic)
    local strength=1-smooth((t-20.6)/.9)
    sprite(s,s.pin,P.pin,rx,ry,z,strength)
    for i,ring in ipairs(s.rings) do
        local u=(t/2.4+(i-1)/2)%1
        sprite(s,ring,P.ring,rx,ry,z*(1+1.54*u),not calm and strength*(1-u)*.56 or 0)
    end
    local pose=generic and 8+t*.6 or t
    local size=mix(min(z,.82),z,land)
    if generic then y=mix(y,s.h*.66,land) end
    sprite(s,s.drake,r.drake[1+floor(pose*10+.5)],x,y,size,1)
    local fx=warp and warp>=.5 and r.arrived or r.fx[max(1,floor((t-17.5)*10+.0001)+1)]
    sprite(s,s.fx,fx,rx,ry,z,t>=17.5 and 1 or 0)
    sprite(s,s.warp,P.warp[1+floor((warp or 0)*20+.5)],rx,ry-27*z,1,warp and 1 or 0)
    if warp and warp>.08 and warp<.92 then
        s.driver:Hide()
        s.dest:Hide()
        s.you:Hide()
        return
    end
    local low=route=="khar"
    local dest=generic and "Landing" or low and "Kharanos" or "Ironforge"
    -- Keep the labels in the corners. The flyer banks through the centre.
    move(s.dest,low and 7 or s.w-101,7,dest)
    if warp then s.driver:Hide() else move(s.driver,low and s.w-83 or 7,7,driver) end
    if booking then s.you:Hide()
    else move(s.you,s.w-153,h-29,"You  /  "..(warp and warp>=.5 and dest or "Stormwind")) end
end
function M.Flight(scene,route,driver,t,h,calm,warp)
    paint(scene,route,driver,t,h,calm,warp,false)
end
function M.Booking(scene,destination,driver,t,h,calm)
    local route=destination=="Ironforge" and "iron" or destination=="Kharanos" and "khar" or nil
    paint(scene,route,driver,t,h,calm,nil,true)
end
