-- SPDX-License-Identifier: GPL-3.0-only
-- Local UI font and map controls. Use the client's glyphs for non-Latin scripts.
local _,W=...
local T=W.Module("Theme.Tokens",{})
W.Theme=T
local dir="Interface\\AddOns\\Wuber\\Media\\fonts\\"
function T.Font(view,heavy,size)
    local path=W.LocaleFont or dir..(heavy and "Inter-Bold.ttf" or "Inter-Medium.ttf")
    view:SetFont(path,size,"")
end
T.heading,T.detail,T.caption="GameFontNormalLarge","GameFontHighlight","GameFontHighlightSmall"
function T.MapClose(button)
    button:SetNormalFontObject("GameFontNormal")
    button:SetHighlightFontObject("GameFontHighlight")
end
