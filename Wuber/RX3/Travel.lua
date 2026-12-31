-- SPDX-License-Identifier: GPL-3.0-only
-- Wuber RX3 4.4.0. Local destination search, flight estimates and a private map preview.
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

-- The optional preview has its own canvas. It never touches Blizzard's map frames.
local preview, pinned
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

function T.ClearPin()
    if preview then preview:Hide() end
    pinned = nil
end

local function buildMap()
    local f = CreateFrame("Frame",nil,UIParent)
    f:Hide()
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:SetSize(460,390)
    f:SetPoint("CENTER")
    f:SetClampedToScreen(true)
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) self:StartMoving() end)
    f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    f:SetScript("OnHide",function(self) self:StopMovingOrSizing(); pinned = nil end)
    local panel = f:CreateTexture(nil,"BACKGROUND")
    panel:SetAllPoints()
    panel:SetColorTexture(.035,.064,.078,1)
    local function label(y,font)
        local s = f:CreateFontString(nil,"OVERLAY",font)
        s:SetPoint("TOPLEFT",16,-y)
        s:SetJustifyH("LEFT")
        return s
    end
    f.heading = label(15,W.Theme.heading)
    f.details = label(330,W.Theme.detail)
    f.caption = label(353,W.Theme.caption)
    local close = CreateFrame("Button",nil,f)
    close:SetSize(64,30)
    close:SetPoint("TOPRIGHT",-9,-9)
    W.Theme.MapClose(close)
    close:SetText("Close")
    close:SetScript("OnClick",T.ClearPin)
    f.tiles = {}
    for i=1,2 do
        local marker = f:CreateTexture(nil,"OVERLAY",nil,i+1)
        marker:SetTexture("Interface\\AddOns\\Wuber\\Media\\pin")
        marker:SetTexCoord(.17,.83,.06,.93)
        if i == 1 then
            marker:SetSize(19,24)
            marker:SetVertexColor(.05,.08,.07)
            f.shadow = marker
        else
            marker:SetSize(16,20)
            f.pin = marker
        end
    end
    return f
end

local function draw(p,data)
    preview = preview or buildMap()
    local f = preview
    local scale = math.min(1, (UIParent:GetWidth()-20)/460, (UIParent:GetHeight()-20)/390)
    f:SetScale(math.max(.35,scale))
    local k = math.min(428/data.w, 276/data.h)
    local dx,dy = (460 - data.w*k)/2, 46 + (276-data.h*k)/2
    local count = data.cols*data.rows
    for i=1,count do
        local t = f.tiles[i] or f:CreateTexture(nil,"ARTWORK")
        f.tiles[i] = t
        local x,y = (i-1)%data.cols*data.tw, math.floor((i-1)/data.cols)*data.th
        local w,h = math.min(data.tw,data.w-x), math.min(data.th,data.h-y)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT",f,"TOPLEFT", dx+k*x, -dy-k*y)
        t:SetSize(k*w,k*h)
        t:SetTexCoord(0,w/data.tw,0,h/data.th)
        if t:SetTexture(data.files[i]) == false then return false end
        t:Show()
    end
    for i=count+1,#f.tiles do f.tiles[i]:Hide() end
    local r,g,b = .72,1,.22
    if W.Colors then r,g,b = W.Colors() end
    f.heading:SetText(p.name)
    f.heading:SetTextColor(r,g,b)
    f.pin:SetVertexColor(r,g,b)
    f.pin:ClearAllPoints()
    f.pin:SetPoint("BOTTOM",f,"TOPLEFT",dx+k*data.w*p.x,-dy-k*data.h*p.y)
    f.shadow:SetPoint("CENTER",f.pin,"CENTER")
    local info,detail = T.Describe(p)
    f.details:SetText(info)
    f.caption:SetText(detail .. "   /   Approximate")
    f:Show()
    pinned = p
    return true
end

function T.Pin(place)
    local p = T.Find(place)
    local closing = p and p == pinned
    T.ClearPin()
    if closing then return true,"Map preview closed." end
    if not p or not p.mapID then return false,"No reliable map point for this destination." end
    if read(InCombatLockdown) then return false,"Open the preview after combat." end
    local data = read(art,p.mapID)
    if data and read(draw,p,data) then return true,"Map preview open." end
    T.ClearPin()
    return false,"Map art unavailable. Use the destination details."
end
