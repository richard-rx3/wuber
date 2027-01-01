-- SPDX-License-Identifier: GPL-3.0-only
-- The six-step local lesson uses the same phone, palette and controls as Ride.
-- The fictional ride, timer, choices and practice amount exist only while open.
local _, W = ...
local L = W.L or function(text) return text end
local Mod = W.Module("RX3.Practice", {"Theme.Tokens", "RX3.Motion", "RX3.Phone", "RX3.PickupScene"})
W.Practice = Mod

local f, pending
local WIDTH, HEIGHT, LEFT, SPACE = 376, 657, 26, 324
local HALF, BUTTON, MAP = (SPACE-8)/2, 46, 211
local P, M = W.Phone, W.Motion
local WHITE, BLACK = {1,1,1}, {0,0,0}
local buttons = {}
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
    M.Stop()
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

local function mix(a,b,k) return {a[1]+(b[1]-a[1])*k,a[2]+(b[2]-a[2])*k,a[3]+(b[3]-a[3])*k} end
-- The same button as on the other pages: a face that drops onto its lip. Only paint moves.
local function buttonPaint(b)
    local c=W.palette
    local col=b.primary and c.gold or c.card
    col=mix(col,b.primary and WHITE or c.accent,(b.hv or 0)*(b.primary and .13 or .16))
    col=mix(col,BLACK,math.max(0,math.min(1,b.pr or 0))*.08)
    P.Ramp(b.fill,b.primary and mix(col,WHITE,.12) or col,col)
    b.lip:SetColorTexture(unpack(mix(col,BLACK,b.primary and .42 or c.light and .2 or .5)))
    b.label:SetTextColor(unpack(b.primary and c.ink or c.text))
    b.face:ClearAllPoints()
    b.face:SetPoint("TOPLEFT",b,"TOPLEFT",0,-2*(b.pr or 0))
    b:SetAlpha(.48+.52*(b.lit or 1))
end
local function shape(b,width)
    b:SetWidth(width)
    b.face:SetSize(width,BUTTON-3)
    b.label:SetWidth(width)
    b.fill.w,b.lip.w=nil,nil
    b.fill:Move(0,0,width,BUTTON-3)
    b.lip:Move(0,2,width,BUTTON-2)
