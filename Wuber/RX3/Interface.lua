-- SPDX-License-Identifier: GPL-3.0-only
-- Module: RX3.Interface
-- The Wuber frame, the drawing kit and the page change, for both layouts.
-- 4.2.6 UI/Kit, Phone and Window proportions, with the RX3 Next page system.
--
-- Three layers. A shell (phone or window, tabs, title bar), one page frame that
-- may slide and fade, and the click areas. A click area never moves: a press
-- only drops the painted face. Request buttons are not here, see Request.lua.
--
-- Widgets are pooled by what they are. Buttons and edit boxes keep their own
-- frame by id, so a redraw never hides one under the mouse and typed words,
-- cursor and focus survive a switch between the two layouts.
local _, W = ...
W.Module("RX3.Interface", {"Theme.Tokens","RX3.Labels","RX3.Studio","RX3.Motion","RX3.Phone","RX3.Window"})
local U={controls={},buttons={},fields={}}
W.UI=U
local K={}
W.Kit=K
local L,P,M=W.L,W.Phone,W.Motion
local WHITE,BLACK={1,1,1},{0,0,0}
local floor,min,max,abs=math.floor,math.min,math.max,math.abs
local f,cur,drawing
local function none() end

---------------------------------------------------------------------------
-- Layout
---------------------------------------------------------------------------
local SIZE={phone={376,657},window={510,570}}
function U.Layout() return W.db and W.db.layout or "phone" end
function U.Square() return U.Layout()=="window" end
-- The free area of a page that both layouts share: left, top, width, bottom.
function U.Area(titled)
    if U.Square() then return 22,titled and 168 or 128,466,528 end
    return 26,90,324,512
end
-- Older forms were drawn 510 wide. The window shows them as they are. The phone
-- squeezes them, and their separate secure controls, with the same numbers.
function U.Box(x,y,w,h)
    if U.Square() then return x,y,w,h end
    return 26+(x-22)*324/466,91+(y-156)*1.29,w*324/466,h*1.29
end

---------------------------------------------------------------------------
-- Pools. A container is a frame plus everything drawn on it.
---------------------------------------------------------------------------
local function container(frame,x,y)
    return {f=frame,x=x or 0,y=y or 0,rounds={},rects={n=0},pics={n=0},texts={n=0},groups={n=0}}
end
local function begin(c)
    for _,p in pairs(c.rounds) do p.n=0 end
    c.rects.n,c.pics.n,c.texts.n=0,0,0
    for i=1,#c.groups do begin(c.groups[i]) end
    c.groups.n=0
end
local function spare(pool,clear)
    for i=pool.n+1,#pool do
        if clear then pool[i]:SetText("") end
        pool[i]:Hide()
    end
end
local function finish(c)
    for _,p in pairs(c.rounds) do spare(p) end
    spare(c.rects) spare(c.pics) spare(c.texts,true)
    for i=1,#c.groups do
        local g=c.groups[i]
        if i<=c.groups.n then finish(g)
        else begin(g) finish(g) g.cut:Hide() end
    end
end
local function take(pool,make)
    pool.n=pool.n+1
    local o=pool[pool.n]
    if not o then o=make(cur.f) pool[pool.n]=o end
    return o
end
local function anchor(o,x,y,w,h)
    o:ClearAllPoints()
    o:SetPoint("TOPLEFT",cur.f,"TOPLEFT",x-cur.x,cur.y-y)
    if w then o:SetSize(w,h) end
end
-- Draw into another container, in page units all the way down.
local function into(c,fn,...)
    local keep=cur
    cur=c
    fn(...)
    cur=keep
end

---------------------------------------------------------------------------
-- Colour, shapes, pictures
---------------------------------------------------------------------------
local function colour(c)
    if type(c)=="string" then return W.palette[c] end
    return c
end
K.Colour=colour
function K.Mix(a,b,k)
    a,b=colour(a),colour(b)
    return {a[1]+(b[1]-a[1])*k,a[2]+(b[2]-a[2])*k,a[3]+(b[3]-a[3])*k}
end
local mix=K.Mix
function K.Radius(r) return U.Square() and min(r,3) or r end
local function newRect(frame) return frame:CreateTexture(nil,"BACKGROUND") end
-- o: layer, z, alpha
function K.Rect(x,y,w,h,c,o)
    local t=take(cur.rects,newRect)
    c=colour(c)
    t:SetDrawLayer(o and o.layer or "BORDER",o and o.z or 0)
    t:SetColorTexture(c[1],c[2],c[3],o and o.alpha or c[4] or 1)
    anchor(t,x,y,w,h)
    t:Show()
    return t
end
-- A rounded shape. to: second colour for a soft top light. o: layer, z, alpha
function K.Fill(x,y,w,h,r,c,to,o)
    local layer,z=o and o.layer or "BORDER",o and o.z or 0
    local key=layer..z
    local pool=cur.rounds[key]
    if not pool then pool={n=0} cur.rounds[key]=pool end
    local s=take(pool,function(frame) return P.Round(frame,layer,z,r,0,0,1,1) end)
    s.radius,s.w=r,nil
    s:Move(x-cur.x,y-cur.y,w,h)
    s:Show()
    P.Ramp(s,colour(c),colour(to or c),o and o.alpha)
    return s
end
local function newPic(frame) return frame:CreateTexture(nil,"ARTWORK") end
-- A cell of the picture sheets, or file="RX3Next\\..." with its own four edges.
-- o: z, alpha, add, turn (radians), file, cell
function K.Pic(name,x,y,w,h,c,o)
    local t=take(cur.pics,newPic)
    t:SetDrawLayer(o and o.layer or "ARTWORK",o and o.z or 0)
    if t.turned then t:SetRotation(0) t.turned=nil end
    if t.gray then t:SetDesaturated(false) t.gray=nil end
    if o and o.file then
        t:SetTexture("Interface\\AddOns\\Wuber\\Media\\"..o.file)
        local e=o.cell
        if e then t:SetTexCoord(e[1],e[2],e[3],e[4]) else t:SetTexCoord(0,1,0,1) end
    else P.Icon(t,name) end
    c=c and colour(c)
    if c then t:SetVertexColor(c[1],c[2],c[3],1) else t:SetVertexColor(1,1,1,1) end
    t:SetAlpha(o and o.alpha or 1)
    t:SetBlendMode(o and o.add and not W.palette.light and "ADD" or "BLEND")
    anchor(t,x,y,w,h)
    if o and o.turn then t:SetRotation(o.turn) t.turned=true end
    t:Show()
    return t
end
-- The portal picture is purple. Other themes take its light and their own colour.
function K.Hue(t)
    local C=W.palette
    if C.name=="Classic" or C.name=="Arcane Plasma" then return end
    t:SetDesaturated(true)
    t:SetVertexColor(C.accent[1],C.accent[2],C.accent[3],1)
    t.gray=true
end
-- Moves a region or group that was drawn into the current container.
function K.Mover(o,x,y)
    local c=cur
    return function(nx,ny,w,h)
        o:ClearAllPoints()
        o:SetPoint("TOPLEFT",c.f,"TOPLEFT",(nx or x)-c.x,c.y-(ny or y))
        if w then o:SetSize(w,h) end
    end
