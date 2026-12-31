-- SPDX-License-Identifier: GPL-3.0-only
-- 4.4.0 RC1. Single startup path for local tools. Never loads the public directory.
local addon, W = ...
W.Module("RX3.Launch", {"RX3.Pages", "RX3.Interface", "RX3.Practice", "RX3.Local", "RX3.Party"})
local U, A = W.UI, W.view
local ready, launcher
local function hide()
    W.Practice.Close()
    W.Travel.ClearPin()
    U.Close()
    W.EndSession()
end
function W.Show(tab,message)
    if not ready or InCombatLockdown() then return end
    if not W.Pages[tab] then tab="Ride" end
    W.Practice.Close()
    W.Travel.ClearPin()
    W.db.intro=true
    A.clear,A.overwrite,A.purge=nil,nil,nil
    if tab~="Studio" then A.draft,A.themeCode=nil,nil end
    if tab~="Party" then A.input,A.reply=nil,nil end
    U.Open(tab,message)
end
function W.Lesson()
    if not ready or InCombatLockdown() then return end
    hide()
    W.db.intro=true
    return W.Practice.Open()
end
local function toggle()
    if U.Visible() or W.Practice.IsShown() then hide()
    else W.Show(W.db.intro and "Ride" or "Help") end
end
function W.Launcher()
    if not W.db.icon or not Minimap then
        if launcher then launcher:Hide() end
        return
    end
    if not launcher then
        launcher=CreateFrame("Button","WuberLocalLauncher",UIParent)
        launcher:SetSize(24,24)
        launcher:SetFrameStrata("MEDIUM")
        launcher:SetPoint("TOPRIGHT",Minimap,"TOPRIGHT",-7,-7)
        launcher:SetClampedToScreen(true)
        launcher:SetNormalTexture("Interface\\AddOns\\Wuber\\Media\\icon")
        launcher:SetScript("OnClick",toggle)
    end
    launcher:Show()
end
local tabs={ride="Ride",drive="Drive",driver="Drive",party="Party",trips="Trips",
    history="Trips",studio="Studio",theme="Studio",settings="Studio",setup="Help",help="Help",welcome="Help",privacy="Privacy"}
local function slash(input)
    if not ready then return end
    local cmd,rest=(input or ""):match("^%s*(%S*)%s*(.-)%s*$")
    cmd=cmd:lower()
    if cmd=="close" then hide() return end
    if InCombatLockdown() then return end
    if cmd=="" then toggle()
    elseif cmd=="practice" then W.Lesson()
    elseif cmd=="find" or cmd=="map" then
        W.Search(rest)
        if cmd=="map" and A.place then
            local _,reason=W.Travel.Pin(A.place)
            U.Message(reason)
        end
    elseif cmd=="eats" then A.kind="water" W.Show("Drive")
    elseif cmd=="reset" then U.Center() W.Show("Ride","Window centred.")
    elseif tabs[cmd] then W.Show(tabs[cmd])
    else W.Show("Help","Unknown command. Only local tools are available.") end
end
BINDING_HEADER_WUBER = "Wuber RX3"
BINDING_NAME_WUBER_TOGGLE = "Open or close Wuber"
SLASH_WUBER1,SLASH_WUBER2="/wuber","/ride"
SlashCmdList.WUBER=slash
local events=CreateFrame("Frame")
local function handle(_,event,arg)
    if event=="ADDON_LOADED" then
        if arg==addon then W.InitLocal() end
        if ready and arg=="Baganator" then W.RegisterMarks() end
    elseif event=="PLAYER_LOGIN" then
        if not W.db then W.InitLocal() end
        W.CheckModules()
        ready=true
        W.Launcher()
        W.RegisterMarks()
    elseif event=="PLAYER_LEAVING_WORLD" or event=="PLAYER_LOGOUT" or event=="PLAYER_REGEN_DISABLED"
        or event=="PLAYER_DEAD" or event=="CONFIRM_SUMMON" then
        hide()
    elseif event=="GROUP_ROSTER_UPDATE" or event=="PLAYER_FLAGS_CHANGED" or event=="UNIT_CONNECTION" then
        if A.active then W.RefreshPlan()
        elseif U.Visible() and U.tab=="Party" then
            if event=="GROUP_ROSTER_UPDATE" then A.partner,A.input=nil,nil end
            U.Draw()
        end
    elseif event=="ZONE_CHANGED_NEW_AREA" then
        if A.active then
            W.Party.Cancel("Zone changed. Check the location again.")
            W.RefreshPlan()
        end
        W.Travel.ClearPin()
    elseif event=="DISPLAY_SIZE_CHANGED" or event=="UI_SCALE_CHANGED" then
        W.Travel.ClearPin()
        if U.Visible() then U.Center() U.Draw() end
    end
end
for _,event in ipairs({
    "ADDON_LOADED","PLAYER_LOGIN","PLAYER_LEAVING_WORLD","PLAYER_LOGOUT","PLAYER_REGEN_DISABLED",
    "PLAYER_DEAD","CONFIRM_SUMMON","GROUP_ROSTER_UPDATE","PLAYER_FLAGS_CHANGED","UNIT_CONNECTION",
    "ZONE_CHANGED_NEW_AREA","DISPLAY_SIZE_CHANGED","UI_SCALE_CHANGED",
}) do events:RegisterEvent(event) end
events:SetScript("OnEvent",handle)
local elapsed=0
events:SetScript("OnUpdate",function(_,dt)
    if not A.active then return end
    elapsed=elapsed+dt
    if elapsed>=.5 then elapsed=0 W.RefreshPlan() end
end)
