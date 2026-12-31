-- SPDX-License-Identifier: GPL-3.0-only
-- Independent local UI. Pooled widgets have no protected actions or game bindings.
local _, W = ...
W.Module("RX3.Interface", {"Theme.Tokens", "RX3.Labels", "RX3.Studio"})
local U = {buttons={}, fields={}, labels={}, blocks={}, controls={}}
W.UI = U
local L = W.L or function(s) return s end
local f, banner, icon
local WIDTH, HEIGHT = 510, 570
local root = "Interface\\AddOns\\Wuber\\Media\\"
local function place(v,x,y,w,h)
    v:ClearAllPoints()
    v:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y)
    v:SetSize(w,h)
    v:Show()
end
local function pool(items, make)
    items.n=(items.n or 0)+1
    if not items[items.n] then items[items.n]=make() end
    return items[items.n]
end
local function rect() return f:CreateTexture(nil,"BACKGROUND",nil,2) end
function U.Rect(x,y,w,h,colour)
    local t=pool(U.blocks,rect)
    place(t,x,y,w,h)
    t:SetColorTexture(unpack(W.palette[colour]))
end
local function font() return f:CreateFontString(nil,"OVERLAY") end
function U.Text(x,y,w,h,s,size,colour,heavy,align)
    local a=pool(U.labels,font)
    place(a,x,y,w,h)
    W.Theme.Font(a,heavy,size or 13)
    a:SetTextColor(unpack(W.palette[colour or "text"]))
    a:SetJustifyH(align or "LEFT")
    a:SetJustifyV("MIDDLE")
    a:SetWordWrap(h>=30)
    a:SetText(L(s))
    return a
end
local function enter(self)
    if self.tint then self.fill:SetColorTexture(unpack(W.palette[self.tint])) end
    if U.status and self.hint then
        U.hover=self
        U.status:SetText(self.hint)
    end
end
local function leave(self)
    if self.tint then self.fill:SetColorTexture(unpack(W.palette[self.bg])) end
    if U.hover==self then U.hover=nil if U.status then U.status:SetText(U.last or "") end end
end
local function click(self)
    if InCombatLockdown() then return end
    leave(self)
    if self.action then self.action() end
end
local function newButton()
    local b=CreateFrame("Button",nil,f)
    b.fill=b:CreateTexture(nil,"BACKGROUND")
    b.fill:SetAllPoints(b)
    b.caption=b:CreateFontString(nil,"OVERLAY")
    b.caption:SetPoint("CENTER")
    b.caption:SetJustifyH("CENTER")
    b.caption:SetWordWrap(false)
    b:SetScript("OnEnter",enter)
    b:SetScript("OnLeave",leave)
    b:SetScript("OnClick",click)
    b:SetScript("OnHide",leave)
    return b
end
function U.Button(id,x,y,w,h,s,fn,active,hint)
    local b=pool(U.buttons,newButton)
    place(b,x,y,w,h)
    b.action,b.hint=fn,hint or L(s)
    b.bg,b.tint=active and "accent" or "card",active and "accent" or "hover"
    b.fill:SetColorTexture(unpack(W.palette[b.bg]))
    b.caption:SetWidth(w-8)
    W.Theme.Font(b.caption,true,12)
    b.caption:SetTextColor(unpack(W.palette[active and "label" or "text"]))
    b.caption:SetText(L(s))
    U.controls[id]=b
    return b
