-- SPDX-License-Identifier: GPL-3.0-only
-- Dedicated, login-created secure controls. No protected children of the
-- movable window. The only macro is a fixed whisper to a validated sender.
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
    b.action,b.check,b.hint=nil,nil,nil
end
function R.Clear()
    if InCombatLockdown() then return end
    for _,b in ipairs(pool) do
        if b.bound or b.action then erase(b) end
    end
end
local function before(b)
    if InCombatLockdown() then return end
    if not b.check or not b.check() then erase(b) end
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
    b.fill=W.Phone.Round(b,"BACKGROUND",0,20)
    b.caption=b:CreateFontString(nil,"OVERLAY")
    b.caption:SetPoint("CENTER")
    b.caption:SetJustifyH("CENTER")
    b.caption:SetWordWrap(false)
    W.Theme.Font(b.caption,true,12)
    b.caption:SetText("Request")
    b:SetScript("PreClick",before)
    b:SetScript("PostClick",after)
    b:SetScript("OnEnter",function(self)
        if self.hint and U.status then U.status:SetText(self.hint) end
    end)
    b:SetScript("OnLeave",function()
        if U.status then U.status:SetText(U.last or "") end
    end)
    return b
end
function R.Init()
    if ready or InCombatLockdown() or type(RegisterStateDriver)~="function"
        or type(UnregisterStateDriver)~="function" then return end
    for i=1,4 do
        local ok,b=pcall(make)
        if not ok then return end
        pool[i]=b
    end
    ready=true
end
function R.Available() return ready end
function R.Bind(i,x,y,w,h,row,check,action,native)
    if not ready or InCombatLockdown() then return end
    local b,f=pool[i],U.frame
    local msg=valid(row.name,row.place)
    if not native then x,y,w,h=U.Box(x,y,w,h) end
    local left,top=f:GetLeft(),f:GetTop()
    if not b or not msg or not left or not top or f.moving then return end
    b:SetFrameLevel(f:GetFrameLevel()+5)
    b:SetScale(f:GetScale())
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",left+x,top-y)
    b:SetSize(w,h)
    b.fill:SetColorTexture(unpack(W.palette.accent))
    b.caption:SetWidth(w-8)
    b.caption:SetTextColor(unpack(W.palette.label))
    b.check,b.action,b.hint=check,action,msg
    b:SetAttribute("macrotext1",msg)
    b:SetAttribute("type1","macro")
    local ok,result=pcall(RegisterStateDriver,b,"visibility","[combat] hide; show")
    if not ok or result==false then
        erase(b)
        return
    end
    b.bound=true
    b:Show()
    U.controls["request"..i]=b
    return b
end