end
-- Raised panel: light along the top, shade along the bottom.
function K.Card(x,y,w,h,o)
    local C=W.palette
    local r=K.Radius(o and o.r or 14)
    local c=colour(o and o.col or "card")
    if o and o.flat then K.Fill(x,y,w,h,r,c,nil,{layer="BACKGROUND",z=2}) return end
    local hi=mix(c,C.light and WHITE or mix(C.accent,WHITE,.5),C.light and .9 or .16)
    local lo=mix(C.bg,BLACK,C.light and .16 or .5)
    K.Fill(x,y,w,h+1,r,hi,lo,{layer="BACKGROUND",z=1})
    K.Fill(x,y+1,w,h-1,r,mix(c,C.light and WHITE or C.accent,C.light and .25 or .05),c,{layer="BACKGROUND",z=2})
end
function K.Rule(x,y,w,alpha) return K.Rect(x,y,w,1,"line",{layer="BACKGROUND",z=3,alpha=alpha}) end

---------------------------------------------------------------------------
-- Words
---------------------------------------------------------------------------
-- WoW measures a brand new string with a stand-in font until the real one has
-- loaded. Whenever a page makes one, measure the page again a moment later.
local function measureAgain()
    U.measure=GetTime()+.1
    if U.clock then U.clock:Show() end
end
local function newText(frame)
    local t=frame:CreateFontString(nil,"OVERLAY")
    W.Theme.Font(t,false,12)
    measureAgain()
    return t
end
local function typeface(t,size,o,s)
    if o.d then W.Theme.Heading(t,size,s) else W.Theme.Font(t,o.b,size) end
end
-- The whole line's width, even when the string is drawn cut off.
local function wide(t) return t.GetUnboundedStringWidth and t:GetUnboundedStringWidth() or t:GetStringWidth() end
-- Step the size down until the words fit. 12 is the floor in the new pages.
local function fit(t,s,size,o,w,h)
    local low=o.min or min(size,12)
    if W.LocaleFont or (GetLocale and GetLocale()~="enUS" and GetLocale()~="enGB") then low=min(low,10) end
    t:SetWordWrap(o.wrap or false)
    t:SetSpacing(o.wrap and o.lead or 0)
    typeface(t,size,o,s)
    t:SetText(s)
    while size>low and ((t.IsTruncated and t:IsTruncated()) or (not o.wrap and wide(t)>w-.5)
            or t:GetStringHeight()>h+(o.wrap and 3 or .5)) do
        size=size-1
        typeface(t,size,o,s)
    end
    return size
end
-- Cut whole characters from the name until name and tail fit the width.
function U.Shorten(t,name,tail,width)
    local cut=name
    t:SetText(name..tail)
    while wide(t)>width-.5 and #cut>1 do
        cut=cut:gsub("[%z\1-\127\194-\244][\128-\191]*$",""):gsub("[%s%-]+$","")
        t:SetText(cut.."…"..tail)
    end
    return t:GetText()
end
local PLAIN={}
-- o: b bold, d heading, al "c" or "r", wrap, min, alpha, name (cut a long name), tail
function K.Text(s,x,y,w,h,size,c,o)
    o=o or PLAIN
    local t=take(cur.texts,newText)
    c=colour(c or "text")
    anchor(t,x,y,w,h)
    t:SetDrawLayer("OVERLAY",o.z or 0)
    t:SetTextColor(c[1],c[2],c[3],1)
    t:SetAlpha(o.alpha or 1)
    t:SetJustifyH(o.al=="c" and "CENTER" or o.al=="r" and "RIGHT" or "LEFT")
    t:SetJustifyV("MIDDLE")
    s=L(tostring(s))
    size=fit(t,s,size,o.wrap and not o.lead and {b=o.b,d=o.d,wrap=true,min=o.min,lead=floor(size*.2+.5)} or o,w,h)
    if o.name then U.Shorten(t,s,o.tail or "",w) end
    t:Show()
    return t
end
function K.Width(s,size,o)
    local t=K.ruler
    if not t then t=newText(f) t:Hide() K.ruler=t end
    t:SetWordWrap(false)
    t:SetWidth(0)
    typeface(t,size,o or PLAIN,s)
    t:SetText(s)
    return t:GetStringWidth()
end

---------------------------------------------------------------------------
-- Groups: part of a page that slides, fades or is cut off at its edges
---------------------------------------------------------------------------
-- Clipping cuts off child frames, so the drawing sits on a frame inside the cut.
local function newGroup(frame)
    local cut=CreateFrame("Frame",nil,frame)
    local inner=CreateFrame("Frame",nil,cut)
    inner:SetAllPoints(cut)
    local g=container(inner)
    g.cut=cut
    return g
end
-- o: clip, up (levels over the page). Returns the group. group.Move(x,y,alpha) never moves a click area.
function K.Group(x,y,w,h,o,fn,...)
    local home=cur
    home.groups.n=home.groups.n+1
    local g=home.groups[home.groups.n]
    if not g then g=newGroup(home.f) home.groups[home.groups.n]=g end
    local level=home.f:GetFrameLevel()+1+(o and o.up or 0)
    g.cut:SetClipsChildren(o and o.clip or false)
    g.cut:SetFrameLevel(level)
    g.f:SetFrameLevel(level)
    g.cut:SetSize(w,h)
    g.x,g.y=x,y
    g.Move=function(nx,ny,alpha)
        g.cut:ClearAllPoints()
        g.cut:SetPoint("TOPLEFT",home.f,"TOPLEFT",(nx or x)-home.x,home.y-(ny or y))
        if alpha then g.cut:SetAlpha(max(0,min(1,alpha))) end
    end
    g.Move(x,y,1)
    g.cut:Show()
    into(g,fn,...)
    return g
end

---------------------------------------------------------------------------
-- Buttons
---------------------------------------------------------------------------
local function clip01(v) return v<0 and 0 or v>1 and 1 or v end
-- The face drops onto its lip when pressed. Only paint moves.
local function paint(b)
    local C,kind,hv,pr=W.palette,b.kind,b.hv or 0,b.pr or 0
    if kind=="none" then return end
    if kind=="bare" then
        if hv<.01 then b.fill:Hide() return end
        b.fill:Show()
        P.Ramp(b.fill,C.hover,C.hover,hv*.8)
        return
    end
    local c=b.col
    c=mix(c,b.strong and WHITE or C.light and mix(C.accent,WHITE,.55) or C.accent,hv*(b.strong and .13 or .16))
    c=mix(c,BLACK,clip01(pr)*.08)
    P.Ramp(b.fill,b.strong and mix(c,WHITE,.12) or c,c)
    b.face:ClearAllPoints()
    b.face:SetPoint("TOPLEFT",b.view,"TOPLEFT",0,-min(2,b.drop)*pr)