end
local function newEdit()
    local a=CreateFrame("EditBox",nil,f)
    a:SetAutoFocus(false)
    W.Theme.Font(a,false,14)
    a:SetTextInsets(10,10,0,0)
    a.fill=a:CreateTexture(nil,"BACKGROUND")
    a.fill:SetAllPoints(a)
    a:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    a:SetScript("OnEnterPressed",function(self)
        self:ClearFocus()
        if self.submit and not InCombatLockdown() then self.submit() end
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
function U.Field(id,x,y,w,value,limit,changed,submit,hint)
    local a=pool(U.fields,newEdit)
    place(a,x,y,w,33)
    a:SetTextColor(unpack(W.palette.text))
    a.fill:SetColorTexture(unpack(W.palette.hover))
    a:SetMaxLetters(limit)
    a:SetText(value or "")
    a.changed,a.submit,a.hint=changed,submit,hint
    U.controls[id]=a
    return a
end
local function recycle()
    if W.Request then W.Request.Clear() end
    if U.bookingScene then
        U.bookingScene.map:SetScript("OnUpdate",nil)
        U.bookingScene.map:Hide()
    end
    U.controls={}
    for _,items in ipairs({U.buttons,U.labels,U.fields,U.blocks}) do
        for i=1,items.n or 0 do
            local a=items[i]
            if items==U.fields then
                a.changed,a.submit,a.hint=nil,nil,nil
                a:ClearFocus()
                a:SetText("")
            elseif items==U.buttons then
                a.action,a.hint=nil,nil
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
        if U.tab=="Live" and U.Visible() then U.Draw() end
    end)
    f:SetScript("OnHide",function(self)
        if self.moving then self:StopMovingOrSizing() self.moving=nil end
        recycle()
        W.Travel.ClearPin()
        if W.EndSession then W.EndSession() end
    end)
    if UISpecialFrames then table.insert(UISpecialFrames,"WuberLocal") end
    f.base=f:CreateTexture(nil,"BACKGROUND",nil,0)
    f.base:SetAllPoints(f)
    banner=f:CreateTexture(nil,"BORDER")
    banner:SetPoint("TOPRIGHT",f,"TOPRIGHT",0,-3)
    banner:SetSize(292,71)
    banner:SetTexCoord(0,1,.35,.59)
    icon=f:CreateTexture(nil,"ARTWORK")
    icon:SetPoint("TOPLEFT",f,"TOPLEFT",18,-14)
    icon:SetSize(45,45)
    icon:SetTexture(root.."portal_still")
    U.frame=f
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
function U.Draw(msg)
    if not f or not f:IsShown() then return end
    recycle()
    local c=W.palette
    local scale=math.min(W.Scale(), (UIParent:GetWidth()-16)/WIDTH,(UIParent:GetHeight()-16)/HEIGHT)
    f:SetScale(math.max(.35,scale))
    f.base:SetColorTexture(unpack(c.bg))
    banner:SetTexture(root.."skins\\layer_"..c.skin.."_1")
    banner:SetAlpha(c.alpha)
    icon:SetVertexColor(unpack(c.accent))
    icon:SetAlpha(.65+.35*c.glow)
    U.Rect(0,0,WIDTH,3,"accent")
    U.Text(74,11,205,28,"WUBER   /   RX3",20,"text",true)
    local live=U.tab=="Live"
    local stage=live and (W.Services.Route() and "LIVE TEST" or "LIVE OFF")
        or ((U.tab=="Drivers" or U.tab=="Together") and "SIMULATION" or "LOCAL")
    U.Text(75,39,220,18,W.VERSION.."    •    "..stage,11,"accent",true)
    U.Button("practice",298,20,108,34,"Practice",W.Lesson,false,"Rehearse a fictional pickup and fare.")
    U.Button("help",412,20,34,34,"?",function() W.Show("Help") end,false,"Setup and commands")
    U.Button("close",452,20,36,34,"X",U.Close,false,"Close and clear the current session")
    U.Rect(0,74,WIDTH,1,"line")
    for i,tab in ipairs({"Drivers","Ride","Drive","Trips","Studio"}) do
        local x=22+94*i-94
        U.Button(tab,x,84,90,33,tab,function() W.Show(tab) end,U.tab==tab)
    end
    U.Rect(22,499,466,1,"line")
    U.status=U.Text(22,503,466,38,"",12,"muted")
    U.Text(22,542,274,18,live and "Live test   /   Manual actions" or "Private  /  No addon messages",11,"accent",true)
    U.Text(299,542,189,18,"RX3 LABS   •   PRIVATE",11,"muted",true,"RIGHT")
    W.Pages[U.tab]()
    if msg then U.Message(msg) end
end
function U.Open(tab,msg)
    if not f then make() end
    U.tab=tab
    f:Show()
    U.Draw(msg)
end
