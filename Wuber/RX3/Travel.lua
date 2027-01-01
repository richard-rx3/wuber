-- SPDX-License-Identifier: GPL-3.0-only
-- Wuber RX3 4.5.0. Local destination search, flight estimates and a private map preview.
-- The game's own map pin is set or cleared only by the player's click.
-- No map hooks, history, coordinates in saved variables or player identifiers.
local _, W = ...
W.Module("RX3.Travel", {"RX3.Places", "Theme.Tokens"})
local T = W.Travel
local places = T.places
local byName, aliases, labels, region, nearby, exactDoor, ids = {}, {}, {}, {}, {}, {}, {}

-- A missing, restricted or unpopulated API leaves the static catalogue usable.
local function read(fn, ...)
    if type(fn) ~= "function" then return end
    local ok, a, b = pcall(fn, ...)
    if ok then return a, b end
end

local function cleanName(s)
    if type(s) ~= "string" then return "" end
    s = s:sub(1, 96):gsub("’", ""):gsub("['`]", "")
    s = (read(strlower, s) or s:lower()):gsub("[^%w\128-\255]+", " ")
    return (s:gsub("^ +", ""):gsub(" +$", ""))
end

local function index(p, text)
    local n = cleanName(text)
    if n == "" then return end
    local known = aliases[n]
    if known == nil then aliases[n] = p elseif known ~= p then aliases[n] = false end
    labels[p][#labels[p] + 1] = n
end

for id,p in ipairs(places) do
    ids[p], labels[p] = id, {}
    byName[cleanName(p.name)] = p
    index(p, p.name)
    for alias in p.aliases:gmatch("[^;]+") do index(p, alias) end
    if p.mapID then
        if p.kind == "city" or p.kind == "zone" then
            region[p.mapID] = p
        else
            nearby[p.mapID] = nearby[p.mapID] or {}
            table.insert(nearby[p.mapID], p)
        end
    end
end
region[1450], region[2665] = byName.nighthaven, byName["zephras isle"]
for mapID,list in pairs(T.doors) do
    for _,door in ipairs(list) do
        local p = places[door[1]]
        if p.mapID == mapID and p.x == door[2] and p.y == door[3] then exactDoor[p] = true end
    end
end

-- Index translated client names for local searches. Fixed place IDs stay language-independent.
local localized
local function addLocalized()
    if localized or not C_Map then return end
    localized = true
    local locale = read(GetLocale) or "enUS"
    if locale == "enUS" or locale == "enGB" then return end
    for _,p in ipairs(places) do
        if region[p.mapID] == p then
            local info = read(C_Map.GetMapInfo, p.mapID)
            if type(info) == "table" then index(p, info.name) end
        end
        for id in p.areas:gmatch("%d+") do index(p, read(C_Map.GetAreaInfo, tonumber(id))) end
    end
end

function T.Find(name)
    if type(name) == "table" then return ids[name] and name or nil end
    local key = cleanName(name)
    if byName[key] then return byName[key] end
    read(addLocalized)
    return aliases[key] or nil  -- ambiguous short names must be selected from the results
end

function T.Search(query)
    read(addLocalized)
    local key, buckets = cleanName(query), {{}, {}, {}, {}}
    for _,p in ipairs(places) do
        local match = key == "" and 1 or nil
        if not match then
            for i,v in ipairs(labels[p]) do
                local offset = v:find(key, 1, true)
                if offset then
                    local weight = v == key and (i == 1 and 1 or 2) or offset == 1 and 3 or 4
                    match = math.min(match or weight, weight)
                end
            end
        end
        if match then table.insert(buckets[match], p) end
    end
    local out = {}
    for _,b in ipairs(buckets) do
        table.sort(b, function(a, z) return a.name < z.name end)
        for _,p in ipairs(b) do out[#out+1] = p end
    end
    return out
end

local function vector(pos)
    if pos.GetXY then return pos:GetXY() end
    return pos.x, pos.y
end

local function position()
    if not C_Map then return end
    local m = read(C_Map.GetBestMapForUnit, "player")
    if type(m) ~= "number" then return end
    local pos = read(C_Map.GetPlayerMapPosition, m, "player")
    local x, y = read(vector, pos)
    if type(x) == "number" and type(y) == "number" and x >= 0 and x <= 1 and y >= 0 and y <= 1 then
        return m, x, y
    end
    return m
end

local function current()
    if GetInstanceInfo then
        local ok, _, _, _, _, _, _, _, id = pcall(GetInstanceInfo)
        if ok and T.instances[id] then return T.Find(T.instances[id]) end
    end
    local m, x, y = position()
    if x then
        -- Check entrances at their actual radii before falling back to the town or city.
        local best, distance
        for _,d in ipairs(T.doors[m] or {}) do
            local dx, dy = (x - d[2]) * d[4], (y - d[3]) * d[4] * 2/3
            local yards = math.sqrt(dx*dx + dy*dy)
            if yards <= d[5] and (not distance or yards < distance) then
                best, distance = places[d[1]], yards
            end
        end
        if best then return best end
        for _,p in ipairs(nearby[m] or {}) do
            if not exactDoor[p] then
                local dx, dy = x - p.x, y - p.y
                local delta = dx*dx + dy*dy
                if delta <= 0.08^2 and (not distance or delta < distance) then
                    best, distance = p, delta
                end
            end
        end
        if best then return best end
    end
    local subzone = T.Find(read(GetSubZoneText))
    if subzone and (not m or m == subzone.mapID) then return subzone end
    return region[m] or T.Find(read(GetRealZoneText)) or T.Find(read(GetZoneText))
end

function T.Here() return (read(current)) end

-- Approximate transit time over the static flight graph, from one hub to another.
-- Assume connected flight paths are learned. Waiting time at each crossing is estimated.
local function route(from, to, side)
    local dist, used, crossing = {}, {}, {}
    for id,node in pairs(T.nodes) do
        if node[1] == ids[from] and node[2]:find(side,1,true) then dist[id] = 0 end
    end
    local function visit(a, b, seconds, kind)
        local node = T.nodes[b]
        if not node or not node[2]:find(side,1,true) then return end
        local d = dist[a] + seconds
        if not dist[b] or dist[b] > d then dist[b], crossing[b] = d, kind or crossing[a] end
    end
    while true do
        local a
        for id,d in pairs(dist) do
            if not used[id] and (not a or d < dist[a] or (d == dist[a] and id < a)) then a = id end
        end
        if not a then return end
        if T.nodes[a][1] == ids[to] then return dist[a] + 3, crossing[a] or "Flight" end
        used[a] = true
        local legs = T.legs[a] or {}
        for i=1,#legs,2 do visit(a, legs[i], legs[i+1]) end
        for _,b in ipairs(T.boats) do
            if b[3] == side then
                if b[1] == a then visit(a, b[2], 243, b[4]) end
                if b[2] == a then visit(a, b[1], 243, b[4]) end
            end
        end
    end
end

local function estimate(p)
    local from = T.Here()
    if not p or from == p or read(IsInInstance) then return end
    local faction = read(UnitFactionGroup,"player")
    local side = faction == "Horde" and "H" or faction == "Alliance" and "A" or nil
    if not side or (p.side and p.side ~= side) then return end
    if from then
        local seconds, mode = route(from, p, side)
        if seconds then return seconds, mode end
    end
    -- Approximate off-network travel only with known positions on one continent.
    if not C_Map or not p.mapID or p.kind == "zone" then return end
    local m, x, y = position()
    if not x then return end
    local c1, a = C_Map.GetWorldPosFromMapPos(m, CreateVector2D(x,y))
    local c2, b = C_Map.GetWorldPosFromMapPos(p.mapID, CreateVector2D(p.x,p.y))
    if not c1 or c1 ~= c2 or c1 == 2991 then return end
    local ax, ay = vector(a)
    local bx, by = vector(b)
    local yards = math.sqrt((ax-bx)^2 + (ay-by)^2)
    if yards >= 400 and yards < 40000 then
        return math.floor(60 + yards*1.35/30 + .5), "Travel"
    end
end

function T.Estimate(place)
    local seconds, mode = read(estimate, T.Find(place))
    if seconds then return seconds, mode end
    return nil
end

function T.Describe(place)
    local p = T.Find(place)
    if not p then return "Choose a destination", "Search by name or abbreviation." end
    local detail = p.side == "A" and "Alliance" or p.side == "H" and "Horde" or "Both factions"
    if not p.mapID then return "Tidegear Coast", "Map coordinates unavailable." end
    local label = p.kind == "city" and p.name or p.zone or p.name
    local coords = string.format("%s  /  %.1f, %.1f", label, p.x*100, p.y*100)
    if p.kind == "zone" or p.kind == "city" then coords = label .. "  /  Map center" end
    local seconds, mode = T.Estimate(p)
    if seconds then
        detail = ("%s  /  ~%d min %s"):format(detail, math.max(1, math.floor(seconds/60+.5)), mode:lower())
    elseif p.kind == "dungeon" then
        detail = "Dungeon or raid entrance"
    elseif p.kind == "zone" then
        detail = "Whole zone. Choose a town for a closer point."
    end
    return coords, detail
end

-- The map page reads the game's own map art. It never touches Blizzard's map frames.
local function art(id)
    local layer = C_Map.GetMapArtLayers(id)[1]
    local w,h,tw,th = layer.layerWidth, layer.layerHeight, layer.tileWidth, layer.tileHeight
    if not (w > 0 and h > 0 and tw > 0 and th > 0) then return end
    local cols, rows = math.ceil(w/tw), math.ceil(h/th)
    if cols*rows < 1 or cols*rows > 64 then return end
    local files = C_Map.GetMapArtLayerTextures(id,1)
    for i=1,cols*rows do
        if type(files[i]) ~= "number" or files[i] <= 0 then return end
    end
    return {w=w,h=h,tw=tw,th=th,cols=cols,rows=rows,files=files}
end

-- T.map is what the map page shows: a place and the art of its zone.
-- Returns true if that closed the page, so a caller that isn't about to draw can.
function T.ClearPin()
    T.map=nil
    local U=W.UI
    if not (U and U.sheet=="Map") then return false end
    U.sheet=nil
    return true
end
function T.Pin(place)
    local p = T.Find(place)
    if not p or not p.mapID then return false,"No reliable map point for this destination." end
    if read(InCombatLockdown) then return false,"Open the preview after combat." end
    local data = read(art,p.mapID)
    if not data then return false,"Map art unavailable. Use the destination details." end
    T.map={place=p,art=data}
    return true
end

---------------------------------------------------------------------------
-- The game's own map pin. WoW draws it on the world map and the minimap, and
-- guides you to it with a marker in the world. There is one pin per character.
---------------------------------------------------------------------------
local function userPin()
    local wp = C_Map.GetUserWaypoint()
    if not wp then return end
    local x, y = vector(wp.position)
    return wp.uiMapID + 0, x + 0, y + 0
end
-- "here" if WoW's pin is on this place, "other" if it is somewhere else, or nil.
function T.Pinned(place)
    local p = T.Find(place)
    if not (p and p.mapID and C_Map) then return end
    local m, x, y = nil, nil, nil
    local ok = pcall(function() m, x, y = userPin() end)
    if not ok or not m then return end
    local same = read(function() return m == p.mapID and math.abs(x-p.x) < .002 and math.abs(y-p.y) < .002 end)
    return same and "here" or "other"
end
function T.CanNavigate(place)
    local p = T.Find(place)
    if not (p and p.mapID and C_Map and type(C_Map.SetUserWaypoint) == "function" and CreateVector2D) then return false end
    return type(C_Map.CanSetUserWaypointOnMap) ~= "function" or read(C_Map.CanSetUserWaypointOnMap, p.mapID) == true
end
local function follow(on)
    if C_SuperTrack and type(C_SuperTrack.SetSuperTrackedUserWaypoint) == "function" then
        return (pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, on))
    end
    return false
end
-- Returns true once the game confirms its pin is there, and whether it guides you to it.
function T.Navigate(place)
    local p = T.Find(place)
    if not T.CanNavigate(p) then return false, "WoW doesn’t allow a pin on this map." end
    pcall(C_Map.SetUserWaypoint, {uiMapID=p.mapID, position=CreateVector2D(p.x,p.y)})
    if T.Pinned(p) ~= "here" then return false, "WoW didn’t place the pin. Try again in a moment." end
    return true, follow(true)
end
-- Clears the pin only while it is still this place's. A pin you set yourself is yours.
function T.Unpin(place)
    if T.Pinned(place) ~= "here" or type(C_Map.ClearUserWaypoint) ~= "function" then return false end
    follow(false)
    pcall(C_Map.ClearUserWaypoint)
    return T.Pinned(place) ~= "here"
end
-- With WoW's controller screens on, a map opened by an addon gets addons blocked.
function T.Gamepad()
    local pad = Enum and Enum.InputDeviceInterfaceType and Enum.InputDeviceInterfaceType.Gamepad
    local style = C_InputInterfaceStyle and read(C_InputInterfaceStyle.GetCurrentStyle)
    return pad ~= nil and style == pad
end
-- Only the game's safe opener, never its map frame, and never in a fight.
function T.OpenMap(place)
    local p = T.Find(place)
    if not (p and p.mapID) then return false, "No reliable map point for this destination." end
    if read(InCombatLockdown) then return false, "Leave combat first, then open the map." end
    if T.Gamepad() then return false, "Open WoW’s map with your controller. Your pin is on it." end
    local open = C_Map and C_Map.OpenWorldMap
    return type(open) == "function" and pcall(open, p.mapID) or false, "Press M to open WoW’s map."
end
-- Where you stand on a map, 0 to 1, or nil if you aren't on it.
function T.You(mapID)
    local pos = C_Map and read(C_Map.GetPlayerMapPosition, mapID, "player")
    local x, y = read(vector, pos)
    if read(function() return x > 0 and x < 1 and y > 0 and y < 1 end) then return x, y end
end
-- Straight-line yards to a place on your continent, or nil.
function T.Yards(place)
    local p = T.Find(place)
    if not (p and p.mapID and C_Map and CreateVector2D) then return end
    return (read(function()
        local m, x, y = position()
        if not x then return end
        local c1, a = C_Map.GetWorldPosFromMapPos(m, CreateVector2D(x,y))
        local c2, b = C_Map.GetWorldPosFromMapPos(p.mapID, CreateVector2D(p.x,p.y))
        if not c1 or c1 ~= c2 then return end
        local ax, ay = vector(a)
        local bx, by = vector(b)
        return math.floor(math.sqrt((ax-bx)^2 + (ay-by)^2) + .5)
    end))
end
