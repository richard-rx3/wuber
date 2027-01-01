-- SPDX-License-Identifier: GPL-3.0-only
-- Read only our own state. The driver confirms the exact pickup and two helpers.
-- Neither the confirmation nor any part of the area snapshot is sent or saved.
local _, W = ...
local R = W.Module("RX3.Readiness", {"RX3.Local"})
W.Readiness = R
R.MAX_QUEUE, R.MAX_MINUTES = 9, 10

local function integer(n, low, high)
    n = W.Plain(n)
    return type(n)=="number" and n>=low and n<=high and n==math.floor(n)
end

-- The new rider is included. Queue and pace are both driver estimates.
function R.Estimate(queue, minutes)
    if integer(queue,0,R.MAX_QUEUE) and integer(minutes,1,R.MAX_MINUTES) then
        return (queue+1)*minutes
    end
    return nil
end

function R.Describe(queue, minutes)
    local estimate = R.Estimate(queue, minutes)
    if not estimate then return "Wait unknown" end
    return ("%d ahead · ~%d min"):format(queue,estimate)
end

local function read(fn, ...)
    if type(fn)=="function" then
        local ok, a, b = pcall(fn,...)
        if ok then return W.Plain(a), W.Plain(b) end
    end
end

local function area()
    local zone = read(GetRealZoneText)
    if type(zone)~="string" or zone=="" then zone=read(GetZoneText) end
    local map = read(C_Map and C_Map.GetBestMapForUnit,"player")
    if not integer(map,1,999999) then map=nil end
    local sub = read(GetSubZoneText)
    if type(sub)~="string" then sub=nil end
    if type(zone)~="string" or zone=="" then zone=nil end
    if zone or map then return {zone=zone,map=map,sub=sub} end
end

local function inspect(place, state)
    if type(place)~="table" or W.Travel.Find(place)~=place then return "Select a pickup first" end
    local _, class = read(UnitClass,"player")
    if not class then return "Class unavailable" end
    if class~="WARLOCK" then return "Warlock required" end
    local dead = read(UnitIsDeadOrGhost,"player")
    if dead==true then return "Resurrect first" end
    if dead~=false then return "Life status unavailable" end
    local combat = read(UnitAffectingCombat,"player")
    if combat or read(InCombatLockdown) then return "Leave combat first" end
    if combat~=false then return "Combat status unavailable" end
    if read(UnitIsAFK,"player") then return "Return from AFK" end
    -- Spell 698 is the Warlock's Ritual of Summoning. Fall back to an
    -- explicit driver declaration only on clients without either query.
    if type(IsPlayerSpell)=="function" or type(IsSpellKnown)=="function" then
        local ritual = read(IsPlayerSpell,698)
        if ritual==nil then ritual=read(IsSpellKnown,698) end
        if ritual==false then return "Ritual not learned" end
        if ritual~=true then return "Spellbook unavailable" end
        state.ritual=true
    end
    state.shards = W.Stock("shard")
    if not state.shards then return "Shard count unavailable" end
    if state.shards<1 then return "Need a Soul Shard" end
    -- Different entrances can be in different maps. Remember where the
    -- driver confirmed instead of inferring a precise pickup from a map ID.
    local here = area()
    if not here then return "Waiting for your area" end
    return nil, here
end

-- The three things the Drive page shows side by side, each on its own.
function R.Parts()
    local _, class = read(UnitClass,"player")
    local shards = W.Stock("shard")
    local combat = read(UnitAffectingCombat,"player")
    local dead = read(UnitIsDeadOrGhost,"player")
    local away = read(UnitIsAFK,"player")
    return {
        {title="Class",ok=class=="WARLOCK",text=class=="WARLOCK" and "Warlock" or class and "Wrong class" or "Unknown"},
        {title="Soul Shards",ok=(shards or 0)>0,text=not shards and "Unknown" or shards<1 and "None left" or shards.." in bags"},
        {title="Combat",ok=combat==false and dead==false and not away,
            text=dead and "You’re dead" or combat and "In combat" or away and "You’re AFK" or combat==false and "Clear" or "Unknown"},
    }
end

local stamp = {}

-- Call only on an explicit confirmation click. The returned token lives
-- with the active duty session and becomes unusable if any check fails.
function R.Confirm(place)
    local reason, here = inspect(place,{})
    if reason then return nil,reason end
    here.place=place
    return {[stamp]=here}
end

function R.Check(place, confirmation)
    local state = {ready=false,eligible=false,confirmed=false}
    local reason, here = inspect(place,state)
    local previous = type(confirmation)=="table" and confirmation[stamp]
    state.eligible = here~=nil
    if previous then
        if here and previous.place==place and previous.map==here.map
           and previous.zone==here.zone and previous.sub==here.sub then
            state.ready, state.confirmed, state.reason = true,true,"Ready"
            return state
        end
        confirmation[stamp]=nil
        reason = reason or "Pickup changed. Reconfirm."
    end
    state.reason = reason or (state.ritual and "Confirm spot + 2 helpers" or "Confirm Ritual + spot + 2 helpers")
    return state
end
