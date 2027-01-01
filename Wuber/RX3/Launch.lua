-- SPDX-License-Identifier: GPL-3.0-only
-- 4.7.0. Single startup path for local tools. Live monitoring is off on login.
local addon, W = ...
W.Module("RX3.Launch", {"RX3.Pages", "RX3.Interface", "RX3.Practice", "RX3.Local", "RX3.Discovery", "RX3.Live", "RX3.Board"})
local U, A, D = W.UI, W.view, W.Discovery
local ready, launcher, initialAreaUntil
local function hide()
    W.Practice.Close()
    W.Travel.ClearPin()
    U.Close()
    W.EndSession()
end
function W.Show(tab,message)
    if not ready or InCombatLockdown() then return end
    if not W.Pages[tab] then tab="Drivers" end
    if U.tab=="Live" and tab~="Live" and tab~="Board" then W.Live.Stop() end
    if U.tab=="Board" and W.Board.Active() and tab~="Board" and not (tab=="Live" and W.Board.OnDuty()) then W.Live.Stop() end
    W.Practice.Close()
    W.Travel.ClearPin()
    A.clear,A.overwrite,A.purge=nil,nil,nil
    if tab~="Studio" then A.draft,A.themeCode=nil,nil end
    U.Open(tab,message)
end
function W.Lesson(mode)
    if not ready or InCombatLockdown() then return end
    hide()
    return W.Practice.Open(mode)
end
local function toggle()
    if U.Visible() or W.Practice.IsShown() then hide()
    else W.Show("Home") end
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
local tabs={home="Home",ride="Home",quiet="Quiet",drive="Drive",driver="Drive",trips="Trips",
    history="Trips",studio="Studio",theme="Studio",settings="Studio",setup="Help",help="Help",welcome="Help",privacy="Privacy"}
local function slash(input)
    if not ready then return end
    local cmd,rest=(input or ""):match("^%s*(%S*)%s*(.-)%s*$")
    cmd=cmd:lower()
    if cmd=="close" then hide() return end
    if InCombatLockdown() then return end
    if cmd=="" then toggle()
    elseif cmd=="network" or cmd=="duty" then W.Board.Open(rest,cmd=="duty")
    elseif cmd=="live" or cmd=="private" then W.Live.Open(rest,cmd=="private")
    elseif cmd=="discover" or cmd=="drivers" then W.Discover(rest)
    elseif cmd=="practice" then W.Lesson()
    elseif cmd=="pickup" then W.Lesson("practice")
    elseif cmd=="flight" then W.Lesson("watch")
    elseif cmd=="find" or cmd=="map" then
        W.Search(rest)
        if cmd=="map" and A.place then
            local _,reason=W.Travel.Pin(A.place)
            U.Message(reason)
        end
    elseif cmd=="eats" then A.kind="water" W.Show("Eats")
    elseif cmd=="reset" then U.Center() W.Show("Home","Window centred.")
    elseif tabs[cmd] then W.Show(tabs[cmd])
    else W.Show("Help","Unknown command. Try /wuber network SM or /wuber practice.") end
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
        W.Request.Init()
        ready=true
        W.Launcher()
        W.RegisterMarks()
    elseif event=="PLAYER_REGEN_ENABLED" then
        W.Request.Clear()
    elseif event=="PLAYER_ENTERING_WORLD" then
        -- The first area notification can trail login by several seconds.
        -- A pickup started from the opening screen should survive that notice.
        initialAreaUntil=arg==true and GetTime()+8 or nil
    elseif event=="PLAYER_LEAVING_WORLD" or event=="PLAYER_LOGOUT" or event=="PLAYER_REGEN_DISABLED"
        or event=="PLAYER_DEAD" or event=="CONFIRM_SUMMON" then
        hide()
    elseif event=="ZONE_CHANGED_NEW_AREA" then
        local first=initialAreaUntil
        initialAreaUntil=nil
        if first and GetTime()<=first and not W.Board.Active() then return end
        W.Travel.ClearPin()
        if W.Board.Active() then
            W.Live.Stop()
            if U.Visible() then W.Show("Home","Area changed. Discovery stopped.") end
        elseif W.Services.Route() then
            W.Live.Stop()
            if U.Visible() and U.tab=="Live" then U.Draw("Area changed. Live test stopped.") end
        end
        if D.Current() then
            D.Reset()
            if U.Visible() and U.tab=="Drivers" then U.Draw("Area changed. Simulation cleared.") end
        end
    elseif event=="DISPLAY_SIZE_CHANGED" or event=="UI_SCALE_CHANGED" then
        W.Travel.ClearPin()
        if U.Visible() then U.Center() U.Draw() end
    end
end
for _,event in ipairs({
    "ADDON_LOADED","PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","PLAYER_LOGOUT","PLAYER_REGEN_DISABLED",
    "PLAYER_DEAD","CONFIRM_SUMMON","PLAYER_REGEN_ENABLED",
    "ZONE_CHANGED_NEW_AREA","DISPLAY_SIZE_CHANGED","UI_SCALE_CHANGED",
}) do events:RegisterEvent(event) end
events:SetScript("OnEvent",handle)
local elapsed=0
events:SetScript("OnUpdate",function(_,dt)
    if not D.Active() then return end
    elapsed=elapsed+dt
    if elapsed>=.1 then
        elapsed=0
        local now=GetTime()
        local changed=D.Tick(now)
        if U.Visible() and U.tab=="Home" and changed and not D.Active() then
            U.Draw()
        elseif U.Visible() and U.tab=="Drivers" then
            if changed then U.Draw() else W.UpdateClock(now) end
        end
    end
end)
