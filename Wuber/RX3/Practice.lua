-- SPDX-License-Identifier: GPL-3.0-only
-- RX3 4.5.0. The local lesson from UI/Pickup.lua lives on its own frame.
-- The fictional ride, timer, choices and practice amount exist only while open.
local _, W = ...
local L = W.L or function(text) return text end
local Mod = W.Module("RX3.Practice", {"Theme.Tokens"})
W.Practice = Mod

local f, pending
local WIDTH, HEIGHT, LEFT, SPACE = 432, 456, 22, 388
local MEDIA = "Interface\\AddOns\\Wuber\\Media\\"
local city = { name = "Ember", place = "Ironforge", fare = 2 }
local village = { name = "Ashveil", place = "Kharanos", fare = 1 }

function Mod.IsShown()
    return pending ~= nil and f:IsShown()
end

local function reset()
    pending = nil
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
end

local function leave()
    Mod.Close()
    if not InCombatLockdown() then W.Show("Ride") end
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
    t:SetTextColor(0.95, 0.97, 1)
    return t
end

local function button(parent, x, y, width, title, action, primary)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, 37)
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    b.fill = b:CreateTexture(nil, "BACKGROUND")
    b.fill:SetAllPoints()
    b.fill:SetColorTexture(0.115, 0.16, 0.19, 1)
    local glint = b:CreateTexture(nil, "HIGHLIGHT")
    glint:SetAllPoints()
    glint:SetColorTexture(1, 1, 1, 0.085)
    b.label = words(b, 0, 0, width, 37, 14, true, true)
    b.label:SetText(L(title))
    if primary then b.label:SetTextColor(0.025, 0.045, 0.07) end
    b:SetScript("OnClick", function()
        if pending and b:IsVisible() and b:IsEnabled() then action() end
    end)
    return b
end

local function active(b, enabled)
    b:SetEnabled(enabled)
    b:SetAlpha(enabled and 1 or 0.48)
end

-- A reusable diagram. Its geometry is fixed and uses no map or unit positions.
local function locate(t, x, y)
    t:ClearAllPoints()
    t:SetPoint("CENTER", f.flight, "LEFT", x, y)
end
local function arc(u) return 20 + (SPACE - 40) * u, 16 * math.sin(u * math.pi) - 7 end

