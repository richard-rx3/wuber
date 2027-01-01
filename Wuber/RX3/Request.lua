-- SPDX-License-Identifier: GPL-3.0-only
-- Dedicated, login-created secure controls. No protected children of the
-- movable window. The only macro is a fixed whisper to a validated sender.
-- A bound button stays shown, in place, while the page under it is redrawn.
-- Hold disarms it. Bind stages a check. Only a finished draw arms it in Sweep.
local _, W = ...
local R = W.Module("RX3.Request", {"RX3.Services", "RX3.Interface"})
W.Request=R
local S,U=W.Services,W.UI
local pool={}
local ready=false
local function valid(name,place,reply)
    if not name or S.Name(name)~=name or not place or place~=S.Route() then return end
    local line=reply and S.Reply(place) or S.Line(place)
    if not line then return end
    local msg="/w "..name.." "..line
    if #msg<=240 and not msg:find("[%c|]") then return msg end
end
function R.Draft(name,place,reply)
    if InCombatLockdown() or (U.tab~="Live" and (U.tab~="Board" or reply)) or not U.Visible() then return false end
    local msg=valid(name,place,reply)
    if not msg then return false end
    local open=ChatFrame_OpenChat or (ChatFrameUtil and ChatFrameUtil.OpenChat)
    if type(open)~="function" then return false end
    local ok,result=pcall(open,msg)
    return ok and W.Plain(result)~=false
end

local function erase(b)
    if b.bound then
        b.bound=false
        UnregisterStateDriver(b,"visibility")
    end
    b:Hide()
    b:SetAttribute("type1",nil)
    b:SetAttribute("macrotext1",nil)
    b.action,b.check,b.hint,b.arm=nil,nil,nil,nil
    b.msg,b.box,b.pending=nil,nil,nil
end
function R.Clear()
    if InCombatLockdown() then return end
    for _,b in ipairs(pool) do
        if b.bound or b.action then erase(b) end
    end
end
-- Without its check a held button sends nothing, even if a page fails to draw.
function R.Hold()
    if InCombatLockdown() then return end
    for _,b in ipairs(pool) do b.check,b.pending=nil,nil end
end
function R.Sweep()
    if InCombatLockdown() then return end
    for _,b in ipairs(pool) do
        if b.bound and b.pending then b.check,b.pending=b.pending,nil
        elseif b.bound or b.action then erase(b) end
    end
end
local function before(b)
    if InCombatLockdown() then return end
    if not b.check or not b.check() then erase(b)
    elseif b.arm then b.arm() end
end
local function after(b,mouse,down)
    if down or mouse~="LeftButton" or InCombatLockdown() then return end
    local action=b.action
    erase(b)
    if action then action() end
end
local function make()
    local b=CreateFrame("Button",nil,UIParent,"SecureActionButtonTemplate")
    b:Hide()
    b:SetFrameStrata("DIALOG")
    b:RegisterForClicks("LeftButtonUp")
    b:SetAttribute("useOnKeyDown",false)
    b.lip=W.Phone.Round(b,"BACKGROUND",0,20,0,2,1,1)
    b.fill=W.Phone.Round(b,"BACKGROUND",1,20,0,0,1,1)
    b.caption=b:CreateFontString(nil,"OVERLAY")
    b.caption:SetPoint("CENTER")
    b.caption:SetJustifyH("CENTER")
    b.caption:SetWordWrap(false)
    W.Theme.Font(b.caption,true,12)
    b.caption:SetText("Request")
    b.sub=b:CreateFontString(nil,"OVERLAY")
    b.sub:SetJustifyH("CENTER")
    b.sub:SetWordWrap(false)
    W.Theme.Font(b.sub,false,12)
    b:SetScript("PreClick",before)
    b:SetScript("PostClick",after)
    -- Hover and press change colour only. This button never moves, scales or fades.
    b:SetScript("OnEnter",function(self) self.shade(.13) U.Hover(self) end)
    b:SetScript("OnLeave",function(self) self.shade(0) U.Hover(nil,self) end)
    b:SetScript("OnMouseDown",function(self) self.shade(-.16) end)
    b:SetScript("OnMouseUp",function(self) self.shade(0) end)
    b.shade=function() end
    return b
