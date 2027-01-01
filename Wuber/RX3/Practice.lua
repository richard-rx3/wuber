-- SPDX-License-Identifier: GPL-3.0-only
-- The six-step local lesson uses the same phone, palette and controls as Ride.
-- The fictional ride, timer, choices and practice amount exist only while open.
local _, W = ...
local L = W.L or function(text) return text end
local Mod = W.Module("RX3.Practice", {"Theme.Tokens", "RX3.Phone", "RX3.PickupScene"})
W.Practice = Mod

local f, pending
local WIDTH, HEIGHT, LEFT, SPACE = 376, 657, 26, 324
local HALF, BUTTON, MAP = (SPACE-8)/2, 46, 211
local P = W.Phone
local MEDIA = "Interface\\AddOns\\Wuber\\Media\\"
local city = { name = "Ember", place = "Ironforge", fare = 2 }
local village = { name = "Ashveil", place = "Kharanos", fare = 1 }

function Mod.IsShown()
    return pending ~= nil and f:IsShown()
end

local function release(p)
    f:SetScript("OnUpdate", nil)
    if not p then return end
    if p.guard then p.guard:Cancel() p.guard=nil end
    if p.timer then p.timer:Cancel() p.timer=nil end
end

local function reset()
    release(pending)
    pending, f.stage = nil, nil
    if f.moving then
        f:StopMovingOrSizing()
        f.moving = nil
    end
    f.gold.edit:ClearFocus()
    f.gold.edit:SetText("")
    f.flight:Hide()
end

function Mod.Close()
    if f and f:IsShown() then f:Hide() end
    if pending then reset() end
end

local function leave()
    Mod.Close()
    if not InCombatLockdown() then W.Show("Home") end
end

local function block(parent, layer, x, y, width, height)
    local t = parent:CreateTexture(nil, layer)
    t:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    t:SetSize(width, height)
    return t
end

local function words(parent, x, y, width, height, size, bold, center)
    local t = parent:CreateFontString(nil, "OVERLAY")
    t:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    t:SetSize(width, height)
    W.Theme.Font(t,bold,size)
    t:SetJustifyH(center and "CENTER" or "LEFT")
    t:SetJustifyV(center and "MIDDLE" or "TOP")
    t:SetWordWrap(not center)
    t:SetSpacing(2)
    return t
end

local function buttonColour(b,hover)
    local c=W.palette
    b.fill:SetColorTexture(unpack(b.primary and c.gold or hover and c.hover or c.card))
    b.label:SetTextColor(unpack(b.primary and c.ink or c.text))
    b:SetAlpha(not b:IsEnabled() and .48 or b.primary and hover and .9 or 1)
end

local function button(parent, x, y, width, title, action, primary)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, BUTTON)
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    b.fill = P.Round(b,"BACKGROUND",1,20)
    b.primary = primary
    b.label = words(b, 0, 0, width, BUTTON, width==HALF and 12 or 14, true, true)
    b.label:SetText(L(title))
    b:SetScript("OnEnter", function() if b:IsEnabled() then buttonColour(b,true) end end)
    b:SetScript("OnLeave", function() buttonColour(b,false) end)
    b:SetScript("OnClick", function()
        if pending and b:IsVisible() and b:IsEnabled() then action() end
    end)
    return b
end

local function active(b, enabled)
    b:SetEnabled(enabled)
    buttonColour(b,false)
end

-- Motion is confined to the fourth step and the brief portal transition.
local stops = {0, 10, 20, 20.8, 21.8, 24}
local startFlight, seek, tick, trade
local function buildFlight()
    local strip = CreateFrame("Frame", nil, f)
    f.flight = strip
    strip:SetSize(SPACE, MAP+46)
    strip:SetPoint("TOPLEFT", f, "TOPLEFT", LEFT, -142)
    strip.caption = words(strip, 0, MAP+9, SPACE, 30, 13, true, true)
    local slider = CreateFrame("Slider", nil, strip)
    strip.slider = slider
    slider:SetPoint("TOPLEFT", strip, "TOPLEFT", 6, -MAP-12)
    slider:SetSize(SPACE-12, 23)
    slider:SetOrientation("HORIZONTAL")
    slider:SetMinMaxValues(0, 24)
    slider:SetValueStep(.05)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    strip.track = block(slider, "BACKGROUND", 0, 10, SPACE-12, 3)
    strip.fill = block(slider, "BORDER", 0, 10, 1, 3)
    local thumb = slider:CreateTexture(nil, "ARTWORK")
    strip.thumb = thumb
    thumb:SetTexture(MEDIA.."circle")
    thumb:SetSize(15,15)
    slider:SetThumbTexture(thumb)
    slider:SetScript("OnValueChanged", function(_, value)
        local p = pending
        if p and p.watch and not p.calm and p.stage=="flight" and not strip.sync
            and math.abs(value-p.time)>.0001 then seek(p,value) end
    end)
    strip:Hide()