end
local function say(rest)
    local t=U.status
    if not t then return end
    local b=not rest and U.hover
    local note=U.note and (U.legacy or GetTime()<(U.noteUntil or 0)) and U.note
    U.last=note or U.foot or ""
    -- One line. Messages from the game or the channel can be long, so they may shrink a little.
    local function put(s)
        t:SetText(s)
        if U.legacy then return end
        local size=12
        W.Theme.Font(t,false,size)
        while size>10 and wide(t)>t:GetWidth()-.5 do size=size-1 W.Theme.Font(t,false,size) end
    end
    if not note and b and b.hint and b.hint~="" then
        put("")
        t:SetTextColor(unpack(W.palette.muted))
        if b.hintTail then U.Shorten(t,b.hint,b.hintTail,t:GetWidth()) else put(b.hint) end
        return
    end
    if note and U.noteTail then put("") U.Shorten(t,note,U.noteTail,t:GetWidth()) U.last=note..U.noteTail else put(U.last) end
    t:SetTextColor(unpack(W.palette[note and not U.legacy and "text" or "muted"]))
end
-- A secure Request sits outside the page but speaks on the same line. A whisper
-- too long for it keeps the page's own words instead of a half command.
function U.Hover(b,only)
    if only and U.hover~=only then return end
    U.hover=b
    say()
    local t=U.status
    if b and t and not U.legacy and wide(t)>t:GetWidth() then say(true) end
end
local function enter(self)
    if self.id and not self.off then M.To("h:"..self.id,1,"press") end
    if self.hint and self.hint~="" then U.hover=self say() end
end
local function leave(self)
    if self.id then
        M.To("h:"..self.id,0,"press")
        M.To("p:"..self.id,0,"release")
    end
    if U.hover==self then U.hover=nil say() end
end
-- Light spreads once from where you clicked.
local function ripple(b)
    if not b.tapX or b.kind=="none" then return end
    if not b.rip then
        b.rip=CreateFrame("Frame",nil,b.face)
        b.rip:SetAllPoints(b.face)
        b.rip:SetClipsChildren(true)
        local inner=CreateFrame("Frame",nil,b.rip)
        inner:SetAllPoints(b.rip)
        b.glow=inner:CreateTexture(nil,"ARTWORK")
        P.Icon(b.glow,"glow")
    end
    local w,h,x,y=b:GetWidth(),b:GetHeight(),b.tapX,b.tapY
    local reach=math.sqrt(max(x,w-x)^2+max(y,h-y)^2)+6
    local strong=b.strong
    local c=strong and WHITE or W.palette.accent
    b.glow:SetVertexColor(c[1],c[2],c[3],1)
    b.glow:SetBlendMode(W.palette.light and "BLEND" or "ADD")
    M.Free("tap "..b.id,.36,function(k)
        b.rip:SetShown(k<1)
        if k>=1 then return end
        local r=6+reach*M.Out(k)
        b.glow:ClearAllPoints()
        b.glow:SetPoint("CENTER",b.rip,"TOPLEFT",x,-y)
        b.glow:SetSize(r*2,r*2)
        b.glow:SetAlpha((strong and .7 or .55)*(1-k))
    end)
end
local function press(self)
    if self.off or not self.id then return end
    M.To("p:"..self.id,1,"press")
end
local function release(self) if self.id then M.To("p:"..self.id,0,"release") end end
local function click(self)
    if InCombatLockdown() or not self:IsVisible() then return end
    self.tapped=nil
    if not self.off then
        self.tapped=GetTime()
        local x,y=GetCursorPosition()
        x,y=W.Plain(x),W.Plain(y)
        local scale,left,top=self:GetEffectiveScale(),self:GetLeft(),self:GetTop()
        if x and y and left and top and scale>0 then
            self.tapX=max(0,min(self:GetWidth(),x/scale-left))
            self.tapY=max(0,min(self:GetHeight(),top-y/scale))
        end
    end
    -- A click elsewhere ends typing, and calls off "Tap again to leave".
    if not self.keep then
        for _,a in pairs(U.fields) do if a:HasFocus() then a:ClearFocus() end end
    end
    if not self.tab then U.leaving=nil end
    local action=self.action
    if self.tapped then ripple(self) end
    if action then action() end
end
local function newButton(id)
    local b=CreateFrame("Button",nil,f)
    b.id=id
    b:SetFrameLevel(f:GetFrameLevel()+12)
    b.view=CreateFrame("Frame",nil,U.page.f)
    b.face=CreateFrame("Frame",nil,b.view)
    b.lip=P.Round(b.view,"BACKGROUND",0,14,0,2,1,1)
    b.fill=P.Round(b.face,"BACKGROUND",1,14,0,0,1,1)
    b.box=container(b.face)
    b.caption=b.face:CreateFontString(nil,"OVERLAY")
    b.sub=b.face:CreateFontString(nil,"OVERLAY")
    b.tail=b.face:CreateFontString(nil,"OVERLAY")
    b.glyph=b.face:CreateTexture(nil,"ARTWORK")
    for _,t in ipairs({b.caption,b.sub,b.tail}) do W.Theme.Font(t,true,12) end
    b:SetScript("OnEnter",enter)
    b:SetScript("OnLeave",leave)
    b:SetScript("OnMouseDown",press)
    b:SetScript("OnMouseUp",release)
    b:SetScript("OnClick",click)
    b:SetScript("OnHide",leave)
    measureAgain()
    U.buttons[id]=b
    return b
end
local function within(o,b,x,y,w,h)
    o:ClearAllPoints()
    o:SetPoint("TOPLEFT",b.face,"TOPLEFT",x,-y)
    o:SetSize(w,h)
    o:Show()
end
local function label(b,t,x,y,w,h,s,size,c,o)
    within(t,b,x,y,w,h)
    t:SetJustifyH(o.al=="c" and "CENTER" or o.al=="r" and "RIGHT" or "LEFT")
    t:SetJustifyV("MIDDLE")
    c=colour(c)
    t:SetTextColor(c[1],c[2],c[3],1)
    fit(t,L(s),size,o,w,h)