end
function R.Init()
    if ready or InCombatLockdown() or type(RegisterStateDriver)~="function"
        or type(UnregisterStateDriver)~="function" then return end
    for i=1,6 do
        local ok,b=pcall(make)
        if not ok then return end
        pool[i]=b
    end
    ready=true
end
function R.Available() return ready end
local WHITE,BLACK={1,1,1},{0,0,0}
-- look is optional: {title=,sub=,fill=,ink=,r=,arm=}. Without it the button reads Request.
local function paint(b,w,h,look)
    local title,sub=look and look.title or "Request",look and look.sub
    local mix,c=W.Kit.Mix,W.palette[look and look.fill or "accent"]
    local r=math.min(h/2,look and look.r or U.Square() and 3 or 17)
    local drop=h<30 and 0 or U.Square() and 2 or 3
    b.fill.radius,b.lip.radius,b.fill.w,b.lip.w=r,r,nil,nil
    b.fill:Move(0,0,w,h-drop)
    b.fill:Show()
    b.lip:Move(0,2,w,h-2)
    b.lip:SetShown(drop>0)
    b.lip:SetColorTexture(unpack(mix(c,BLACK,.42)))
    b.shade=function(k)
        local now=mix(c,k<0 and BLACK or WHITE,math.abs(k))
        W.Phone.Ramp(b.fill,mix(now,WHITE,.12),now)
    end
    b.shade(b:IsMouseOver() and .13 or 0)
    b.caption:ClearAllPoints()
    b.sub:ClearAllPoints()
    W.Theme.Font(b.caption,true,sub and 15 or 12)
    b.caption:SetText(title)
    b.sub:SetText(sub or "")
    b.caption:SetWidth(w-8)
    b.sub:SetWidth(w-8)
    if sub then
        b.caption:SetPoint("CENTER",b,"CENTER",0,11)
        b.sub:SetPoint("CENTER",b,"CENTER",0,-8)
    else b.caption:SetPoint("CENTER",b,"CENTER",0,drop/2) end
    local ink=W.palette[look and look.ink or "label"]
    b.caption:SetTextColor(unpack(ink))
    b.sub:SetTextColor(unpack(ink))
end
function R.Bind(i,x,y,w,h,row,check,action,native,look)
    if not ready or InCombatLockdown() then return end
    local b,f=pool[i],U.frame
    local msg=valid(row.name,row.place)
    if not native then x,y,w,h=U.Box(x,y,w,h) end
    local left,top=f:GetLeft(),f:GetTop()
    if not b or not msg or not left or not top or f.moving then return end
    -- Move it only if the page moved. Otherwise only the whisper and the words change.
    local box=("%.3f:%.3f:%.3f:%.3f:%.3f"):format(left+x,top-y,w,h,f:GetScale())
    if b.box~=box then
        b:SetFrameLevel(f:GetFrameLevel()+14)
        b:SetScale(f:GetScale())
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",left+x,top-y)
        b:SetSize(w,h)
        b.box=box
    end
    paint(b,w,h,look)
    b.action,b.hint,b.arm=action,msg,look and look.arm
    if b.msg~=msg then
        b.msg=nil
        b:SetAttribute("macrotext1",msg)
        b:SetAttribute("type1","macro")
        b.msg=msg
    end
    if not b.bound then
        local ok,result=pcall(RegisterStateDriver,b,"visibility","[combat] hide; show")
        if not ok or result==false then
            erase(b)
            return
        end
        b.bound=true
        b:Show()
    end
    b.pending=check
    U.controls["request"..i]=b
    return b
end
