-- SPDX-License-Identifier: GPL-3.0-only
-- From repo root: lua5.1 tests/local/discovery.lua
local function client()
    local W = {VERSION="4.7.0"}
    assert(loadfile("Wuber/Core/Registry.lua"))("Wuber", W)
    local pure = {ipairs=ipairs, table=table, math=math, type=type}
    for _, name in ipairs({"Places", "Discovery"}) do
        local chunk = assert(loadfile("Wuber/RX3/" .. name .. ".lua"))
        setfenv(chunk, pure)("Wuber", W)
    end
    W.CheckModules()
    return W.Discovery, W.Travel.places
end

local D, places = client()
local other, destinations = client()
assert(#places == 139)
local ids = {}
for i, p in ipairs(places) do
    local rows = D.List(p)
    local copy = other.List(destinations[i])
    assert(#rows == 4 and #copy == 4)
    for n, row in ipairs(rows) do
        assert(row.id == copy[n].id and not ids[row.id])
        ids[row.id] = true
        assert(row.busy == (n == 4) and row.service == "Summon")
        assert(row.name == ({"Ember", "Mist", "Cinder", "Ash"})[n])
    end
    assert(not D.Book(p, rows[4].id, 0))
    local ride = assert(D.Book(p, rows[1].id, 0))
    assert(ride.place == p and ride.state == "requested" and ride.started == 0)
    assert(D.Tick(20) and not D.Active())
    local recap = D.Recap()
    assert(recap == "Wuber RX3 4.7.0 / Simulation / " .. p.name .. " / Ember / complete")
    assert(#recap <= 96 and not recap:find("[%c|]"))
    D.Reset()
end

local p = places[1]
local rows = D.List(p)
local ok, decline, expire = rows[1].id, rows[2].id, rows[3].id
assert(not D.Current() and not D.Active() and not D.Recap())
assert(not D.Cancel() and not D.Tick(10))
assert(#D.List(nil) == 0 and #D.List(p.name) == 0)
assert(not D.Book({name=p.name}, ok, 0))
assert(not D.Book(destinations[1], ok, 0))
assert(not D.Book(places[2], ok, 0))
assert(not D.Book(p, nil, 0) and not D.Book(p, "wrong", 0))
assert(not D.Book(p, ok, nil))
for _, invalid in ipairs({-1, 0/0, math.huge, {}, "30"}) do
    assert(not D.Book(p, ok, invalid))
end
assert(not D.Current())

-- Display snapshots and stale clicks cannot overwrite the active booking.
rows[1].name = "untrusted"
local first = assert(D.Book(p, ok, 0.5))
first.driver.name, first.state = "untrusted", "complete"
assert(D.Active() and D.Current().state == "requested")
assert(D.Current().driver.name == "Ember" and not D.Recap():find("untrusted"))
assert(not D.Book(p, ok, 1) and not D.Book(p, decline, 1))
assert(not D.Tick(2.49) and not D.Tick(math.huge))
assert(D.Tick(2.5) and D.Current().state == "accepted")
assert(not D.Tick(2.5) and not D.Tick(0) and D.Current().state == "accepted")
assert(not D.Tick(5.49) and D.Tick(5.5) and D.Current().state == "ready")
assert(D.Active() and not D.Tick(8.49))
assert(D.Tick(8.5) and D.Current().state == "complete")
assert(not D.Active() and not D.Cancel() and not D.Tick(500))
assert(not other.Current() and not other.Recap())

assert(D.Book(p, decline, 10))
assert(not D.Tick(11.99) and D.Tick(12) and D.Current().state == "declined")
assert(not D.Active() and not D.Tick(21))
assert(D.Book(p, expire, 30))
assert(not D.Tick(41.99) and D.Tick(42) and D.Current().state == "expired")
assert(not D.Active() and not D.Tick(98))

for _, age in ipairs({0, 3, 6}) do
    assert(D.Book(p, ok, 100))
    D.Tick(100 + age)
    assert(D.Cancel().state == "cancelled" and not D.Active())
    assert(not D.Tick(110) and not D.Cancel())
    assert(D.Recap():find("cancelled"))
    assert(D.Book(p, ok, 120))
    D.Reset()
    assert(not D.Tick(160) and not D.Current() and not D.Active() and not D.Recap())
end
print("PASS simulated discovery, 139 routes, independent clients, one-click booking, outcomes and recaps")