end
local CENTRE={b=true,al="c"}
-- kind: card, hover, pick, accent, gold, bare (paints on hover only), none (click area only).
-- o: act, hint, tail, off, offAct, size, r, tc, sub, icon, draw(colour), keep, tab, on
function K.Btn(id,x,y,w,h,words,kind,o)
    o=o or PLAIN
    local C=W.palette
    local b=U.buttons[id] or newButton(id)
    b.used=true
    if b.view:GetParent()~=cur.f then b.view:SetParent(cur.f) end
    b.view:SetFrameLevel(cur.f:GetFrameLevel()+1)
    b.face:SetFrameLevel(cur.f:GetFrameLevel()+2)
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y)
    b:SetSize(w,h)
    anchor(b.view,x,y,w,h)
    -- The same button somewhere else: the light from the tap stays behind.
    if b.rip and (b.atX~=x or b.atY~=y or b.atW~=w) then M.Cancel("tap "..id) end
    b.atX,b.atY,b.atW=x,y,w
    kind=kind or "card"
    local off=o.off or false
    b.kind,b.off,b.keep,b.tab,b.on=kind,off,o.keep,o.tab,o.on
    b.action=off and (o.offAct or none) or o.act
    b.hint,b.hintTail=o.hint or (words~="" and L(words) or nil),o.tail
    b.strong=(kind=="gold" or kind=="accent") and not off
    b.drop=(kind=="bare" or kind=="none" or off or h<30) and 0 or U.Square() and 2 or 3
    b.col=off and mix(C.bg,C.card,.7) or colour(kind=="bare" and "hover" or kind=="none" and "card" or kind)
    local tc=o.tc or off and "muted" or kind=="gold" and "ink" or kind=="accent" and "label" or "text"
    local face=h-b.drop
    b.face:SetSize(w,face)
    b.face:ClearAllPoints()
    b.face:SetPoint("TOPLEFT",b.view,"TOPLEFT",0,0)
    local r=K.Radius(o.r or min(h/2,U.Square() and 3 or 17))
    b.fill.radius,b.lip.radius=r,r
    if kind=="none" or kind=="bare" then b.lip:Hide()
    elseif b.drop>0 then
        b.lip:Show()
        b.lip.w=nil
        b.lip:Move(0,2,w,h-2)
        b.lip:SetColorTexture(unpack(mix(b.col,BLACK,b.strong and .42 or C.light and .2 or .5)))
    else b.lip:Hide() end
    if kind=="none" then b.fill:Hide()
    else
        b.fill:Show()
        b.fill.w=nil
        b.fill:Move(0,0,w,face)
    end
    b.caption:Hide() b.sub:Hide() b.tail:Hide() b.glyph:Hide()
    b.caption:SetText("") b.sub:SetText("") b.tail:SetText("")
    b.view:Show()
    b:Show()
    b.box.x,b.box.y=x,y
    begin(b.box)
    if o.draw then into(b.box,o.draw,tc,b)
    elseif o.sub then
        label(b,b.caption,8,face/2-18,w-16,20,words,o.size or 15,tc,CENTRE)
        label(b,b.sub,8,face/2+1,w-16,16,o.sub,12,tc,{al="c"})
    elseif words and words~="" then
        if o.icon then
            local tw=min(w-36,K.Width(L(words),o.size or 14,CENTRE))
            local left=w/2-(tw+20)/2
            within(b.glyph,b,left,face/2-8,16,16)
            P.Icon(b.glyph,o.icon)
            local c=colour(tc)
            b.glyph:SetVertexColor(c[1],c[2],c[3],1)
            label(b,b.caption,left+20,0,tw+2,face,words,o.size or 14,tc,{b=true})
        else
            label(b,b.caption,3,0,w-6,face,words,o.size or 14,tc,o.min and {b=true,al="c",min=o.min} or CENTRE)
            if o.name then U.Shorten(b.caption,L(words),"",w-6) end
        end
    end
    finish(b.box)
    b.hv,b.pr=0,0
    if kind~="none" then
        M.Bind("h:"..id,not off and U.hover==b and 1 or 0,"press",function(v) b.hv=v paint(b) end,.01)
        M.Bind("p:"..id,0,"release",function(v) b.pr=v paint(b) end,.01)
    end
    U.controls[id]=b
    return b
end
function K.Hit(id,x,y,w,h,act,hint,o)
    return K.Btn(id,x,y,w,h,"","none",{act=act,hint=hint,tail=o and o.tail,tab=o and o.tab})
end
-- Plus and minus are two bars, so they are crisp at any size.
function K.Sign(x,y,c,plus)
    K.Rect(x-6,y-1,12,2,c,{layer="ARTWORK",z=2})
    if plus then K.Rect(x-1,y-6,2,12,c,{layer="ARTWORK",z=2}) end
end

---------------------------------------------------------------------------
-- Numbers that roll, checks, steppers, segments, switches
---------------------------------------------------------------------------
-- o: d heading, al, post
function K.Num(key,v,x,y,w,h,size,c,o)
    o=o or PLAIN
    local post=o.post or ""
    local style={b=not o.d,d=o.d,al=o.al or "c",min=size}
    K.Group(x,y,w,h,{clip=true},function()
        local a=K.Text(v..post,x,y,w,h,size,c,style)
        local b=K.Text("",x,y,w,h,size,c,style)
        local moveA,moveB=K.Mover(a,x,y),K.Mover(b,x,y)
        local shown
        M.Bind("n:"..key,v,"slide",function(s)
            if abs(s-v)<.004 then
                a:SetText(v..post) a:SetAlpha(1) moveA(x,y)
                b:SetText("") shown=nil
                return
            end
            local lo=floor(s)
            local k=s-lo
            if shown~=lo then shown=lo a:SetText(lo..post) b:SetText((lo+1)..post) end
            moveA(x,y-k*h*.9) a:SetAlpha(clip01(1.1-k*1.3))
            moveB(x,y+(1-k)*h*.9) b:SetAlpha(clip01(1.1-(1-k)*1.3))
        end,.004)
    end)
end
function K.Check(key,on,x,y,s,c)
    local t=K.Pic("check",x,y,s,s,c or "accent",{z=3})
    local move=K.Mover(t,x,y)
    M.Bind("c:"..key,on and 1 or 0,"pop",function(k)
        if k<.02 then t:SetAlpha(0) return end
        local z=s*(.6+.4*k)*1.25
        t:SetAlpha(clip01(k))
        move(x+s/2-z/2,y+s/2-z/2,z,z)
    end,.01)
end
-- o: name, lo, hi, size, step(d), less, more, post
function K.Stepper(key,x,y,w,h,v,o)
    local bw=min(h-2,42)
    local cy=y+(h-(U.Square() and 2 or 3))/2
    local function edge() U.Message("That’s as far as it goes.") end
    K.Btn(key.."Less",x,y,bw,h,"","hover",{r=11,act=function() o.step(-1) end,hint=o.less or o.name..": one less",
        off=v<=o.lo,offAct=edge,draw=function(c) K.Sign(x+bw/2,cy,c) end})
    K.Num(key,v,x+bw,y,w-2*bw,h,o.size or 18,"accent",{d=o.d,post=o.post})
    K.Btn(key.."More",x+w-bw,y,bw,h,"","hover",{r=11,act=function() o.step(1) end,hint=o.more or o.name..": one more",
        off=v>=o.hi,offAct=edge,draw=function(c) K.Sign(x+w-bw/2,cy,c,true) end})
end
-- The mark under a choice. Its two edges are separate springs, so it stretches
-- towards a tap and can turn round at any moment.
function K.Slab(key,to,w,y,h,r,lo,hi,c,top,o)
    local left,right=to,to+w
    local was=U.slabs[key]
    local forward=was and to>was or false
    if was==to then forward=U.slabDir[key] end
    U.slabs[key],U.slabDir[key]=to,forward
    local s=K.Fill(to,y,w,h,r,top or c,c,o)
    local cx,cy=cur.x,cur.y
    local function place()
        local a=max(lo,min(left,right-20))
        local b=min(hi,max(right,left+20))
        s:Move(a-cx,y-cy,b-a,h)
        P.Ramp(s,colour(top or c),colour(c))
    end
    M.Bind("sl:"..key,to,forward and "page" or "slide",function(v) left=v place() end,.05)
    M.Bind("sr:"..key,to+w,forward and "slide" or "page",function(v) right=v place() end,.05)
