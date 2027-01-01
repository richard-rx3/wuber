-- SPDX-License-Identifier: GPL-3.0-only
-- Module: RX3.Art
-- Pictures with a job: the seal, the wait clock, queue lines, riders, coins, the
-- tray, the imp and the light that crosses a page. Everything here is paint.
-- Distance on the clock means minutes, never a place. The imp is original art.
local _,W=...
local A=W.Module("RX3.Art",{"RX3.Motion","RX3.Interface"})
W.Art=A
local K,M,U=W.Kit,W.Motion,W.UI
local sin,cos,pi,floor,min,max,abs=math.sin,math.cos,math.pi,math.floor,math.min,math.max,math.abs
local WHITE={1,1,1}
local DIR="RX3Next\\"
local function clip01(v) return v<0 and 0 or v>1 and 1 or v end

---------------------------------------------------------------------------
-- Seal and clock. Angles run clockwise from the top. A minute is 24 degrees.
---------------------------------------------------------------------------
A.MINUTE=24*pi/180
function A.Angle(minutes) return min(minutes,14.6)*A.MINUTE end
function A.On(cx,cy,r,a) return cx+sin(a)*r,cy-cos(a)*r end
-- o: lit 0 to 1, clock 0 to 1 (runes turn into minute marks), z
-- Returns Place(cy,r), Turn(radians) and Clock(k) so a move never redraws it.
function A.Seal(cx,cy,r,o)
    local C=W.palette
    local lit,z=o.lit or .5,o.z or -8
    local base=K.Mix(C.accent,C.bg,C.light and .35 or .5)
    local c=K.Mix(base,C.light and C.accent or K.Mix(C.accent,WHITE,.55),lit)
    local a=.45+.55*lit
    local glow=K.Pic("glow",0,0,1,1,C.accent,{z=z,alpha=C.light and .1*lit or .22*lit,add=true})
    local disc=K.Pic(nil,0,0,1,1,K.Mix(C.bg,C.accent,C.light and .06 or .06+.05*lit),{z=z+1,file="circle"})
    local rings=K.Pic(nil,0,0,1,1,c,{z=z+2,alpha=a,file=DIR.."seal",cell={0,.5,0,.5}})
    local star=K.Pic(nil,0,0,1,1,c,{z=z+2,file=DIR.."star"})
    local runes=K.Pic(nil,0,0,1,1,c,{z=z+2,file=DIR.."runes"})
    local marks=K.Pic(nil,0,0,1,1,c,{z=z+2,file=DIR.."seal",cell={.5,1,.5,1}})
    star.turned,runes.turned=true,true
    local movers={}
    for i,t in ipairs({glow,disc,rings,star,runes,marks}) do movers[i]=K.Mover(t,0,0) end
    local s={}
    function s.Place(y,radius)
        local d=2*radius*128/118
        for i,move in ipairs(movers) do
            local w=i==1 and radius*3.1 or i==2 and radius*2 or d
            move(cx-w/2,y-w/2,w,w)
        end
    end
    function s.Turn(rad) runes:SetRotation(-rad) star:SetRotation(rad*.5) end
    function s.Clock(k)
        k=clip01(k)
        runes:SetAlpha(a*(1-k))
        star:SetAlpha(a*.28*(1-k*.6))
        marks:SetAlpha(a*k)
    end
    s.Place(cy,r)
    s.Turn(0)
    s.Clock(o.clock or 0)
    return s
end
-- Sixty short bars around a ring. set(k,colour) lights the first k of the turn.
-- thick is the dial, otherwise the thin time line. track: colour of the unlit ones.
-- Third result: place(cy,r), for a ring that travels with its seal.
function A.Arc(cx,cy,r,thick,track,z)
    local bars,home={},K.Here()
    local w=thick and 13.4*r/61 or 10.9*r/69
    for i=1,60 do
        local a=(i-.5)*pi/30
        local x,y=A.On(cx,cy,r,a)
        bars[i]=K.Pic(nil,x-w/2,y-w/2,w,w,"accent",{z=z or -3,file=DIR..(thick and "arc_thick" or "arc_thin"),turn=-a})
    end
    local last,lit
    return function(k,c)
        local n=floor(clip01(k)*60+.5)
        if k>.004 and n==0 then n=1 end
        if n==last and c==lit then return end
        last,lit=n,c
        local on,off=K.Colour(c or "accent"),track and K.Colour(track)
        for i=1,60 do
            local q=i<=n and on or off
            if q then bars[i]:SetVertexColor(q[1],q[2],q[3],1) bars[i]:Show() else bars[i]:Hide() end
        end
    end,bars,function(ny,nr)
        local size=w*nr/r
        for i=1,60 do
            local x,y=A.On(cx,ny,nr,(i-.5)*pi/30)
            bars[i]:ClearAllPoints()
            bars[i]:SetPoint("CENTER",home.f,"TOPLEFT",x-home.x,home.y-y)
            bars[i]:SetSize(size,size)
        end
    end