end

local function guard(p, both)
    active(f.simulate, false)
    if both then active(f.alternate, false) end
    p.guard = C_Timer.NewTimer(.65, function()
        if p ~= pending then return end
        p.guard = nil
        active(f.simulate, true)
        if both then active(f.alternate, true) end
    end)
end

local function paint(p)
    local t, o, strip = p.time, p.offer, f.flight
    local warp = p.stage == "warp" and p.warp or nil
    if not strip.scene then strip.scene = W.PickupScene.New(strip, SPACE) end
    W.PickupScene.Flight(strip.scene, o==city and "iron" or "khar", o.name, t, MAP, p.calm, warp)
    local scrub = p.watch and not p.calm and not warp
    strip.slider:SetShown(scrub)
    strip.caption:SetShown(not scrub)
    local count = t>=21.8 and 2 or t>=20.8 and 1 or 0
    local value = t>=24 and "Portal open" or t<20 and math.ceil(20-t).."s" or "Helpers ready "..count.."/2"
    if warp then
        strip.caption:SetText("Travelling to "..o.place.."   ·   Practice only")
    elseif scrub then
        strip.sync = true
        strip.slider:SetValue(t)
        strip.sync = false
        strip.fill:SetWidth(math.max(.5, (SPACE-12)*t/24))
        if p.last~=value then
            f.title:SetText(t<20 and (o.name.."   ·   "..value) or value)
        end
    elseif p.last~=value then
        strip.caption:SetText(o.name.."   ·   "..o.place.."   ·   "..value)
    end
    p.last = value
end

local function controls(p)
    local a,b
    if p.time>=24 then
        a,b = "Check the summon", p.calm and "Back" or p.watch and "Replay in 6s" or "Replay"
    elseif p.calm then
        a,b = "Next","Back"
    elseif p.watch then
        a,b = p.paused and "Resume flight" or "Pause flight", p.rate==4 and "Watch in 24s" or "Watch in 6s"
    else
        a,b = "Skip flight", p.paused and "Resume flight" or "Pause flight"
    end
    f.simulate.label:SetText(L(a))
    f.alternate.label:SetText(L(b))
    active(f.alternate, not p.calm or p.stop>1)
    active(f.simulate, true)
    if p.time>=24 then guard(p, false) end
    if not p.calm and not p.paused and p.time<24 then f:SetScript("OnUpdate", tick)
    else f:SetScript("OnUpdate", nil) end
end

seek = function(p,time)
    local open = p.time>=24
    p.time, p.paused, p.acc = math.max(0,math.min(24,time)), true, 0
    if p.guard and open and p.time<24 then p.guard:Cancel() p.guard=nil end
    paint(p)
    if not open or p.time<24 then controls(p) end
end

tick = function(self,dt)
    local p = pending
    if not p or not self:IsVisible() then return end
    p.acc = p.acc + math.min(.1, math.max(0,dt))
    if p.acc < 1/30 then return end
    local delta = math.min(.1,p.acc)
    p.acc = 0
    if p.stage=="warp" then
        p.warp = p.warp + delta/1.6
        if p.warp>=1-.00001 then return trade(p) end
    elseif p.stage=="flight" and not p.paused then
        local nextTime = p.time + delta*p.rate
        if nextTime>=24-.00001 then return seek(p,24) end
        p.time = nextTime
    else return end
    paint(p)
end

