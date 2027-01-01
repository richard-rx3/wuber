-- SPDX-License-Identifier: GPL-3.0-only
-- 4.2.6 UI/Kit, Phone and Window proportions. All widgets belong to the
-- handset except the independent, hardware-click-only request buttons.
local _, W = ...
W.Module("RX3.Interface", {"Theme.Tokens","RX3.Labels","RX3.Studio","RX3.Phone"})
local U={buttons={},fields={},labels={},blocks={},controls={},images={},panels={}}
W.UI=U
local L,P=W.L,W.Phone
local f
local WIDTH, HEIGHT = 376,657
local function place(v,x,y,w,h)
    v:ClearAllPoints()
    v:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y)
    v:SetSize(w,h)
    v:Show()
end
-- Retain a single coordinate conversion for older page forms AND their
-- external secure controls. Both must stay aligned after scale changes.
function U.Box(x,y,w,h)
    return 26+(x-22)*324/466,91+(y-156)*1.29,w*324/466,h*1.29
end
local function pool(items,make)
    items.n=(items.n or 0)+1
    if not items[items.n] then items[items.n]=make() end
    return items[items.n]
end
local function rect() return f:CreateTexture(nil,"BACKGROUND",nil,6) end
function U.Line(x,y,w,h,colour)
    local t=pool(U.blocks,rect)
    place(t,x,y,w,h)
    t:SetColorTexture(unpack(W.palette[colour]))
    return t
end
function U.Rect(x,y,w,h,colour)
    local a,b,c,d=U.Box(x,y,w,h)
    return U.Line(a,b,c,d,colour)
end
local function image() return f:CreateTexture(nil,"ARTWORK",nil,4) end
function U.Pic(x,y,w,h,name,style)
    local t=pool(U.images,image)
    place(t,x,y,w,h)
    if name=="portal_still" then
        t:SetTexture("Interface\\AddOns\\Wuber\\Media\\portal_still")
        t:SetTexCoord(0,1,0,1)
    else P.Icon(t,name) end
    if style then t:SetVertexColor(unpack(W.palette[style])) else t:SetVertexColor(1,1,1) end
    return t
end
local function fit(t,value,size,bold,width,height,wrap)
    t:SetWordWrap(wrap)
    W.Theme.Font(t,bold,size)
    t:SetText(value)
    while size>10 and ((t.IsTruncated and t:IsTruncated()) or
            (not wrap and t:GetStringWidth()>width-.5) or t:GetStringHeight()>height+.5) do
        size=size-1
        W.Theme.Font(t,bold,size)
    end
end
local function font() return f:CreateFontString(nil,"OVERLAY") end
function U.Label(x,y,w,h,s,size,colour,heavy,align,wrap)
    local a=pool(U.labels,font)
    place(a,x,y,w,h)
    a:SetTextColor(unpack(W.palette[colour or "text"]))
    a:SetJustifyH(align or "LEFT")
    a:SetJustifyV("MIDDLE")
    fit(a,L(s),size or 13,heavy,w,h,wrap or false)
    return a
