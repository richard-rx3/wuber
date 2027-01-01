-- SPDX-License-Identifier: GPL-3.0-only
-- Module: RX3.Window
-- The classic add-on window, 510 x 570: frame, title bar and the line above the
-- hint. Flat shapes only. The tabs and buttons on it belong to RX3.Interface.
local _,W=...
local N=W.Module("RX3.Window",{"Theme.Tokens","RX3.Studio","RX3.Motion","RX3.Phone"})
W.Window=N
local media="Interface\\AddOns\\Wuber\\Media\\"
local function place(t,f,x,y,w,h)
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y)
    t:SetSize(w,h)
end
function N.Build(f)
    local n={frame=f}
    local function flat(z)
        return f:CreateTexture(nil,"BACKGROUND",nil,z)
    end
    n.shade,n.line,n.fill,n.skin,n.bar,n.rule,n.foot=flat(-8),flat(-7),flat(-6),flat(-5),flat(-3),flat(-3),flat(-3)
    n.swirl=f:CreateTexture(nil,"ARTWORK")
    n.swirl:SetTexture(media.."portal_still")
    local function words(size,heading)
        local t=f:CreateFontString(nil,"OVERLAY")
        if heading then W.Theme.Heading(t,size,"W") else W.Theme.Font(t,true,size) end
        t:SetJustifyH("LEFT")
        t:SetJustifyV("MIDDLE")
        t:SetWordWrap(false)
        return t
    end
    n.title,n.version,n.mode=words(25,true),words(12),words(12)
    n.title:SetText("Wuber RX3")
    n.version:SetText(W.VERSION)
    return n
end
local function paint(t,c,a) t:SetColorTexture(c[1],c[2],c[3],a or 1) end
function N.Paint(n,stage)
    local c,f,M=W.palette,n.frame,W.Motion
    local w=f:GetWidth()
    place(n.shade,f,0,4,w,566) paint(n.shade,{0,0,0},.45)
    place(n.line,f,0,0,w,568) paint(n.line,c.line)
    place(n.fill,f,1,1,w-2,566) paint(n.fill,c.bg)
    place(n.bar,f,0,0,w,3) paint(n.bar,c.accent)
    place(n.rule,f,1,76,w-2,1) paint(n.rule,c.line)
    place(n.foot,f,22,538,w-44,1) paint(n.foot,c.line)
    -- The theme's own picture, fading in towards the right of the title bar.
    if c.skin and CreateColor and n.skin.SetGradient then
        place(n.skin,f,w-340,3,339,73)
        n.skin:SetTexture(media.."skins\\layer_"..c.skin.."_1")
        n.skin:SetTexCoord(0,1,.32,.535)
        local a=c.light and .7 or .62
        n.skin:SetGradient("HORIZONTAL",CreateColor(1,1,1,0),CreateColor(1,1,1,a))
        n.skin:Show()
    else n.skin:Hide() end
    place(n.swirl,f,21,19,42,42)
    n.swirl:SetDesaturated(false)
    n.swirl:SetVertexColor(1,1,1,1)
    W.Kit.Hue(n.swirl)
    n.swirl:SetAlpha(stage.on and 1 or .7)
    M.Run("island",.8,0,function(k) n.swirl:SetRotation(k<1 and -M.Out(k)*math.pi*3 or 0) end)
    place(n.title,f,72,16,200,30)
    place(n.version,f,73,45,40,18)
    place(n.mode,f,112,45,150,18)
    n.title:SetTextColor(unpack(c.text))
    n.version:SetTextColor(unpack(c.accent))
    n.mode:SetText(stage.riders and stage[1].." waiting" or stage[1])
    n.mode:SetTextColor(unpack(stage.riders and c.warn or c.accent))
end