end
local function button(parent, x, y, width, title, action, primary)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(width, BUTTON)
    b:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
    b.lip = P.Round(b,"BACKGROUND",0,17,0,2,1,1)
    b.face = CreateFrame("Frame",nil,b)
    b.fill = P.Round(b.face,"BACKGROUND",1,17,0,0,1,1)
    b.primary = primary
    b.id = "lesson"..#buttons+1
    b.kind, b.strong, b.drop, b.round = primary and "gold" or "card", primary, 0, 17
    b.label = words(b.face, 0, 0, width, BUTTON-3, width==HALF and 12 or 14, true, true)
    b.label:SetText(L(title))
    shape(b,width)
    b:SetScript("OnEnter", function() if b:IsEnabled() then M.To("h:"..b.id,1,"press") end end)
    b:SetScript("OnLeave", function() M.To("h:"..b.id,0,"press") M.To("p:"..b.id,0,"release") end)
    b:SetScript("OnMouseDown", function() if b:IsEnabled() then M.To("p:"..b.id,1,"press") end end)
    b:SetScript("OnMouseUp", function() M.To("p:"..b.id,0,"release") end)
    b:SetScript("OnClick", function()
        if not (pending and b:IsVisible() and b:IsEnabled()) then return end
        if W.Kit then W.Kit.Tap(b) end
        action()
    end)
    buttons[#buttons+1] = b
    return b
end

local function active(b, enabled)
    b:SetEnabled(enabled)
    M.To("l:"..b.id,enabled and 1 or 0,"press")
end

-- The familiar acts out each step beside the words. He hops once as it opens.
local POSE={offers=6,review=22,invite=13,summon=23,trade=0,done=11,declined=14}
local function picture(stage)
    local cell=POSE[stage]
    local on=cell and not (W.db and W.db.imp==false)
    f.imp:SetShown(on or false) f.shade:SetShown(on or false)
    f.swirl:SetShown(stage=="summon")
    if stage=="summon" then
        P.Portal(f.swirl)
        M.Mark("lesson portal")
        M.Run("lesson portal",1.1,0,function(k)
            local s=104*math.min(1,M.Out(k*1.6))
            f.swirl:SetSize(math.max(1,s),math.max(1,s))
            f.swirl:SetRotation(k<1 and -M.Out(k)*math.pi*3 or 0)
        end)
    end
    if not on then return end
    f.imp:SetTexCoord(cell%8/8,(cell%8+1)/8,math.floor(cell/8)/4,(math.floor(cell/8)+1)/4)
    M.Bind("lesson hop",0,"hop",function(v)
        local up=math.max(0,v)
        local squash=math.max(-.3,math.min(.45,-v*.002))
        f.imp:SetSize(106*(1+squash*.5),106*(1-squash))
        f.imp:ClearAllPoints()
        f.imp:SetPoint("BOTTOM",f.body,"TOPLEFT",298,-274+up)
        f.shade:SetAlpha(.9*(1-math.min(.75,up/60)))
    end,.1)
    M.Kick("lesson hop",nil,stage=="done" and 460 or 250,"hop",0)
end
-- Every spring this page uses, tied to what it paints now.
local function rig(step,dir)
    M.Begin()
    for _,b in ipairs(buttons) do
        M.Bind("h:"..b.id,b:IsMouseOver() and b:IsEnabled() and 1 or 0,"press",function(v) b.hv=v buttonPaint(b) end,.01)
        M.Bind("p:"..b.id,0,"release",function(v) b.pr=v buttonPaint(b) end,.01)
        M.Bind("l:"..b.id,b:IsEnabled() and 1 or 0,"press",function(v) b.lit=v buttonPaint(b) end,.01)
    end
    for i,bar in ipairs(f.bars) do
        M.Bind("bar"..i,i<=step and 1 or 0,"page",function(v)
            if v<.03 then bar:Hide() return end
            bar:Show()
            bar.w=nil
            bar:Move(LEFT+(i-1)*55,75,49*math.min(1,v),4)
            bar:SetColorTexture(unpack(W.palette.accent))
        end,.004)
    end
    -- The words slide in like a page. The buttons stay where they are.
    M.Bind("lesson x",0,"page",function(v)
        f.body:ClearAllPoints()
        f.body:SetPoint("TOPLEFT",f,"TOPLEFT",v,0)
    end,.05)
    M.Bind("lesson a",1,"page",function(v) f.body:SetAlpha(math.max(0,math.min(1,v))) end,.01)
    if dir then
        M.Kick("lesson x",dir*20,0,"set",0)
        M.Kick("lesson a",.35,0,"set",1)
    end
end
local function title(s)
    W.Theme.Heading(f.title,24,s)
    f.title:SetText(s)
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
            title(t<20 and (o.name.."   ·   "..value) or value)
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

local function lesson(p, stage, step, heading, route, driver, warning, primary, secondary, hint)
    release(p)
    local dir = p.stage~=stage and ((p.step or 0)>step and -1 or 1) or nil
    p.stage, f.stage, p.step = stage, stage, step
    local animated = stage=="flight" or stage=="warp"
    f.card:SetShown(not animated)
    f.edge:SetShown(not animated)
    for _,label in ipairs({f.route, f.driver, f.warning}) do label:SetShown(not animated) end
    f.status:SetText(L("PRACTICE") .. "   " .. step .. "/6   ·   " .. L(p.sent and "1 simulated request" or "0 requests"))
    title(L(heading))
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
    shape(f.cancel,width)
    W.Theme.Font(f.cancel.label,true,restart and 12 or 14)
    f.cancel.label:SetText(L(stage == "done" and "Done" or "Leave practice"))
    f.left:Hide()
    rig(step,dir)
    picture(stage)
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
        f.left:SetWidth(SPACE)
        f.left:SetShown(not p.calm) -- the seconds are in words too
        p.timer = C_Timer.NewTicker(.1, function()
            if p~=pending or p.stage~="review" or not f:IsVisible() then return end
            remaining = remaining-1
            f.left:SetWidth(math.max(1,SPACE*remaining/300))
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
    title("Summoning to "..p.offer.place)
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
    -- Everything that slides between steps. The buttons sit outside it.
    f.body = CreateFrame("Frame",nil,f)
    f.body:SetSize(WIDTH,HEIGHT)
    f.body:SetPoint("TOPLEFT",f,"TOPLEFT",0,0)
    f.status = words(f, LEFT, 49, SPACE, 20, 12, true)
    f.tracks, f.bars = {}, {}
    for i = 1, 6 do
        f.tracks[i] = P.Round(f,"ARTWORK",0,2,LEFT+(i-1)*55,75,49,4)
        f.bars[i] = P.Round(f,"ARTWORK",1,2,LEFT+(i-1)*55,75,49,4)
    end
    f.title = words(f.body, LEFT, 94, SPACE, 36, 24, true)
    f.edge = P.Round(f.body,"BACKGROUND",0,16,LEFT,138,SPACE,132)
    f.card = P.Round(f.body,"BACKGROUND",1,16,LEFT,139,SPACE,130)
    f.route = words(f.body, LEFT+14, 148, 212, 78, 13)
    f.driver = words(f.body, LEFT+14, 228, 212, 38, 13, true)
    f.warning = words(f.body, LEFT, 282, SPACE, 66, 13)
    f.swirl = f.body:CreateTexture(nil,"BORDER")
    f.swirl:SetPoint("CENTER",f.body,"TOPLEFT",298,-204)
    f.shade = f.body:CreateTexture(nil,"ARTWORK",nil,1)
    f.shade:SetTexture(MEDIA.."RX3Next\\imp_acts")
    f.shade:SetTexCoord(0,.125,.75,1)
    f.shade:SetSize(106,106)
    f.shade:SetPoint("BOTTOM",f.body,"TOPLEFT",298,-274)
    f.imp = f.body:CreateTexture(nil,"ARTWORK",nil,2)
    f.imp:SetTexture(MEDIA.."RX3Next\\imp_acts")
    f.left = f:CreateTexture(nil,"ARTWORK")
    f.left:SetPoint("TOPLEFT",f,"TOPLEFT",LEFT,-398)
    f.left:SetSize(SPACE,2)
    f.left:Hide()
    f.hint = words(f.body, LEFT, 355, SPACE, BUTTON-4, 13, true, true)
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
    -- It opens where your Wuber was, not in the middle of the screen.
    local home=W.UI and W.UI.frame
    local hx,hy
    if home then hx,hy=home:GetCenter() end
    if hx and hy then
        local k=home:GetEffectiveScale()/f:GetEffectiveScale()
        f:SetPoint("CENTER", UIParent, "BOTTOMLEFT", hx*k, hy*k)
    else f:SetPoint("CENTER", UIParent, "CENTER") end
    local c=W.palette
    P.Ramp(f.edge,mix(c.card,c.light and WHITE or mix(c.accent,WHITE,.5),c.light and .9 or .16),mix(c.bg,BLACK,c.light and .16 or .5))
    P.Ramp(f.card,mix(c.card,c.light and WHITE or c.accent,c.light and .25 or .05),c.card)
    for _,track in ipairs(f.tracks) do track:SetColorTexture(unpack(c.line)) end
    f.left:SetColorTexture(unpack(c.accent))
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
    pending = {calm=W.ReduceMotion()}
    if mode=="watch" then
        pending.offer, pending.watch = city, true
        startFlight(pending)
    else
        offers(pending)
    end
    f:Show()
    M.Free("lesson island",.8,function(k) f.phone.portal:SetRotation(k<1 and -M.Out(k)*math.pi*3 or 0) end)
    return true
end