local function lesson(p, stage, step, title, route, driver, warning, primary, secondary, hint)
    release(p)
    p.stage, f.stage = stage, stage
    local animated = stage=="flight" or stage=="warp"
    f.card:SetShown(not animated)
    for _,label in ipairs({f.route, f.driver, f.warning}) do label:SetShown(not animated) end
    f.status:SetText(L("PRACTICE") .. "   " .. step .. "/6   ·   " .. L(p.sent and "1 simulated request" or "0 requests"))
    for i, bar in ipairs(f.bars) do
        bar:SetColorTexture(unpack(i <= step and W.palette.accent or W.palette.line))
    end
    f.title:SetText(L(title))
    f.route:SetText(route)
    f.driver:SetText(driver)
    f.warning:SetText(warning)
    f.hint:SetText(hint or "")
    f.hint:SetShown(hint~=nil)
    f.pace:SetShown(stage == "offers")
    f.gold:SetShown(stage == "trade")
    f.flight:SetShown(animated)
    active(f.simulate, true)
    active(f.alternate, true)
    if stage=="review" or stage=="invite" or stage=="summon" then guard(p,stage=="summon") end
    f.simulate.label:SetText(L(primary))
    f.alternate.label:SetText(L(secondary or ""))
    f.alternate:SetShown(secondary ~= nil)
    local restart = stage ~= "offers" and stage ~= "done" and stage ~= "declined"
    f.restart:SetShown(restart)
    local width = restart and HALF or SPACE
    f.cancel:SetWidth(width)
    f.cancel.label:SetWidth(width)
    W.Theme.Font(f.cancel.label,true,restart and 12 or 14)
    buttonColour(f.cancel,false)
    f.cancel.label:SetText(L(stage == "done" and "Done" or "Leave practice"))
end

local function offers(p, feedback)
    p.offer, p.sent, p.paused, p.watch = nil, nil, nil, nil
    f.gold.edit:ClearFocus()
    f.gold.edit:SetText("")
    lesson(p, "offers", 1, "Choose a landing",
        "You're in Stormwind. Your group is waiting inside Ironforge.",
        "Ember lands inside. Ashveil lands outside.",
        feedback or "Compare the sample routes. Both are fictional. No one is contacted and no real gold changes hands.",
        L("Summon me") .. "   ·   Ironforge   ·   2g", L("Summon me") .. "   ·   Kharanos   ·   1g")
    f.pace.label:SetText(L(p.slow and "Untimed   ·   Use 30s timer" or "30s review   ·   Turn timer off"))
end

local function review(p, offer)
    p.offer = offer
    lesson(p, "review", 2, "Ready for pickup?", "Stormwind  →  " .. offer.place,
        offer.name .. "   ·   " .. offer.fare .. "g   ·   " .. (offer == city and "Inside Ironforge" or "Walk from Kharanos"),
        "Confirm the landing first. A Warlock may spend a Soul Shard to summon you. This request is simulated.",
        "Confirm pickup", "Cancel", p.slow and "Untimed practice" or "30s left to review")
    if not p.slow then
        local remaining = 300
        p.timer = C_Timer.NewTicker(.1, function()
            if p~=pending or p.stage~="review" or not f:IsVisible() then return end
            remaining = remaining-1
            if remaining<=0 then
                offers(p, "Review expired. No request went out. Choose an offer to try again.")
            elseif remaining%10==0 then f.hint:SetText(math.ceil(remaining/10).."s left to review") end
        end)
    end
end

local function summon(p)
    local o = p.offer
    lesson(p, "summon", 5, "Check the summon", "Summoner   ·   " .. o.name .. "\nDestination   ·   " .. o.place,
        "Helpers ready 2/2   ·   Sample summon",
        "Compare the name and landing with your request. If either looks wrong, decline and ask the driver.",
        "Accept summon", "Decline", "Booked   ·   " .. o.name .. "   ·   " .. o.place .. "   ·   " .. o.fare .. "g")
end

startFlight = function(p,rate)
    p.time, p.stop, p.rate, p.acc, p.last = 0, 1, rate or 1, 0, nil
    p.paused = p.calm
    lesson(p, "flight", 4, "Driver on the way", "", "", "", "Skip flight", "Pause flight")
    paint(p)
    controls(p)
end

trade = function(p)
    local o = p.offer
    lesson(p, "trade", 6, "Enter the fare", "You landed in " .. o.place .. ". Check who you're trading with.",
        "Trade with " .. o.name .. "   ·   Sample fare " .. o.fare .. "g",
        "Type the sample amount in gold. The field below is just for practice. No trade opens.",
        "Check practice trade", "Clear amount")
    f.gold.edit:SetFocus()
end

local function portal(p)
    if p.calm then return trade(p) end
    p.warp, p.acc = 0, 0
    lesson(p, "warp", 5, "Check the summon", "", "", "", "Accept summon", "Decline")
    f.title:SetText("Summoning to "..p.offer.place)
    active(f.simulate, false)
    active(f.alternate, false)
    paint(p)
    f:SetScript("OnUpdate",tick)