end
U.slabs,U.slabDir={},{}
-- opts: {id,words,hint,act}
function K.Segment(key,x,y,w,h,opts,now)
    local C=W.palette
    local cw=w/#opts
    K.Card(x,y,w,h,{r=13,flat=true})
    K.Slab("seg "..key,x+(now-1)*cw+3,cw-6,y+3,h-6,K.Radius(10),x+3,x+w-3,mix(C.pick,C.accent,C.light and 0 or .12))
    for i,q in ipairs(opts) do
        local on=i==now
        K.Btn(q[1],x+(i-1)*cw+3,y+3,cw-6,h-6,q[2],"bare",{act=q[4],hint=q[3],size=13,tc=on and "accent" or "text",on=on,r=10})
    end
end
function K.Toggle(id,x,y,w,h,title,sub,on,act,hint)
    local C=W.palette
    K.Btn(id,x,y,w,h,title,"card",{r=13,act=act,hint=hint or sub,on=on,draw=function()
        local cy,sx=y+h/2-1.5,x+w-52
        K.Text(title,x+12,sub and cy-19 or cy-11,w-72,sub and 20 or 22,14,"text",{b=true})
        if sub then K.Text(sub,x+12,cy,w-72,18,12,"muted") end
        local track=K.Fill(sx,cy-11,40,22,K.Radius(11),C.hover)
        local knob=K.Fill(sx+3,cy-8,16,16,U.Square() and 2 or 8,C.muted,nil,{z=2})
        local cx,oy=cur.x,cur.y
        M.Bind("tg:"..id,on and 1 or 0,"slide",function(k)
            local q=clip01(k)
            local t,n=mix(C.line,C.accent,q),mix(C.muted,C.label,q)
            P.Ramp(track,t,t)
            knob:Move(sx+3+18*k-cx,cy-8-oy,16,16)
            P.Ramp(knob,n,n)
        end,.004)
    end})
end

---------------------------------------------------------------------------
-- Edit boxes
---------------------------------------------------------------------------
local function edge(a)
    local c=W.palette[a:HasFocus() and "accent" or "line"]
    a.edge:SetColorTexture(c[1],c[2],c[3],1)
end
local function hintText(a) a.empty:SetShown((a:GetText() or "")=="" and a.empty.words~=nil) end
local function newEdit(id)
    local a=CreateFrame("EditBox",nil,f)
    a:SetFrameLevel(f:GetFrameLevel()+9)
    a:SetAutoFocus(false)
    a:ClearFocus()
    a.edge=P.Round(a,"BACKGROUND",0,12)
    a.fill=P.Round(a,"BACKGROUND",1,11)
    a.empty=newText(a)
    a.empty:SetJustifyH("LEFT")
    a.empty:SetWordWrap(false)
    a.icon=a:CreateTexture(nil,"ARTWORK")
    a:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    a:SetScript("OnEnterPressed",function(self)
        self:ClearFocus()
        if self.submit then self.submit() end
    end)
    a:SetScript("OnTextChanged",function(self)
        hintText(self)
        if self.changed then self.changed(self:GetText()) end
    end)
    a:SetScript("OnEditFocusGained",function(self) edge(self) if not self.held then self:HighlightText() end end)
    a:SetScript("OnEditFocusLost",edge)
    a:SetScript("OnEnter",enter)
    a:SetScript("OnLeave",leave)
    a:SetScript("OnHide",leave)
    U.fields[id]=a
    return a
end
-- o: icon, pad (room on the right), empty, max, changed, submit, hint, size
function K.Field(id,x,y,w,h,value,o)
    local C=W.palette
    local a=U.fields[id] or newEdit(id)
    local fresh=not a.used and not a.was
    a.used=true
    a:ClearAllPoints()
    a:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y)
    a:SetSize(w,h)
    W.Theme.Font(a,false,o.size or 15)
    a:SetTextInsets(o.icon and 34 or 10,(o.pad or 0)+8,0,0)
    local r=K.Radius(12)
    a.edge.radius,a.fill.radius=r,max(1,r-1)
    a.edge.w,a.fill.w=nil,nil
    a.edge:Show() a.fill:Show()
    a.edge:Move(0,0,w,h)
    a.fill:Move(1.5,1.5,w-3,h-3)
    local c=mix(C.bg,C.hover,C.light and .25 or .55)
    a.fill:SetColorTexture(c[1],c[2],c[3],1)
    edge(a)
    a:SetTextColor(unpack(C.text))
    a:SetMaxLetters(o.max or 70)
    a.icon:SetShown(o.icon~=nil)
    if o.icon then
        P.Icon(a.icon,o.icon)
        a.icon:SetVertexColor(unpack(C.accent))
        a.icon:ClearAllPoints()
        a.icon:SetPoint("LEFT",a,"LEFT",o.icon=="pin" and 6 or 11,0)
        a.icon:SetSize(o.icon=="pin" and 28 or 18,o.icon=="pin" and 28 or 18)
    end
    a.empty.words=o.empty
    a.empty:ClearAllPoints()
    a.empty:SetPoint("LEFT",a,"LEFT",o.icon and 34 or 10,0)
    a.empty:SetSize(w-(o.icon and 34 or 10)-(o.pad or 0)-8,h)
    W.Theme.Font(a.empty,false,min(o.size or 15,13))
    a.empty:SetTextColor(unpack(C.muted))
    a.empty:SetText(o.empty or "")
    value=value or ""
    -- Words in the box belong to the player until the page really has new ones.
    if a:GetText()~=value and (fresh or a.given~=value) then
        a.changed=nil
        a:SetText(value)
    end
    a.given=value
    a.changed,a.submit,a.hint=o.changed,o.submit,o.hint
    hintText(a)
    a:Show()
    U.controls[id]=a
    return a
end

---------------------------------------------------------------------------
-- The older forms, on the same kit
---------------------------------------------------------------------------
function U.Line(x,y,w,h,c) return K.Rect(x,y,w,h,c,{layer="BACKGROUND",z=6}) end
function U.Rect(x,y,w,h,c)
    local a,b,d,e=U.Box(x,y,w,h)
    return U.Line(a,b,d,e,c)
end
function U.Pic(x,y,w,h,name,style) return K.Pic(name,x,y,w,h,style) end
local AL={CENTER="c",RIGHT="r"}
function U.Label(x,y,w,h,s,size,c,heavy,align,wrap)
    return K.Text(s,x,y,w,h,size or 13,c,{b=heavy,al=AL[align],wrap=wrap,lead=0,min=10})