end
function U.Text(x,y,w,h,s,size,colour,heavy,align)
    if y==128 and w==466 then
        return U.Label(U.tab=="Live" and 64 or 26,44,U.tab=="Live" and 132 or 172,37,s,20,colour,true,align,true)
    end
    local a,b,c,d=U.Box(x,y,w,h)
    return U.Label(a,b,c,d,s,size,colour,heavy,align,h>=30 or (#s>36 and h>=20))
end
local function enter(self)
    if self.tint then self.fill:SetColorTexture(unpack(W.palette[self.tint])) end
    if U.status and self.hint and self.hint~="" then
        U.hover=self
        if self.hintTail then U.Shorten(U.status,self.hint,self.hintTail,U.status:GetWidth())
        else U.status:SetText(self.hint) end
    end
end
local function leave(self)
    if self.tint then self.fill:SetColorTexture(unpack(W.palette[self.bg])) end
    if U.hover==self then U.hover=nil if U.status then U.status:SetText(U.last or "") end end
end
local function click(self)
    if InCombatLockdown() or not self:IsVisible() then return end
    leave(self)
    if self.action then self.action() end
end
local function newButton()
    local b=CreateFrame("Button",nil,f)
    b.fill=P.Round(b,"BACKGROUND",1,14)
    b.caption=b:CreateFontString(nil,"OVERLAY")
    b.sub=b:CreateFontString(nil,"OVERLAY")
    b.tail=b:CreateFontString(nil,"OVERLAY")
    b.glyph=b:CreateTexture(nil,"ARTWORK")
    b:SetScript("OnEnter",enter)
    b:SetScript("OnLeave",leave)
    b:SetScript("OnClick",click)
    b:SetScript("OnHide",leave)
    return b
end
local function within(o,b,x,y,w,h)
    o:ClearAllPoints()
    o:SetPoint("TOPLEFT",b,"TOPLEFT",x,-y)
    o:SetSize(w,h)
    o:Show()
end
local function face(t,x,y,w,h,label,size,colour,bold,align)
    within(t,t:GetParent(),x,y,w,h)
    t:SetJustifyH(align or "CENTER")
    t:SetJustifyV("MIDDLE")
    t:SetTextColor(unpack(W.palette[colour]))
    fit(t,L(label),size,bold,w,h,false)
end
function U.Pill(id,x,y,w,h,label,fn,style,hint,hintTail)
    local b=pool(U.buttons,newButton)
    place(b,x,y,w,h)
    b.action,b.hint,b.hintTail=fn,hint or L(label),hintTail
    b.bg=style or "card"
    b.tint=b.bg=="gold" and "gold" or b.bg=="accent" and "accent" or "hover"
    b.fill:SetRadius(math.min(h/2,20))
    b.fill:Show()
    b.fill:SetColorTexture(unpack(W.palette[b.bg]))
    b.glyph:Hide()
    b.sub:Hide()
    b.tail:Hide()
    local col=b.bg=="gold" and "ink" or b.bg=="accent" and "label" or "text"
    face(b.caption,4,0,w-8,h,label,h>=38 and 14 or 12,col,true)
    U.controls[id]=b
    return b
end
function U.Button(id,x,y,w,h,s,fn,active,hint)
    local a,b,c,d=U.Box(x,y,w,h)
    return U.Pill(id,a,b,c,d,s,fn,active and "accent" or "card",hint)
end
function U.Glyph(b,name,x,y,w,h,colour)
    within(b.glyph,b,x,y,w,h)
    P.Icon(b.glyph,name)
    if colour then b.glyph:SetVertexColor(unpack(W.palette[colour])) else b.glyph:SetVertexColor(1,1,1) end
end
function U.Pair(b,title,sub,offset,colour,detail,center)
    local w,h=b:GetWidth(),b:GetHeight()
    local x=center and 5 or offset or 12
    local room=w-x-(center and 5 or 10)
    local justify=center and "CENTER" or "LEFT"
    face(b.caption,x,h/2-21,room,22,title,16,colour or "text",true,justify)
    face(b.sub,x,h/2+2,room,19,sub,12,detail or "muted",false,justify)
    -- A long destination can use two lines above the zone name.
    if h>=76 and (b.caption:GetStringWidth()>room or
            (b.caption.IsTruncated and b.caption:IsTruncated())) then
        within(b.caption,b,x,6,room,42)
        fit(b.caption,L(title),14,true,room,42,true)
        within(b.sub,b,x,50,room-16,19)
        fit(b.sub,L(sub),12,false,room-16,19,false)
    end
    b.fill:SetRadius(center and h/2 or 14)
    b.fill:SetColorTexture(unpack(W.palette[b.bg]))
end
-- One line: a wait, a name and a count. Long names lose letters, never the numbers.
function U.Row(b,wait,name,count,picked)
    local w,h=b:GetWidth(),b:GetHeight()
    face(b.caption,12,0,64,h,wait,15,picked and "accent" or "text",true,"LEFT")
    face(b.sub,80,0,w-156,h,"",14,"text",false,"LEFT")
    b.sub:SetText(U.Shorten(b.sub,name,"",w-156))
    face(b.tail,w-74,0,62,h,count,12,picked and "text" or "muted",false,"RIGHT")
    b.fill:SetRadius(11)
end
-- Cut whole characters from the name until name and tail fit the width.
function U.Shorten(t,name,tail,width)
    local cut=name
    t:SetText(name..tail)
    while t:GetStringWidth()>width-.5 and #cut>1 do
        cut=cut:gsub("[%z\1-\127\194-\244][\128-\191]*$",""):gsub("[%s%-]+$","")
        t:SetText(cut.."…"..tail)
    end
    return t:GetText()
end
-- Pages with buttons down to the tabs keep their hint on one line under them.
function U.LowHint()
    U.status:ClearAllPoints()
    U.status:SetPoint("TOPLEFT",f,"TOPLEFT",26,-556)
    U.status:SetSize(324,20)
    U.status:SetJustifyH("CENTER")
    U.status:SetWordWrap(false)
end
function U.IconButton(id,x,y,name,fn,hint)
    local b=U.Pill(id,x,y,32,32,"",fn,"card",hint)
    U.Glyph(b,name,6,6,20,20,"text")
    return b
end
local function newEdit()
    local a=CreateFrame("EditBox",nil,f)
    a:SetAutoFocus(false)
    W.Theme.Font(a,false,13)
    a:SetTextInsets(9,9,0,0)
    a.fill=P.Round(a,"BACKGROUND",0,12)
    a:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    a:SetScript("OnEnterPressed",function(self)
        self:ClearFocus()
        if self.submit then self.submit() end
    end)
    a:SetScript("OnTextChanged",function(self)
        if self.changed then self.changed(self:GetText()) end
    end)
    a:SetScript("OnEditFocusGained",function(self) self:HighlightText() end)
    a:SetScript("OnEnter",enter)
    a:SetScript("OnLeave",leave)
    a:SetScript("OnHide",leave)
    return a
end
function U.Input(id,x,y,w,h,value,limit,changed,submit,hint)
    local a=pool(U.fields,newEdit)
    place(a,x,y,w,h)
    a:SetTextColor(unpack(W.palette.text))
    a.fill:SetColorTexture(unpack(W.palette.hover))
    a:SetMaxLetters(limit)
    a:SetText(value or "")
    a.changed,a.submit,a.hint=changed,submit,hint
    U.controls[id]=a
    return a
end
function U.Field(id,x,y,w,value,limit,changed,submit,hint)
    local a,b,c,d=U.Box(x,y,w,33)
    return U.Input(id,a,b,c,d,value,limit,changed,submit,hint)
end
local function recycle(keep)
    -- A redraw may prove the same Request again. Anything else clears it at once.
    if W.Request then
        if keep then W.Request.Hold() else W.Request.Clear() end
    end
    if U.foldScene then U.foldScene.map:Hide() end
    if U.bookingScene then
        U.bookingScene.map:SetScript("OnUpdate",nil)
        U.bookingScene.map:Hide()
    end
    U.controls={}
    for _,items in ipairs({U.buttons,U.labels,U.fields,U.blocks,U.images}) do
        for i=1,items.n or 0 do
            local a=items[i]
            if items==U.fields then
                a.changed,a.submit,a.hint=nil,nil,nil
                a:ClearFocus()
                a:SetText("")
            elseif items==U.buttons then
                a.action,a.hint,a.hintTail=nil,nil,nil
                a.caption:SetText("")
            elseif items==U.labels then
                a:SetText("")
            end
            a:Hide()
        end
        items.n=0
    end
    U.status,U.last,U.hover=nil,nil,nil
    U.timer,U.started,U.seconds=nil,nil,nil
end

local function make()
    f=CreateFrame("Frame","WuberLocal",UIParent)
    f:Hide()
    f:SetFrameStrata("DIALOG")
    f:SetSize(WIDTH,HEIGHT)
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
        if (U.tab=="Live" or U.tab=="Board") and U.Visible() then U.Draw() end
    end)
    f:SetScript("OnHide",function(self)
        if self.moving then self:StopMovingOrSizing() self.moving=nil end
        recycle()
        W.Travel.ClearPin()
        if W.EndSession then W.EndSession() end
    end)
    if UISpecialFrames then table.insert(UISpecialFrames,"WuberLocal") end
    U.frame=f
    U.phone=P.Build(f)
end
function U.Message(s)
    U.last=s or ""
    if U.status then U.status:SetText(U.last) end
end
function U.Visible() return f and f:IsShown() end
function U.Close() if f then f:Hide() end end
function U.Center()
    if f then f:ClearAllPoints() f:SetPoint("CENTER") end
end
local tabs={"Ride","Trips","Drive","Eats"}
local function openRide()
    if W.Discovery.Current() then W.Show("Drivers") else W.Show("Home") end
end
local function nav()
    local offset=(f:GetWidth()-WIDTH)/2
    U.Line(24,578,f:GetWidth()-48,1,"line")
    local selection=U.tab=="Record" and "Trips" or (U.tab=="Live" or U.tab=="Quiet") and "Drive" or U.tab
    if U.tab=="Board" and W.Board.IsDriver() then selection="Drive" end
    if selection~="Drive" and selection~="Eats" and selection~="Trips" then selection="Ride" end
    for i,tab in ipairs(tabs) do
        local active=selection==tab
        local b=U.Pill(tab,offset+10+(i-1)*89,581,89,51,"",function()
            if tab=="Ride" then openRide()
            else
                if tab=="Eats" and W.view.kind=="summon" then W.view.kind="water" end
                W.Show(tab)
            end
        end,active and "pick" or "card",L(tab))
        b.fill:SetRadius(13)
        if active then b.fill:SetColorTexture(unpack(W.palette.pick))
        else b.fill:Hide() b.tint=nil end
        if tab=="Eats" then U.Glyph(b,tab,5,5,80,40)
        else
            local colour=active and "accent" or "muted"
            U.Glyph(b,tab,33,5,22,22,colour)
            face(b.caption,2,28,85,19,tab,12,colour,active)
        end
    end
end
function U.Draw(msg)
    if not f or not f:IsShown() then return end
    recycle(true)
    local foldable=U.tab=="Home" or (U.tab=="Drivers" and not W.Discovery.Current())
    local expanded=foldable and U.wide
    f:SetWidth(expanded and 736 or WIDTH)
    local scale=math.min(W.Scale(), (UIParent:GetWidth()-16)/f:GetWidth(),(UIParent:GetHeight()-16)/HEIGHT)
    f:SetScale(math.max(.35,scale))
    local live=U.tab=="Live"
    local stage=(live or U.tab=="Board") and (W.Services.Route() and "LIVE" or "OFF")
        or ((U.tab=="Drivers" or U.tab=="Together" or U.tab=="Home") and "SIM" or "LOCAL")
    if U.tab=="Drivers" and W.Discovery.Active() then stage="FLIGHT" end
    P.Paint(U.phone,stage)
    nav()
    if U.tab~="Home" then
        U.IconButton("practice",202,46,"play",W.Lesson,"Open pickup practice")
    end
    local x=expanded and 360 or 0
    if foldable then
        U.IconButton("fold",242+x,46,expanded and "fold" or "unfold",function() U.wide=not U.wide U.Draw() end,"Toggle route preview")
        if U.tab=="Home" then U.IconButton("help",202+x,46,"question",function() W.Show("Help") end,"Help & commands") end
    else
        U.IconButton("help",242,46,"question",function() W.Show("Help") end,"Help & commands")
    end
    U.IconButton("Studio",282+x,46,"settings",function() W.Show("Studio") end,"Theme Studio")
    U.IconButton("close",322+x,46,"close",U.Close,"Close Wuber")
    if live then
        U.IconButton("Drivers",26,46,"back",function() W.Show("Drivers") end,"Stop live and return to drivers")
    end
    if U.tab~="Home" then
        U.status=U.Label(26,525,324,49,"",11,"muted",false,"LEFT",true)
    end
    W.Pages[U.tab]()
    if expanded then W.Pages.Fold() end
    if msg then U.Message(msg) end
    if W.Request then W.Request.Sweep() end
end
function U.Open(tab,msg)
    if not f then make() end
    U.tab=tab
    f:Show()
    U.Draw(msg)
end