end

local function checkFare(p)
    local o, raw = p.offer, f.gold.edit:GetText()
    if not raw:match("^%d+$") or tonumber(raw) ~= o.fare then
        f.warning:SetText("Agreed fare is " .. o.fare .. "g. Type " .. o.fare .. " in the practice field, then check again.")
        f.gold.edit:SetFocus()
        f.gold.edit:HighlightText()
        return
    end
    f.gold.edit:ClearFocus()
    f.gold.edit:SetText("")
    lesson(p, "done", 6, "Practice complete", "Landed in " .. o.place .. " with " .. o.name .. ".\n" ..
        (o == city and "You made it to your group." or "You saved 1g. Walk into Ironforge."),
        "Sample fare " .. o.fare .. "g   ·   Real gold spent 0g",
        "You completed one fictional pickup. No players were contacted.",
        "Try again", nil, "In WoW, both players must accept the trade.")
end

local function act(primary)
    local p = pending
    if not p then return end
    local o, stage = p.offer, p.stage
    if stage == "offers" then
        review(p, primary and city or village)
    elseif stage == "review" then
        if not primary then return offers(p, "Cancelled. No request sent. Choose another landing or try again.") end
        if p.guard then return end
        p.sent = true
        lesson(p, "invite", 3, "Request sent", o.name .. " received one practice request.\nThey've invited you to a group.",
            o.name .. "   ·   " .. o.place .. "   ·   " .. o.fare .. "g",
            "Check who invited you. In WoW you only need this step if you aren't already grouped.",
            "Accept invite", "Decline invite", "This invitation exists only in practice.")
    elseif p.guard and (stage == "summon" or stage == "invite" and primary) then
        return -- A second click on Skip must never count as accepting a summon.
    elseif (stage == "invite" or stage == "summon") and not primary then
        lesson(p, "declined", stage == "invite" and 3 or 5, stage == "invite" and "Invite declined" or "Summon declined",
            "You stayed in Stormwind.", "The earlier practice request still counts.",
            "In WoW, check with the Warlock before asking again. They may already have spent a shard.",
            "Try again", nil, "No players contacted. No gold spent.")
    elseif stage == "invite" then
        startFlight(p)
    elseif stage == "flight" then
        if primary and p.time>=24 then
            if not p.guard then summon(p) end
        elseif p.calm then
            p.stop = math.max(1,math.min(#stops,p.stop+(primary and 1 or -1)))
            seek(p,stops[p.stop])
        elseif p.time>=24 then
            startFlight(p,p.watch and 4 or 1)
        elseif primary and not p.watch then
            seek(p,24)
        elseif p.watch and not primary then
            startFlight(p,p.rate==4 and 1 or 4)
        else
            p.paused, p.acc = not p.paused, 0
            controls(p)
        end
    elseif stage == "summon" then
        portal(p)
    elseif stage == "trade" then
        if primary then return checkFare(p) end
        f.gold.edit:SetText("")
        f.gold.edit:SetFocus()
    elseif stage == "done" or stage == "declined" then
        offers(p)
    end
end

local function resize()
    if f then
        local scale = math.min(W.Scale(), (UIParent:GetWidth() - 16) / WIDTH, (UIParent:GetHeight() - 16) / HEIGHT)
        f:SetScale(math.max(0.1, scale))
        P.Paint(f.phone,"SIM")
    end
end

local function make()
    if f then return end
    f = CreateFrame("Frame", "WuberPractice", UIParent)
    f:Hide()
    f:SetSize(WIDTH, HEIGHT)
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) self:StartMoving() self.moving = true end)
    f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() self.moving = nil end)
    table.insert(UISpecialFrames, "WuberPractice")
    f.phone = P.Build(f)
    f.phone.home:SetScript("OnClick",leave)
    W.PickupScene.Warm(f)
    f.status = words(f, LEFT, 49, SPACE, 20, 12, true)
    f.bars = {}
    for i = 1, 6 do f.bars[i] = block(f, "ARTWORK", LEFT+(i-1)*55, 75, 49, 3) end
    f.title = words(f, LEFT, 96, SPACE, 35, 23, true)
    f.card = P.Round(f, "BACKGROUND", 1, 16, LEFT, 142, SPACE, 105)
    f.route = words(f, LEFT+14, 156, SPACE-28, 46, 15)
    f.driver = words(f, LEFT+14, 204, SPACE-28, 38, 13, true)
    f.warning = words(f, LEFT, 266, SPACE, 78, 14)
    f.hint = words(f, LEFT, 355, SPACE, BUTTON, 13, true, true)
    f.pace = button(f, LEFT, 355, SPACE, "", function()
        if pending.stage == "offers" then
            pending.slow = not pending.slow
            offers(pending)
        end
    end)
    f.simulate = button(f, LEFT, 419, SPACE, "", function() act(true) end, true)
    f.alternate = button(f, LEFT, 476, SPACE, "", function() act(false) end)
    f.shield = block(f,"ARTWORK",126,544,17,17)
    P.Icon(f.shield,"shield")
    f.tag = words(f, 150, 540, 128, 24, 12, true, true)
    f.tag:SetJustifyH("LEFT")
    f.tag:SetText(L("LOCAL ONLY"))
    f.cancel = button(f, LEFT, 585, SPACE, "", leave)
    f.restart = button(f, LEFT+HALF+8, 585, HALF, "Restart", function() offers(pending) end)
    buildFlight()
    f.gold = CreateFrame("Frame", nil, f)
    f.gold:SetSize(SPACE, BUTTON)
    f.gold:SetPoint("TOPLEFT", f, "TOPLEFT", LEFT, -355)
    f.gold.fill = P.Round(f.gold,"BACKGROUND",0,12)
    f.gold.label = words(f.gold, 0, 0, 147, BUTTON, 14, true, true)
    f.gold.label:SetText(L("Practice gold"))
    f.gold.divider = block(f.gold, "ARTWORK", 146, 8, 1, BUTTON-16)
    local edit = CreateFrame("EditBox", nil, f.gold)
    f.gold.edit = edit
    edit:SetSize(SPACE-150, BUTTON)
    edit:SetPoint("RIGHT", f.gold, "RIGHT")
    edit:SetAutoFocus(false)
    W.Theme.Font(edit,false,16)
    edit:SetTextInsets(12, 12, 0, 0)
    edit:SetMaxLetters(6)
    edit:SetScript("OnEscapePressed", Mod.Close)
    edit:SetScript("OnEnterPressed", function()
        if pending and pending.stage == "trade" then checkFare(pending) end
    end)

    f:SetScript("OnHide", function(self) if not self:IsShown() then reset() end end)
    f:RegisterEvent("PLAYER_REGEN_DISABLED")
    f:RegisterEvent("PLAYER_LEAVING_WORLD")
    f:RegisterEvent("CONFIRM_SUMMON")
    f:RegisterEvent("DISPLAY_SIZE_CHANGED")
    f:RegisterEvent("UI_SCALE_CHANGED")
    f:SetScript("OnEvent", function(self, event)
        if not pending then return end
        if event == "DISPLAY_SIZE_CHANGED" or event == "UI_SCALE_CHANGED" then resize()
        else Mod.Close() end
    end)