end
function U.Text(x,y,w,h,s,size,c,heavy,align)
    if y==128 and w==466 then return U.Title(s,U.back) end
    local a,b,d,e=U.Box(x,y,w,h)
    return U.Label(a,b,d,e,s,size,c,heavy,align,h>=30 or (#s>36 and h>=20))
end
function U.Pill(id,x,y,w,h,words,fn,style,hint,tail)
    return K.Btn(id,x,y,w,h,words,style,{act=fn,hint=hint,tail=tail,size=h>=34 and 14 or 12,min=10})
end
function U.Button(id,x,y,w,h,s,fn,active,hint)
    local a,b,c,d=U.Box(x,y,w,h)
    return U.Pill(id,a,b,c,d,s,fn,active and "accent" or "card",hint)
end
function U.Glyph(b,name,x,y,w,h,c)
    within(b.glyph,b,x,y,w,h)
    P.Icon(b.glyph,name)
    if c then b.glyph:SetVertexColor(unpack(colour(c))) else b.glyph:SetVertexColor(1,1,1) end
end
-- A title over a smaller line, in a button.
function U.Pair(b,title,sub,offset,c,detail,center)
    local w,h=b:GetWidth(),b:GetHeight()-b.drop
    local x=center and 5 or offset or 12
    local room=w-x-(center and 5 or 10)
    local al=center and "c" or "l"
    label(b,b.caption,x,h/2-20,room,21,title,16,c or "text",{b=true,al=al,min=10})
    label(b,b.sub,x,h/2+1,room,18,sub,12,detail or "muted",{al=al,min=10})
end
function U.Field(id,x,y,w,value,limit,changed,submit,hint)
    local a,b,c,d=U.Box(x,y,w,33)
    return K.Field(id,a,b,c,d,value,{max=limit,changed=changed,submit=submit,hint=hint,size=13})
end

---------------------------------------------------------------------------
-- Title bar, tabs, hint line
---------------------------------------------------------------------------
-- A title-bar icon bounces once when tapped.
local function iconButton(id,x,name,fn,hint,o)
    return K.Btn(id,x,46,32,32,"","card",{r=16,act=fn,hint=hint,keep=o and o.keep,draw=function(c,b)
        local big=name=="to_window" and 22 or 20
        local t=K.Pic(name,x+16-big/2,46+14.5-big/2,big,big,c)
        local move=K.Mover(t,0,0)
        M.Since(b.tapped,.45,function(k)
            local z=big*(1+.2*math.sin(k*math.pi))
            move(x+16-z/2-(name=="back" and 3*math.sin(k*math.pi) or 0),60.5-z/2,z,z)
        end)
    end})
end
function U.Title(s,back,hint)
    if U.Square() then
        if back then
            K.Btn("goBack",22,128,30,28,"","card",{act=back,hint=hint or "Back",draw=function(c) K.Pic("back",28,132,18,18,c) end})
        end
        return K.Text(s,back and 62 or 22,126,360,32,22,"text",{d=true,min=14})
    end
    if back then iconButton("goBack",26,"back",back,hint or "Back") end
    return K.Text(s,back and 64 or 26,44,back and 132 or 172,36,back and 24 or 26,"text",{d=true,min=13})
end
local function openRide()
    if W.Discovery.Current() then W.Show("Drivers") else W.Show("Home") end
end
local RIDE={Home=1,Ride=1,Drivers=1,Together=1,Board=1}
local DRIVE={Drive=1,Live=1}
function U.Section()
    local t=U.tab
    if DRIVE[t] then return "Drive" end
    if t=="Record" or t=="Trips" then return "Trips" end
    if t=="Eats" then return "Eats" end
    if RIDE[t] then return "Ride" end
    return "Ride"
end
local ORDER={Ride=1,Trips=2,Drive=3,Eats=4}
-- Leaving a shift goes offline, so a stray tap asks first. The second tap counts
-- from 0.4 s, so a double-click isn't a yes, to 4 s, while the question shows.
local function goTab(tab)
    local board=W.Board
    if tab=="Drive" and board.OnDuty() then
        U.leaving=nil
        if U.sheet then U.dir=-1 U.sheet=nil U.Draw() end
        return
    end
    -- Ride is where your drivers are. Tapping it again doesn't throw them away.
    if tab=="Ride" and U.tab=="Board" and not U.sheet then
        if W.view.asked then W.view.asked=nil U.dir=-1 U.Draw() end
        return
    end
    if board.OnDuty() then
        local now=GetTime()
        local q=U.leaving
        local d=q and q.tab==tab and now-q.at
        if d and d<.4 then return end
        if not d or d>4 then
            U.leaving={tab=tab,at=now}
            U.Message("Leaving takes you offline. Tap again to leave.")
            return
        end
    end
    U.leaving=nil
    U.dir=ORDER[tab]>=ORDER[U.Section()] and 1 or -1
    if U.sheet and U.Section()==tab then U.dir=-1 U.sheet=nil U.Draw() return end
    if tab=="Ride" then openRide() else W.Show(tab) end
end
local function badge(x,y,s)
    local n=W.Live and W.Board.OnDuty() and W.Live.Waiting() or 0
    K.Group(x-s/2,y-s/2,s,s,{up=4},function()
        local disc=K.Fill(x-s/2,y-s/2,s,s,K.Radius(s/2),"you")
        local t=K.Text(n>0 and n or "",x-s/2,y-s/2,s,s,12,{.11,.1,.17},{b=true,al="c"})
        M.Bind("badge",n>0 and 1 or 0,"pop",function(k)
            k=max(0,k)
            if k<.05 then disc:Hide() else
                disc:Show()
                disc:Move(s/2-s/2*k,s/2-s/2*k,s*k,s*k)
                P.Ramp(disc,W.palette.you,W.palette.you)
            end
            t:SetAlpha(clip01(k))
        end,.01)
    end)
end
local ANIM={Ride=0,Trips=28,Drive=56}
local function tabPicture(tab,x,y,active)
    local b=U.buttons[tab]
    local t=b and b.tapped
    if tab=="Eats" then
        local pic=K.Pic("eats",x+5,y+5,80,40)
        M.Since(t,.9,function(k) pic:SetRotation(k<1 and -math.sin(k*12.566)*.14*(1-k) or 0) end)
        pic.turned=true
        return
    end
    local still=K.Pic("tab_"..tab:lower(),x+33.5,y+5,22,22,active and "accent" or "muted")
    if W.palette.name~="Classic" then return end
    local film=K.Pic(nil,x+22,y-6.5,45,45,nil,{file="rx3_tabs_anim",z=1,alpha=0})
    M.Since(t,28/30,function(k)
        if k>=1 then film:SetAlpha(0) still:SetAlpha(1) return end
        local n=ANIM[tab]+floor(k*28)
        local l,top=(n%10)*102+3,floor(n/10)*102+3
        film:SetTexCoord(l/1024,(l+96)/1024,top/1024,(top+96)/1024)
        film:SetAlpha(1) still:SetAlpha(0)
    end)
end
local function phoneTabs()
    local C,here=W.palette,U.Section()
    K.Slab("tab",10+(ORDER[here]-1)*89,89,582,50,13,10,366,C.pick,mix(C.pick,C.accent,C.light and 0 or .16))
    for tab,i in pairs(ORDER) do
        local x,active=10+(i-1)*89,tab==here
        tabPicture(tab,x,581,active)
        if tab~="Eats" then K.Text(tab,x+4,610,81,20,13,active and "accent" or "muted",{b=active,al="c"}) end
        K.Btn(tab,x,581,89,51,"","bare",{act=function() goTab(tab) end,tab=true,r=13,
            hint=tab=="Drive" and W.Board.OnDuty() and "Back to your shift" or tab=="Eats" and "Wuber Eats" or L(tab)})
    end
    badge(10+2*89+62,590,18)
end
local function windowTabs()
    local here=U.Section()
    for i,tab in ipairs({"Ride","Drive","Trips","Eats","Studio"}) do
        local x=22+(i-1)*94
        local active
        if tab=="Studio" then active=U.sheet=="Studio" else active=not U.sheet and here==tab end
        K.Btn(tab,x,86,90,32,tab,active and "accent" or "card",{size=13,tab=tab~="Studio",on=active,
            act=tab=="Studio" and function() U.Sheet("Studio",true) end or function() goTab(tab) end,
            hint=tab=="Drive" and W.Board.OnDuty() and "Back to your shift" or tab=="Eats" and "Wuber Eats" or L(tab),
            draw=tab=="Eats" and function() K.Pic("eats",x+15,86,60,30) end or nil})
    end
    badge(22+94+78,97,17)
end
local function switch()
    U.SetLayout(U.Square() and "phone" or "window")
end
local function practise()
    if W.Board.OnDuty() then U.Message("End your shift before practising.") return end
    W.QuickRide()
end
local function bars()
    if U.Square() then
        W.Window.Paint(U.window,U.Stage())
        K.Btn("layout",300,22,34,32,"","card",{act=switch,keep=true,hint="Switch to the Phone layout",
            draw=function(c) K.Pic("to_phone",306,26,22,22,c) end})
        K.Btn("quickRide",340,22,72,32,"Practice","card",{size=13,act=practise,hint="An 8-second simulated pickup."})
        K.Btn("help",418,22,32,32,"?","card",{size=15,act=function() U.Sheet("Help",true) end,hint="Help and commands"})
        K.Btn("close",456,22,32,32,"","card",{act=U.Close,hint="Close Wuber",draw=function(c) K.Pic("close",463,28.5,18,18,c) end})
        if U.view~="First" then windowTabs() end
        return
    end
    P.Paint(U.phone,U.Stage())
    U.phone.footer:SetShown(U.view~="First")
    U.phone.strip:SetShown(U.view~="First")
    if U.view=="First" then return end
    K.Rect(8,578,360,1,"line",{layer="BACKGROUND",z=3,alpha=.8})
    iconButton("layout",202,"to_window",switch,"Switch to the Window layout",{keep=true})
    iconButton("help",242,"question",function() U.Sheet("Help",true) end,"Help and commands")
    iconButton("Studio",282,"gear",function() U.Sheet("Studio",true) end,"Theme Studio")
    iconButton("close",322,"close",U.Close,"Close Wuber")
    phoneTabs()
end
-- What the island or the window header says: words, island width, and whether something runs.
function U.Stage()
    local B,S=W.Board,W.Services
    local eats=U.tab=="Eats" and not U.sheet and W.view.eats.page~="bag"
    if B.OnDuty() then
        local n=W.Live.Waiting()
        if n>0 then return {n==1 and "1 rider" or n.." riders",128,on=true,riders=n} end
        if W.Live.Duty()~="Available" then return {"PAUSED",104,on=true,paused=true} end
        return {"ONLINE",104,on=true}
    elseif W.Discovery.Active() or (U.tab=="Drivers" and W.Discovery.Current()) then return {"PRACTICE",116,on=true}
    elseif S.Route() then return {"LIVE",104,on=true}
    elseif eats then return {"PRACTICE",116} end
    return {U.Square() and "PRIVATE TEST" or "OFF",88}
end

---------------------------------------------------------------------------
-- The frame
---------------------------------------------------------------------------
-- Everything off the page: words gone, edit boxes emptied, nothing left to click.
local function clear()
    if W.Request then W.Request.Clear() end
    M.Stop()
    cur=U.page
    begin(U.page)
    finish(U.page)
    U.controls,U.ticks={},{}
    for _,b in pairs(U.buttons) do
        b.used,b.action,b.hint,b.hintTail,b.tapped=nil,nil,nil,nil,nil
        b.caption:SetText("") b.sub:SetText("") b.tail:SetText("")
        begin(b.box) finish(b.box)
        b:Hide() b.view:Hide()
    end
    for _,a in pairs(U.fields) do
        a.changed,a.submit,a.hint,a.used,a.was,a.given=nil,nil,nil,nil,nil,nil
        a:ClearFocus()
        a:SetText("")
        a:Hide()
    end
    for _,s in pairs({U.foldScene or false,U.bookingScene or false}) do
        if s then s.map:SetScript("OnUpdate",nil) s.map:Hide() end
    end
    U.sheet,U.view,U.note,U.foot,U.hover,U.leaving,U.timer,U.started,U.seconds=nil,nil,nil,nil,nil,nil,nil,nil,nil
    U.slabs,U.slabDir={},{}
    U.clock:Hide()
end
local function tick(_,dt)
    U.beat=(U.beat or 0)+dt
    if U.beat<.2 then return end
    U.beat=0
    if f.moving or InCombatLockdown() then return end
    local now=GetTime()
    if U.note and not U.legacy and now>=(U.noteUntil or 0) then U.note=nil say() end
    local again=U.again
    if U.measure and now>=U.measure then U.measure,again=nil,true end
    for i=1,#U.ticks do again=U.ticks[i](now) or again end
    if again then U.Draw()
    elseif #U.ticks==0 and not U.note and not U.measure then U.clock:Hide() end
end
-- Typing filters a list. The redraw waits for the next beat, never inside the key press.
function U.Later() U.again=true U.clock:Show() end
-- fn(now) five times a second while this page shows. Returning true redraws it.
function U.Tick(fn) U.ticks[#U.ticks+1]=fn end
local function make()
    f=CreateFrame("Frame","WuberLocal",UIParent)
    f:Hide()
    f:SetFrameStrata("DIALOG")
    f:SetSize(376,657)
    f:SetPoint("CENTER")
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self)
        if InCombatLockdown() then return end
        if W.Request then W.Request.Clear() end
        self:StartMoving()
        self.moving=true
    end)
    f:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
        self.moving=nil
        if U.Visible() then U.Draw() end
    end)
    f:SetScript("OnHide",function(self)
        if self.moving then self:StopMovingOrSizing() self.moving=nil end
        clear()
        W.Travel.ClearPin()
        if W.EndSession then W.EndSession() end
    end)
    f:SetScript("OnMouseWheel",function(_,d) if U.wheel then U.wheel(d>0 and -1 or 1) end end)
    f:EnableMouseWheel(false)
    if UISpecialFrames then table.insert(UISpecialFrames,"WuberLocal") end
    U.frame=f
    local function shell(build)
        local s=CreateFrame("Frame",nil,f)
        s:SetPoint("TOPLEFT",f,"TOPLEFT",0,0)
        s:SetFrameLevel(f:GetFrameLevel()+1)
        return build(s)
    end
    f.phone=shell(function(s) s:SetSize(376,657) return P.Build(s) end)
    f.phone.home:SetScript("OnClick",function() if not InCombatLockdown() then U.Close() end end)
    U.phone=f.phone
    U.window=shell(function(s) s:SetSize(510,570) return W.Window.Build(s) end)
    -- The page is cut off at the phone's edge while it slides.
    local cut=CreateFrame("Frame",nil,f)
    cut:SetFrameLevel(f:GetFrameLevel()+2)
    cut:SetClipsChildren(true)
    U.cut=cut
    local page=CreateFrame("Frame",nil,cut)
    page:SetFrameLevel(f:GetFrameLevel()+3)
    U.page=container(page)
    U.status=page:CreateFontString(nil,"OVERLAY")
    W.Theme.Font(U.status,false,12)
    local clock=CreateFrame("Frame",nil,f)
    clock:Hide()
    clock:SetScript("OnUpdate",tick)
    U.clock,U.ticks=clock,{}