local function buildFlight()
    local strip = CreateFrame("Frame", nil, f)
    f.flight = strip
    strip:SetSize(SPACE, 44)
    strip:SetPoint("TOPLEFT", f, "TOPLEFT", LEFT, -250)
    strip.accents = {}
    local function shape(w, h, accent, layer, texture)
        local t = strip:CreateTexture(nil, layer or "ARTWORK")
        t:SetTexture(MEDIA .. (texture or "circle"))
        t:SetSize(w, h)
        if accent then strip.accents[#strip.accents + 1] = t end
        return t
    end
    for i = 1, 19 do
        local dot = shape(4, 4, true)
        dot:SetAlpha(0.48)
        locate(dot, arc(i / 20))
    end
    locate(shape(18, 18, false, "ARTWORK", "pin"), arc(0))
    locate(shape(26, 26, true, "ARTWORK", "portal_still"), arc(1))
    strip.body = shape(16, 7, false, "OVERLAY")
    strip.head = shape(6, 6, false, "OVERLAY")
    strip.tail = shape(11, 3, true, "OVERLAY")
    strip.wings = {}
    for i = 1, 6 do
        strip.wings[i] = shape(13 - 2 * ((i - 1) % 3), 5, true, "OVERLAY")
    end
end

local function fly(p, elapsed)
    local moving = not W.ReduceMotion()
    local progress = math.min(1, elapsed / 4)
    local x, y = arc(moving and progress or (progress == 1 and 1 or 0))
    local spread = progress == 1 and 0.28 or (moving and 0.73 + math.sin(elapsed * 10) * 0.26 or 0.85)
    locate(f.flight.body, x, y)
    locate(f.flight.head, x + 8, y + 1)
    locate(f.flight.tail, x - 10, y)
    for i = 1, 3 do
        locate(f.flight.wings[i], x + 4 - i * 3, y + i * 4 * spread)
        locate(f.flight.wings[i + 3], x + 4 - i * 3, y - i * 4 * spread)
    end
    local second = math.floor(elapsed)
    if p.second ~= second then
        p.second = second
        if second < 4 then
            f.driver:SetText(p.offer.name .. " flying to " .. p.offer.place .. "   ·   about " .. (4 - second) .. "s")
        else
            f.driver:SetText("At " .. p.offer.place .. "   ·   Helpers ready " .. math.min(2, second - 4) .. "/2")
        end
    end
end

local function lesson(p, stage, step, title, route, driver, warning, primary, secondary, hint)
    p.stage, p.start, p.left = stage, GetTime(), nil
    f.status:SetText(L("PRACTICE") .. "   " .. step .. "/6   ·   " .. L(p.sent and "1 simulated request" or "0 requests"))
    local r, g, b = W.Colors()
    for i, bar in ipairs(f.bars) do
        if i <= step then bar:SetColorTexture(r, g, b, 1)
        else bar:SetColorTexture(0.18, 0.24, 0.25, 1) end
    end
    f.title:SetText(L(title))
    f.route:SetText(route)
    f.driver:SetText(driver)
    f.warning:SetText(warning)
    f.hint:SetText(hint or "")
    f.pace:SetShown(stage == "offers")
    f.gold:SetShown(stage == "trade")
    f.flight:SetShown(stage == "flight")
    active(f.simulate, stage ~= "review" and stage ~= "summon")
    active(f.alternate, stage ~= "summon")
    f.simulate.label:SetText(L(primary))
    f.alternate.label:SetText(L(secondary or ""))
    f.alternate:SetShown(secondary ~= nil)
    local restart = stage ~= "offers" and stage ~= "done" and stage ~= "declined"
    f.restart:SetShown(restart)
    local width = restart and 190 or SPACE
    f.cancel:SetWidth(width)
    f.cancel.label:SetWidth(width)
    f.cancel.label:SetText(L(stage == "done" and "Done" or "Leave practice"))
end

local function offers(p, feedback)
    p.offer, p.sent, p.paused = nil, nil, nil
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
    p.offer, p.unlocked = offer, nil
    lesson(p, "review", 2, "Ready for pickup?", "Stormwind  →  " .. offer.place,
        offer.name .. "   ·   " .. offer.fare .. "g   ·   " .. (offer == city and "Inside Ironforge" or "Walk from Kharanos"),
        "Confirm the landing first. A Warlock may spend a Soul Shard to summon you. This request is simulated.",
        "Confirm pickup", "Cancel", p.slow and "Untimed practice" or "30s left to review")
end

local function summon(p)
    local o = p.offer
    p.landed = nil
    lesson(p, "summon", 5, "Check the summon", "Summoner   ·   " .. o.name .. "\nDestination   ·   " .. o.place,
        "Helpers ready 2/2   ·   Sample summon",
        "Compare the name and landing with your request. If either looks wrong, decline and ask the driver.",
        "Accept summon", "Decline", "Booked   ·   " .. o.name .. "   ·   " .. o.place .. "   ·   " .. o.fare .. "g")
end

local function tick(p)
    local elapsed = GetTime() - p.start
    if p.stage == "review" then
        if not p.unlocked and elapsed >= 0.65 then
            p.unlocked = true
            active(f.simulate, true)
        end
        if not p.slow then
            local left = math.ceil(30 - elapsed)
            if left <= 0 then return offers(p, "Review expired. No request went out. Choose an offer to try again.") end
            if left ~= p.left then
                p.left = left
                f.hint:SetText(left .. "s left to review")
            end
        end
    elseif p.stage == "summon" and not p.landed and elapsed >= 0.35 then
        p.landed = true
        active(f.simulate, true)
        active(f.alternate, true)
    elseif p.stage == "flight" and not p.paused then
        if elapsed >= 6 then return summon(p) end
        if elapsed >= p.nextFrame then
            p.nextFrame = elapsed + 1 / 30
            fly(p, elapsed)
        end
    end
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
        tick(p)
        if p.stage ~= stage then return end
        if not primary then return offers(p, "Cancelled. No request sent. Choose another landing or try again.") end
        if not p.unlocked then return end
        p.sent = true
        lesson(p, "invite", 3, "Request sent", o.name .. " received one practice request.\nThey've invited you to a group.",
            o.name .. "   ·   " .. o.place .. "   ·   " .. o.fare .. "g",
            "Check who invited you. In WoW you only need this step if you aren't already grouped.",
            "Accept invite", "Decline invite", "This invitation exists only in practice.")
    elseif stage == "summon" and not p.landed then
        return -- A second click on Skip must never count as accepting a summon.
    elseif (stage == "invite" or stage == "summon") and not primary then
        lesson(p, "declined", stage == "invite" and 3 or 5, stage == "invite" and "Invite declined" or "Summon declined",
            "You stayed in Stormwind.", "The earlier practice request still counts.",
            "In WoW, check with the Warlock before asking again. They may already have spent a shard.",
            "Try again", nil, "No players contacted. No gold spent.")
    elseif stage == "invite" then
        lesson(p, "flight", 4, "Driver on the way", "You're in Stormwind. " .. o.name .. " is flying to the summoning point.",
            "", "Wait for the Warlock and two helpers. This flight and timer are simulated.",
            "Skip flight", "Pause flight")
        p.nextFrame, p.second, p.paused = 0, nil, nil
        tick(p)
    elseif stage == "flight" then
        if primary then return summon(p) end
        if p.paused then
            p.start = p.start + GetTime() - p.paused
            p.paused = nil
        else
            p.paused = GetTime()
        end
        f.alternate.label:SetText(L(p.paused and "Resume flight" or "Pause flight"))
    elseif stage == "summon" then
        lesson(p, "trade", 6, "Enter the fare", "You landed in " .. o.place .. ". Check who you're trading with.",
            "Trade with " .. o.name .. "   ·   Sample fare " .. o.fare .. "g",
            "Type the sample amount in gold. The field below is just for practice. No trade opens.",
            "Check practice trade", "Clear amount")
        f.gold.edit:SetFocus()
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
    block(f, "BACKGROUND", 0, 0, WIDTH, HEIGHT):SetColorTexture(0.22, 0.28, 0.31, 1)
    block(f, "BORDER", 1, 1, WIDTH-2, HEIGHT-2):SetColorTexture(0.038, 0.063, 0.084, 1)
    f.status = words(f, LEFT, 20, 294, 18, 12, true)
    f.tag = words(f, WIDTH-LEFT-88, 20, 88, 18, 12, true)
    f.tag:SetJustifyH("RIGHT")
    f.tag:SetText(L("LOCAL ONLY"))
    f.bars = {}
    for i = 1, 6 do f.bars[i] = block(f, "ARTWORK", LEFT+(i-1)*66, 46, 58, 3) end
    f.title = words(f, LEFT, 68, SPACE, 35, 24, true)
    f.route = words(f, LEFT, 111, SPACE, 42, 15)
    f.driver = words(f, LEFT, 158, SPACE, 38, 14, true)
    f.warning = words(f, LEFT, 194, SPACE, 54, 14)
    f.warning:SetTextColor(0.78, 0.84, 0.89)
    f.hint = words(f, LEFT, 255, SPACE, 37, 13, true, true)
    f.pace = button(f, LEFT, 255, SPACE, "", function()
        if pending.stage == "offers" then
            pending.slow = not pending.slow
            offers(pending)
        end
    end)
    f.simulate = button(f, LEFT, 306, SPACE, "", function() act(true) end, true)
    f.alternate = button(f, LEFT, 351, SPACE, "", function() act(false) end)
    f.cancel = button(f, LEFT, 396, SPACE, "", leave)
    f.restart = button(f, LEFT+198, 396, 190, "Restart", function() offers(pending) end)
    buildFlight()
    f.gold = CreateFrame("Frame", nil, f)
    f.gold:SetSize(SPACE, 37)
    f.gold:SetPoint("TOPLEFT", f, "TOPLEFT", LEFT, -255)
    block(f.gold, "BACKGROUND", 0, 0, SPACE, 37):SetColorTexture(0.13, 0.18, 0.21, 1)
    words(f.gold, 0, 0, 147, 37, 14, true, true):SetText(L("Practice gold"))
    block(f.gold, "ARTWORK", 146, 5, 1, 27):SetColorTexture(0.4, 0.5, 0.55, 1)
    local edit = CreateFrame("EditBox", nil, f.gold)
    f.gold.edit = edit
    edit:SetSize(SPACE-150, 37)
    edit:SetPoint("RIGHT", f.gold, "RIGHT")
    edit:SetAutoFocus(false)
    W.Theme.Font(edit,false,16)
    edit:SetTextColor(1, 1, 1)
    edit:SetTextInsets(12, 12, 0, 0)
    edit:SetMaxLetters(6)
    edit:SetScript("OnEscapePressed", Mod.Close)
    edit:SetScript("OnEnterPressed", function()
        if pending and pending.stage == "trade" then checkFare(pending) end
    end)

    f:SetScript("OnHide", reset)
    f:SetScript("OnUpdate", function() if pending then tick(pending) end end)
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

function Mod.Open()
    if InCombatLockdown() then return false end
    make()
    resize()
    f:ClearAllPoints()
    f:SetPoint("CENTER", UIParent, "CENTER")
    local r, g, b = W.Colors()
    f.status:SetTextColor(r, g, b)
    f.driver:SetTextColor(r, g, b)
    f.hint:SetTextColor(r, g, b)
    f.simulate.fill:SetColorTexture(r, g, b, 1)
    for _, t in ipairs(f.flight.accents) do t:SetVertexColor(r, g, b, 1) end
    pending = {}
    offers(pending)
    f:Show()
    return true
end