end
-- The clock hand. The imp points, so his hand is only light. Without him it's a bar.
function A.Hand(key,cx,cy,r,angle,plain,c,alpha)
    local d=110*r/54
    local t=K.Pic(nil,cx-d/2,cy-d/2,d,d,c or "warn",{z=-2,file=DIR..(plain and "hand" or "hand_light"),alpha=alpha,turn=-angle})
    if key then M.Bind(key,angle,"slide",function(a) t:SetRotation(-a) end,.004) end
    t.turned=true
    return t
end
-- The still hand on Your request: thicker, with a hub.
function A.SmallHand(cx,cy,angle)
    local t=K.Pic(nil,cx-32,cy-32,64,64,"warn",{z=-2,file=DIR.."hand_small",turn=-angle})
    t.turned=true
end
-- Two markers closer than about 30 degrees would overlap, so step 3 degrees
-- either way until one fits. The number on it stays the real wait.
function A.Free(taken,angle)
    local function free(a)
        for _,b in ipairs(taken) do
            local d=(a-b+pi)%(2*pi)-pi
            if abs(d)<.53 then return false end
        end
        return true
    end
    for n=0,39 do
        if free(angle+n*.05) then return angle+n*.05 end
        if free(angle-n*.05) then return angle-n*.05 end
    end
    return angle
end

---------------------------------------------------------------------------
-- Riders and lines
---------------------------------------------------------------------------
function A.Person(x,y,z,c) return K.Pic("person",x-5.8*z,y-5.8*z,11.6*z,11.6*z,c,{z=2}) end
-- One head per rider ahead. The gold one is you. right: x is the right edge.
function A.Beads(x,y,queue,z,c,right)
    local step=8.2*z
    local n=queue+1
    local from=right and x-n*step or x
    for i=1,n do A.Person(from+step*(i-.5),y,z,i<=queue and (c or "muted") or "you") end