end
-- From a page while it draws, this is its resting line. From a click, it shows for 4 s.
-- tail stays whole when the words before it (a name) must be shortened.
function U.Message(s,tail)
    if drawing then U.foot=s or ""
    else
        U.note,U.noteTail,U.noteUntil=s,tail,GetTime()+4
        if s=="" then U.note=nil end
        if U.clock and f:IsShown() then U.clock:Show() end
    end
    say()
end
function U.Visible() return f and f:IsShown() end
function U.Close() if f then f:Hide() end end
function U.Center()
    if f then f:ClearAllPoints() f:SetPoint("CENTER") end
end
-- Where the hint line sits. Older forms have longer hints and a place of their own.
local function hintLine()
    local t=U.status
    t:ClearAllPoints()
    t:SetJustifyV("MIDDLE")
    local function at(x,y,w,h,al,wrap,size)
        t:SetPoint("TOPLEFT",U.page.f,"TOPLEFT",x,-y)
        t:SetSize(w,h)
        t:SetJustifyH(al)
        t:SetWordWrap(wrap)
        W.Theme.Font(t,false,size)
    end
    if U.Square() then
        if U.legacy then at(22,494,466,40,"LEFT",true,12) else at(22,542,466,22,"LEFT",false,12) end
    elseif U.legacy then at(26,525,324,49,"LEFT",true,11)
    else at(12,556,352,20,"CENTER",false,12) end
    t:Show()