end

function Mod.Open(mode)
    if InCombatLockdown() then return false end
    Mod.Close()
    make()
    resize()
    f:ClearAllPoints()
    f:SetPoint("CENTER", UIParent, "CENTER")
    local c=W.palette
    f.card:SetColorTexture(unpack(c.card))
    for _,label in ipairs({f.status,f.driver,f.hint,f.flight.caption}) do
        label:SetTextColor(unpack(c.accent))
    end
    for _,label in ipairs({f.title,f.route,f.gold.label,f.gold.edit}) do
        label:SetTextColor(unpack(c.text))
    end
    f.warning:SetTextColor(unpack(c.muted))
    f.tag:SetTextColor(unpack(c.muted))
    f.shield:SetVertexColor(unpack(c.muted))
    f.gold.fill:SetColorTexture(unpack(c.hover))
    f.gold.divider:SetColorTexture(unpack(c.muted))
    f.flight.fill:SetColorTexture(unpack(c.accent))
    f.flight.thumb:SetVertexColor(unpack(c.accent))
    f.flight.track:SetColorTexture(unpack(c.line))
    buttonColour(f.pace,false)
    buttonColour(f.restart,false)
    pending = {calm=W.ReduceMotion()}
    if mode=="watch" then
        pending.offer, pending.watch = city, true
        startFlight(pending)
    else
        offers(pending)
    end
    f:Show()
    return true
end