end
function A.LineColour() local C=W.palette return K.Mix(C.accent,C.bg,C.light and .35 or .42) end
-- The same queue to scale: one block per rider ahead, then your own summon in gold.
-- key: a new line grows once. slide: a changed line runs on from where it was.
function A.Line(key,x,y,w,h,queue,minutes,most,slide)
    local u,total=w/most,(queue+1)*minutes
    local blocks={}
    for i=0,queue do
        local a=i*minutes
        if a>=most then break end
        local b=min(a+minutes,most)
        local t=K.Rect(x+a*u+.5,y,1,h,i<queue and A.LineColour() or "you",{layer="ARTWORK"})
        blocks[#blocks+1]={t,a,b}
    end
    local arrow=total>most and K.Pic("play",x+w,y-2,h+4,h+4,"you")
    local function show(k)
        local reach=min(total,most)*k
        for _,q in ipairs(blocks) do
            local wide=(min(q[3],reach)-q[2])*u-1.5
            if wide<1 then q[1]:Hide() else q[1]:SetWidth(wide) q[1]:Show() end
        end
        if arrow then arrow:SetShown(k>.95) end
    end
    if slide then
        local full=min(total,most)/most
        M.Bind(slide,full,"slide",function(v) show(clip01(v/full)) end,.002)
        return
    end
    if not key then show(1) return end
    local fresh=not M.Has(key)
    M.Bind(key,1,"soft",show,.004)
    if fresh then M.Kick(key,0,0,"set",1) end
end

---------------------------------------------------------------------------
-- Eats
---------------------------------------------------------------------------
function A.Coin(x,y,r) return K.Pic("silver",x-r*1.14,y-r*1.14,r*2.28,r*2.28) end
function A.Item(kind,x,y,size) return K.Pic(kind,x-size/2,y-size/2,size,size,nil,{z=2}) end
-- A bottle or a roll in a file of its own, so it can turn.
function A.Loose(kind,x,y,size)
    local t=K.Pic(nil,x-size/2,y-size/2,size,size,nil,{z=2,file=DIR.."spin_"..kind})
    t.turned=true
    return t
end
-- Every stack has its own spring, so + + + then - - just sends the last two back.
-- The whole tray tips a little with each one.
function A.Tray(x,y,w,h,counts,from)
    local base=y+h-16
    local wood=K.Pic(nil,x-4,base-15,w+8,(w+8)*64/512,nil,{file=DIR.."tray"})
    wood.turned=true
    local half=w/2
    local mid,tip=x+half,0
    local places={}
    local cell=half/3.35
    for _,kind in ipairs({"water","food"}) do
        local left=kind=="water" and x+cell*.62 or x+half+cell*.55
        for i=0,5 do
            local on=i<counts[kind]
            local row=floor(i/3)
            local tx,ty=left+(i%3)*cell+(row>0 and cell*.18 or 0),base-19-row*27
            local t=A.Loose(kind,tx,ty,1)
            local move=K.Mover(t,0,0)
            local sx,sy=from[kind][1],from[kind][2]
            local spin=kind=="food" and 3 or -2.2
            local k=0
            local function place()
                if k<.01 then t:SetAlpha(0) return end
                local q=min(k,1)
                local size=32+(50-32)*q
                local px=sx+(tx-sx)*k
                local py=sy+(ty-sy)*k-sin(q*pi)*34
                t:SetAlpha(1)
                t:SetRotation(-(1-min(k,1.3))*spin-tip)
                move(px-(py-base)*tip-size/2,py+(px-mid)*tip-size/2,size,size)
            end
            places[#places+1]=place
            M.Bind("stack "..kind..i,on and 1 or 0,on and "throw" or "slide",function(v) k=v place() end,.004)
        end
    end
    M.Bind("tray",0,"release",function(v)
        tip=v*.03
        wood:SetRotation(-tip)
        for i=1,#places do places[i]() end
    end,.02)
end

---------------------------------------------------------------------------
-- The imp. A pose is a picture cell. Springs only move and squash him.
---------------------------------------------------------------------------
A.ACT={stand=0,blink=1,left=2,right=3,up=4,down=5,wave=6,crouch=8,jump=9,cheer=11,cheer2=12,letter=13,shrug=14,sit=16,sleep=17,
    bread=19,water=20,chat=21,wide=22,seal=23,seal_left=25,seal_right=26,seal_up=27,seal_down=28}
function A.ImpOn() return not W.db or W.db.imp~=false end
-- pose: a name from ACT, or a number of minutes on the clock to point at.
-- o: hit (false for no click area), hint, letter, move (spring for his walk),
-- spin (he turns as he shrinks), eyes (his eyes follow the mouse, returns the check)
function A.Imp(key,x,y,z,pose,o)
    if not A.ImpOn() then return end
    local shade=K.Pic(nil,0,0,1,1,nil,{z=3,file=DIR.."imp_acts",cell={0,.125,.75,1},alpha=.9})
    local t=K.Pic(nil,0,0,1,1,nil,{z=4,file=DIR.."imp_acts"})
    local spin=o and o.spin and not M.Still()
    local showing,busy
    local function cell(p)
        local sheet,i="imp_acts",A.ACT[p]
        if type(p)=="number" then sheet,i="imp_point",max(0,min(29,floor(p*2+.5))) p="point"..i end
        if p==showing then return end
        showing=p
        t:SetTexture("Interface\\AddOns\\Wuber\\Media\\"..DIR..(spin and "imp_jump" or sheet))
        if spin then t:SetTexCoord(0,1,0,1) return end
        t:SetTexCoord(i%8/8,(i%8+1)/8,floor(i/8)/4,(floor(i/8)+1)/4)
    end
    cell(pose)
    -- From one driver to the next his arm sweeps through the minutes between.
    if type(pose)=="number" then
        M.Bind(key.." aim",pose,"slide",function(v) pose=v if not busy then cell(v) end end,.05)
    else M.Forget(key.." aim") end
    local X,Y,Z,hop=x,y,z,0
    local move,under=K.Mover(t,0,0),K.Mover(shade,0,0)
    local function place()
        local s=122*max(Z,0)
        if s<2 then t:SetAlpha(0) shade:SetAlpha(0) return end
        local up=max(0,hop)*Z
        local squash=max(-.3,min(.45,-hop*.002))
        t:SetAlpha(1)
        if spin then
            local a=(1-clip01(Z))*2.0944
            local reach=.34375*s
            t.turned=true
            t:SetRotation(-a)
            move(X+sin(a)*reach-s/2,Y-up-cos(a)*reach-s/2,s,s)
        else move(X-s/2*(1+squash*.5),Y-up-s*.84375*(1-squash),s*(1+squash*.5),s*(1-squash)) end
        shade:SetAlpha(.9*(1-min(.75,up/60)))
        under(X-s/2,Y-s*.84375,s,s)
    end
    local walk=o and o.move or "page"
    M.Bind(key.." x",x,walk,function(v) X=v place() end,.05)
    M.Bind(key.." y",y,walk,function(v) Y=v place() end,.05)
    M.Bind(key.." z",z,"pop",function(v) Z=v place() end,.004)
    M.Bind(key.." hop",0,"hop",function(v) hop=v place() end,.1)
    place()
    local letter,cheer=false,false
    local function rest() busy=letter or cheer if not busy then cell(pose) end end
    M.Run("imp letter",.34,0,function(k)
        letter=o and o.letter and k<1 or false
        if letter then cell("letter") end
        rest()
    end)
    M.Run("imp cheer",.6,0,function(k)
        cheer=k<1
        if cheer then cell((k<.14 or k>.9) and "cheer2" or "cheer") end
        rest()
    end)
    if not o or o.hit~=false then
        K.Hit("imp",x-26,y-76*z,52,70*z,function()
            M.Mark("imp cheer")
            M.Kick(key.." hop",nil,210,"hop",0)
            U.Draw()
        end,o and o.hint or "Your familiar. He runs the errands.")
    end
    if not (o and o.eyes) then return end
    -- Called from the page's own tick, five times a second. No loop of its own.
    return function()
        if busy or M.Still() then return end
        local mx,my=GetCursorPosition()
        mx,my=W.Plain(mx),W.Plain(my)
        local f=U.frame
        local scale,left,top=f:GetEffectiveScale(),f:GetLeft(),f:GetTop()
        if not (mx and my and left and top and scale>0) then return end
        local dx,dy=mx/scale-left-x,top-my/scale-(y-44*z)
        local far=max(abs(dx),abs(dy))
        local look=(far<26 or far>420) and pose or
            (pose=="seal" and "seal_" or "")..(abs(dx)>abs(dy) and (dx<0 and "left" or "right") or (dy<0 and "up" or "down"))
        cell(look)
    end
end
function A.Hop(key,v) if A.ImpOn() then M.Kick(key.." hop",nil,v,"hop",0) end end

---------------------------------------------------------------------------
-- Light that crosses the page once, above everything and never clickable
---------------------------------------------------------------------------
local over
local function light(i)
    if not over then
        over=CreateFrame("Frame",nil,U.frame)
        over:SetAllPoints(U.frame)
        over:SetFrameLevel(U.frame:GetFrameLevel()+18)
        over.n={}
    end
    local t=over.n[i]
    if not t then
        t=over:CreateTexture(nil,"OVERLAY")
        W.Phone.Icon(t,"glow")
        over.n[i]=t
    end
    return t
end
local function dot(i,x,y,r,c,a)
    local t=light(i)
    if a<=.01 then t:Hide() return end
    t:SetBlendMode(W.palette.light and "BLEND" or "ADD")
    t:SetVertexColor(c[1],c[2],c[3],1)
    t:ClearAllPoints()
    t:SetPoint("CENTER",over,"TOPLEFT",x,-y)
    t:SetSize(2*r,2*r)
    t:SetAlpha(min(1,a))
    t:Show()
end
-- From one place to another along a bow, then nine sparks. 0.62 s.
function A.Fly(ax,ay,bx,by,bow)
    if U.Square() then return end
    local C=W.palette
    local gold,accent=C.gold,K.Mix(C.accent,WHITE,.26)
    M.Free("fly",.62,function(k)
        if k>=1 then if over then for _,t in pairs(over.n) do t:Hide() end end return end
        local f=clip01(k/.62)
        local u=f*f*(2.1-1.1*f)
        local mx,my=(ax+bx)/2+bow,(ay+by)/2
        for i=0,14 do
            local q=u-i*.026
            if f<1 and q>0 then
                q=clip01(q)
                local p=1-q
                dot(i+1,p*p*ax+2*p*q*mx+q*q*bx,p*p*ay+2*p*q*my+q*q*by,13*(1-i/16),i%4==3 and accent or gold,.9*(1-i/15))
            else dot(i+1,0,0,1,gold,0) end
        end
        local l=clip01((k-.58)/.42)
        dot(16,bx,by,46,gold,l>0 and .7*(1-l)^2 or 0)
        for i=1,9 do
            local a=i*2*pi/9+i*.7
            local far=(26+(i*7)%19)*M.Out(l)
            dot(16+i,bx+cos(a)*far,by+sin(a)*far+24*l*l,5*(1-l*.6),i%3==0 and accent or gold,l>0 and 1.1*(1-l) or 0)
        end
    end)
end
-- Seven sparks around a marker that just arrived.
function A.Burst(key,cx,cy,t)
    local C=W.palette
    local c=K.Mix(C.accent,WHITE,C.light and 0 or .4)
    for i=1,7 do
        local p=K.Pic("glow",cx,cy,1,1,c,{z=5,add=true,alpha=0})
        local move=K.Mover(p,cx,cy)
        local a=i*2*pi/7+(key%5)
        M.Since(t,.5,function(k)
            if k>=1 or GetTime()<t then p:SetAlpha(0) return end -- not yet, or over
            local far,r=(14+(i*5)%16)*M.Out(k),5*(1-k*.6)
            p:SetAlpha(clip01(1.2-k*1.2))
            move(cx+cos(a)*far-r,cy+sin(a)*far-r,2*r,2*r)
        end)
    end
end
