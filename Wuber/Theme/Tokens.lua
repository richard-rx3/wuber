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
-- Headings. Texturina covers western European letters only, so any other letter
-- (or a client with its own script) sets the whole line in the addon's own font.
function T.Heading(view,size,text)
    if W.LocaleFont or (text and text:find("[\196-\225\227-\244]")) then T.Font(view,true,size) return end
    view:SetFont("Interface\\AddOns\\Wuber\\Media\\RX3Next\\Texturina-Bold.ttf",size,"")
end
T.heading,T.detail,T.caption="GameFontNormalLarge","GameFontHighlight","GameFontHighlightSmall"
function T.MapClose(button)
    button:SetNormalFontObject("GameFontNormal")
    button:SetHighlightFontObject("GameFontHighlight")
end