end
local LEGACY={Live=true,Record=true,Together=true,Privacy=true}
-- A page says which view it is, so moving between views slides and a redraw doesn't.
function U.View(name) U.view=name end
function U.Draw(msg,tail)
    if not f or not f:IsShown() then return end
    -- A redraw may prove the same Request again. Anything it doesn't prove is swept.
    if W.Request then W.Request.Hold() end
    if W.view.studio and U.sheet~="Studio" and W.view.studio.open then W.view.studio.open=nil W.EndTryOn() end
    drawing=true
    local last=U.view
    M.Begin()
    cur=U.page
    begin(U.page)
    for _,b in pairs(U.buttons) do b.used=nil end
    for _,a in pairs(U.fields) do a.was,a.used=a.used,nil end
    U.controls,U.ticks,U.wheel,U.back,U.foot={},{},nil,nil,""
    U.timer,U.started,U.seconds=nil,nil,nil
    U.sceneUsed,U.foldOn,U.again=nil,nil,nil
    local first=not W.db.layout
    local square=U.Square()
    local tab=first and "First" or U.sheet or U.tab
    U.view=tab
    U.legacy=LEGACY[tab] and not (tab=="Live" and W.Board.OnDuty()) or false
    local size=SIZE[U.Layout()]
    local wide=U.wide and tab=="Drivers" and not W.Discovery.Current()
    local width=size[1]+(wide and 360 or 0)
    f:SetSize(width,size[2])
    local scale=min(W.Scale(),(UIParent:GetWidth()-16)/width,(UIParent:GetHeight()-16)/size[2])
    f:SetScale(max(.35,scale))
    U.phone.frame:SetShown(not square)
    U.window.frame:SetShown(square)
    U[square and "window" or "phone"].frame:SetSize(width,size[2])
    U.cut:ClearAllPoints()
    U.cut:SetPoint("TOPLEFT",f,"TOPLEFT",square and 0 or 8,0)
    U.cut:SetSize(width-(square and 0 or 16),size[2])
    U.page.x,U.page.y=0,0
    U.page.f:SetSize(width,size[2])
    hintLine()
    W.Pages[tab]()
    bars()
    if not msg and (U.legacy or U.view~=last) then U.note=nil end
    drawing=false
    finish(U.page)
    for _,b in pairs(U.buttons) do
        if not b.used and b:IsShown() then
            b.action,b.hint,b.hintTail,b.tapped=nil,nil,nil,nil
            b.caption:SetText("") b.sub:SetText("") b.tail:SetText("")
            b:Hide() b.view:Hide()
        end
    end
    for _,a in pairs(U.fields) do
        a.was=nil
        if not a.used and a:IsShown() then
            a.changed,a.submit,a.hint,a.given=nil,nil,nil,nil
            a:ClearFocus()
            a:SetText("")
            a:Hide()
        end
    end
    if U.foldScene and not U.foldOn then U.foldScene.map:Hide() end
    if U.bookingScene and U.bookingScene~=U.sceneUsed then
        U.bookingScene.map:SetScript("OnUpdate",nil)
        U.bookingScene.map:Hide()
    end
    f:EnableMouseWheel(U.wheel~=nil)
    -- Page change: 20 units sideways on the phone, and a short fade on both.
    local slideX=square and 0 or 8
    M.Bind("page x",0,"page",function(v)
        U.page.f:ClearAllPoints()
        U.page.f:SetPoint("TOPLEFT",U.cut,"TOPLEFT",v-slideX,0)
    end,.05)
    M.Bind("page a",1,"page",function(v)
        v=clip01(v)
        U.page.f:SetAlpha(v)
        for _,a in pairs(U.fields) do if a.used then a:SetAlpha(v) end end
    end,.01)
    if last and last~=U.view then
        if not square then M.Kick("page x",(U.dir or 1)*20,0,"page",0) end
        M.Kick("page a",.72,0,"page",1)
    end
    U.dir=nil
    if msg then U.Message(msg,tail) else say() end
    U.clock:SetShown(#U.ticks>0 or U.note~=nil or U.measure~=nil)
    if W.Request then W.Request.Sweep() end
end
-- Theme Studio, Help and Quiet tools open on top. The page under them, and any
-- search or shift it runs, stays what it was.
function U.Sheet(name,toggle)
    if toggle and U.sheet==name then name=nil end
    U.dir=name and 1 or -1
    U.sheet=name
    U.Draw()
end
-- The switch only redraws. It never sends, searches, ends or resets anything.
function U.SetLayout(name)
    if not SIZE[name] or InCombatLockdown() then return end
    if W.db.layout==name then return end
    W.db.layout=name
    U.slabs,U.slabDir={},{}
    for _,a in pairs(U.fields) do a.held=a:HasFocus() end
    M.Stop()
    U.view=nil
    U.Draw()
    for _,a in pairs(U.fields) do a.held=nil end
end
function U.Open(tab,msg)
    if not f then make() end
    U.tab,U.sheet=tab,nil
    f:Show()
    U.Draw(msg)
end
