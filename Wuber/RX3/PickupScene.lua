-- SPDX-License-Identifier: GPL-3.0-only
-- A fixed, fictional map. The only inputs are lesson state and elapsed time.
local _,W=...
local M=W.Module("RX3.PickupScene",{"RX3.PickupData","Theme.Tokens"})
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
function M.Logo(t,d)
    sheet(t,d)
    t:SetTexCoord(d[6],d[7],d[8],d[9])
end
-- Crop partial sprites with their matching UVs. No dependency on clipping APIs.
local function sprite(s,t,d,x,y,z,alpha)
    if not d or alpha<=0 then t:Hide() return end
    local w,h=d[4]*z,d[5]*z
    x,y=x+d[2]*z,y+d[3]*z
    local l,top,r,b=max(0,x),max(0,y),min(360,x+w),min(s.h,y+h)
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
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT",t:GetParent(),"TOPLEFT",x,-y)
    t:Show()
end
function M.New(parent)
    local map=CreateFrame("Frame",nil,parent)
    map:SetPoint("TOPLEFT",parent,"TOPLEFT",0,0)
    map:SetSize(360,300)
    local function tex(n) return map:CreateTexture(nil,"ARTWORK",nil,n) end
    local s={map=map,h=300,land=tex(-7),dots={},rings={tex(-2),tex(-2)},pin=tex(-1),pin2=tex(-1),
        drake=tex(0),fx=tex(1),warp=tex(2),dest=tag(map,94,"dest"),driver=tag(map,76,"driver"),
        other=tag(map,90,"second"),you=tag(map,146,"you")}
    s.land:SetTexture(assets.."map")
    s.land:SetAllPoints(map)
    for i=1,101 do
        local t=tex(-4)
        t:SetTexture(ROOT.."circle")
        s.dots[i]=t
    end
    return s
end
local function point(s,x,y)
    return 180+(x-s.x)*s.z,s.h/2+(y-s.y)*s.z
end
local function xy(s,p) return point(s,p[1],p[2]) end
local function mix(a,b,k) return a+(b-a)*k end
local function camera(s,p,a,b,k,home,both)
    local x,y,z
    if home then x,y,z=350,244,1.62
    elseif both then x,y,z=238,318,.77
    else x,y,z=mix(a[3],b[3],k),mix(a[4],b[4],k),mix(a[5],b[5],k) end
    if p.cam and p.ease<.52 then
        local n=smooth(p.ease/.52)
        x,y,z=mix(p.cam[1],x,n),mix(p.cam[2],y,n),mix(p.cam[3],z,n)
    end
    z=max(z,360/520,s.h/534)
    local w,h=180/z,s.h*.5/z
    x,y=clamp(x,w,520-w),clamp(y,h,534-h)
    s.x,s.y,s.z=x,y,z
    s.land:SetTexCoord((x-w)/520,(x+w)/520,(y-h)/534,(y+h)/534)
end
local function path(s,points,progress,t,walk)
    local n=points and #points or 0
    for i,dot in ipairs(s.dots) do
        local visible=false
        if i<=n then
            local pos=(i-1)/max(1,n-1)
            local passed=not walk and pos<=progress
            if passed or (i%2==1 and (walk or (pos>progress+.015 and t<20))) then
                local x,y=xy(s,points[i])
                local r=(passed and 2.4 or 1.48)*s.z
                if x>=r and x<=360-r and y>=r and y<=s.h-r then
                    anchor(dot,s.map,x-r,y-r,2*r,2*r)
                    if passed then
                        dot:SetVertexColor(.682,1,.075,.95-.56*smooth((t-20)/1.4))
                    else dot:SetVertexColor(1,1,1,walk and .97 or .93*(1-smooth((t-19.2)/.8))) end
                    dot:Show()
                    visible=true
                end
            end
        end
        if not visible then dot:Hide() end
    end
end
function M.Paint(s,p)
    local stage=p.step
    local rt=p.route
    local r=P[rt]
    local walk=stage=="done" and rt=="khar"
    local both=stage=="offers" or walk
    local home=stage=="home" or stage=="live"
    local there=stage=="pay" or stage=="done" or (stage=="warp" and p.warp>=.5)
    local flying=not walk and (stage=="fly" or stage=="summon" or stage=="warp" or stage=="nosummon" or there)
    local t=flying and p.T or 0
    local j=min(239,floor(t*10))
    local a,b,k=r.samples[j+1],r.samples[j+2],t*10-j
    s.h=p.mapH or 300
    s.map:SetHeight(s.h)
    camera(s,p,a,b,k,home,both)
    local z=s.z
    local x,y=point(s,mix(a[1],b[1],k),mix(a[2],b[2],k))
    local ringX,ringY=xy(s,r.ring)
    path(s,walk and P.walk or flying and r.path or nil,mix(a[6],b[6],k),t,walk)
    local pinX,pinY=ringX,ringY
    if both or home then pinX,pinY=xy(s,P.iron.gate) end
    local strength=1-smooth((t-20.6)/.9)
    sprite(s,s.pin,walk and P.pinDim or P.pin,pinX,pinY,z,strength)
    local kx,ky=xy(s,P.khar.gate)
    sprite(s,s.pin2,walk and P.you or P.pinDim,kx,ky,z,both and 1 or 0)
    for i,ring in ipairs(s.rings) do
        local u=(t/2.4+(i-1)/2)%1
        sprite(s,ring,P.ring,ringX,ringY,z*(1+1.54*u),flying and not p.calm and strength*(1-u)*.56 or 0)
    end
    sprite(s,s.drake,r.drake[1+floor(t*10+.5)],x,y,z,flying and 1 or 0)
    local fx=there and r.arrived or r.fx[max(1,floor((t-17.5)*10+.0001)+1)]
    sprite(s,s.fx,fx,ringX,ringY,z,flying and t>=17.5 and 1 or 0)
    sprite(s,s.warp,P.warp[1+floor(p.warp*20+.5)],ringX,ringY-27*z,1,stage=="warp" and 1 or 0)
    local gate=(home or both) and P.iron.gate or r.gate
    local gx,gy=xy(s,gate)
    local low=rt=="khar" and not home and not both
    local tx=clamp(gx-47,7,259)
    local ty=clamp(low and gy+30*z or gy-86*z-12,52,low and tx<110 and s.h-28 or s.h-59)
    if low and not flying and ringY>ty-13 then ty=clamp(ringY-48,52,s.h-30) end
    move(s.dest,tx,ty,walk and "Your friends" or low and "Kharanos" or "Ironforge")
    if both then
        move(s.other,clamp(kx-45,8,262),clamp(ky-45,52,s.h-30),walk and "You" or "Kharanos")
    else s.other:Hide() end
    if flying and stage~="warp" then
        local off=smooth((t-18.2)/1.8)
        local dx=clamp(x-38+(low and 1 or -1)*off*(39+34*z),7,277)
        local dy=clamp(mix(y-23-40*z,y-8*z,off),52,s.h-59)
        if dx+80>tx and dx<tx+98 and math.abs(dy-ty)<27 then
            dy=ty+27<=s.h-59 and ty+27 or ty-27
        end
        move(s.driver,dx,dy,p.trip.who)
    else s.driver:Hide() end
    move(s.you,207,s.h-30,"You  /  "..(there and p.trip.to or "Stormwind"))
    if stage=="warp" and p.warp>.08 and p.warp<.92 then s.dest:Hide() s.you:Hide() end
end
