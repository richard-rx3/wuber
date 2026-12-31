-- SPDX-License-Identifier: GPL-3.0-only
-- Four repeatable scenarios per destination. The interface supplies elapsed
-- game time and owns the lifetime of this in-memory simulation.
local _, W = ...
local D = W.Module("RX3.Discovery", {"RX3.Places"})
W.Discovery = D

local places = {}
for i, place in ipairs(W.Travel.places) do places[place] = i end
local scenarios = {
    {name="Ember", steps={{2, "accepted"}, {5, "ready"}, {8, "complete"}}},
    {name="Mist", steps={{2, "declined"}}},
    {name="Cinder", steps={{12, "expired"}}},
    {name="Ash", busy=true},
}
local current

-- A selection from a previous route cannot book the new destination.
local function driver(index, scenario)
    return {id=index .. "-" .. scenario.name, name=scenario.name,
            service="Summon", busy=scenario.busy == true}
end

function D.List(place)
    local index = places[place]
    local rows = {}
    if index then
        for i, scenario in ipairs(scenarios) do rows[i] = driver(index, scenario) end
    end
    return rows
end

function D.Current()
    if not current then return nil end
    return {place=current.place, driver=driver(places[current.place], current.scenario),
            state=current.state, started=current.started}
end

function D.Active()
    return current ~= nil and current.nextStep ~= nil
end

local function validTime(now)
    return type(now) == "number" and now >= 0 and now < math.huge
end

function D.Book(place, id, now)
    if D.Active() then return nil, "Finish or cancel the current simulation first." end
    if not validTime(now) then return nil, "Simulation time is unavailable." end
    local index = places[place]
    if not index then return nil, "Choose a listed destination." end
    for _, scenario in ipairs(scenarios) do
        if driver(index, scenario).id == id then
            if scenario.busy then return nil, "This simulated driver is busy." end
            current = {place=place, scenario=scenario, state="requested", started=now, nextStep=1}
            return D.Current()
        end
    end
    return nil, "Choose a driver for this destination."
end

-- Catch up after a slow frame without replaying earlier stages or queuing callbacks.
function D.Tick(now)
    if not D.Active() or not validTime(now) then return false end
    local changed = false
    local steps = current.scenario.steps
    while current.nextStep do
        local step = steps[current.nextStep]
        if now - current.started < step[1] then break end
        current.state = step[2]
        current.nextStep = current.nextStep < #steps and current.nextStep + 1 or nil
        changed = true
    end
    return changed
end

function D.Cancel()
    if not D.Active() then return nil end
    current.state, current.nextStep = "cancelled", nil
    return D.Current()
end

function D.Reset()
    current = nil
end

function D.Recap()
    if not current then return nil end
    return table.concat({"Wuber RX3 " .. W.VERSION, "Simulation", current.place.name,
                         current.scenario.name, current.state}, " / ")
end
