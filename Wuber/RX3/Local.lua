-- SPDX-License-Identifier: GPL-3.0-only
-- 4.7.0. Private state, local trip journal and read-only bag totals.
local _, W = ...
W.Module("RX3.Local", {"RX3.Travel", "RX3.Studio"})
W.VERSION = "4.7.0"
local S = W.Studio
local function safe(v)
    if type(issecretvalue) == "function" and issecretvalue(v) then return end
    return v
end
W.Plain = safe
local function whole(n, lo, hi)
    if type(n)=="number" and n>=lo and n<=hi and n==math.floor(n) then return n end
end
W.kinds = {summon="Summon", water="Water", food="Food"}
local function cleanRow(v)
    if type(v) ~= "table" then return end
    local p = type(v.place)=="string" and W.Travel.Find(v.place)
    if p and p.name==v.place and W.kinds[v.kind] and (v.role=="Ride" or v.role=="Drive")
        and whole(v.copper,0,999999999) and whole(v.at,0,9999999999) then
        return {place=p.name, kind=v.kind, role=v.role, copper=v.copper, at=v.at}
    end
end
local function copySlots(src)
    local t = {}
    if type(src)=="table" then
        for i=1,12 do
            local slot = src[i]
            if type(slot)=="table" then
                local d = S.Normalize(slot.value)
                if d then t[i]={value=d} end
            end
        end
    end
    return t
end
function W.InitLocal()
    -- Old beta data is left in place for rollback. Never start a driver or import
    -- opt-ins, pending requests, history, role flags, names or communication state.
    if type(WuberDB) ~= "table" then WuberDB={} end
    local previous = WuberDB.rx3Local
    local upgrade = previous==nil
    local old = previous
    if type(old) ~= "table" or old.schema ~= 1 then old={} end
    local db = {
        schema=1, scale=(old.scale==.8 or old.scale==.9 or old.scale==1.1 or old.scale==1.2) and old.scale or 1,
        icon=old.icon==true, keep=old.keep==true, intro=old.intro==true,
        -- Phone or Window. Nothing here means the first use, which asks once.
        layout=(old.layout=="phone" or old.layout=="window") and old.layout or nil,
        dnd=old.dnd==true, quiet=old.quiet==true, imp=old.imp~=false,
        theme=S.Normalize(old.theme) or S.Preset(1), slots=copySlots(old.slots), favourites={}, history={},
    }
    -- Switch only the untouched 4.5.2 default to Classic, once. The RX3
    -- preset stays available in Studio and custom themes remain selected.
    local d=db.theme
    if old.phoneVersion==nil and d.accent=="A6FF00" and d.base=="080C0B"
        and d.variant=="full" and d.art=="none" and d.corner==14 and d.glass==15 and d.dim==48 and d.glow==55 then
        d.accent,d.base="A974F5","0B0B16"
    end
    db.phoneVersion=1
    -- Migrate only appearance into numbered slots. Personal profile names are omitted.
    if upgrade then
        local legacy=WuberDB.rx3Studio
        local src=type(legacy)=="table" and legacy.profiles
        if type(src)=="table" then
            local keys={}
            for key in pairs(src) do
                if type(key)=="string" and #key<=24 then keys[#keys+1]=key end
                if #keys>=12 then break end
            end
            table.sort(keys)
            for i,key in ipairs(keys) do
                local d=S.Normalize(src[key])
                if d then
                    if d.art=="local" then d.art="none" end
                    db.slots[i]={value=d}
                end
            end
        end
        if WuberDB.reduceMotion==true then db.theme.motion="off" end
        local n=WuberDB.scale
        if type(n)=="number" and n>0 and n<3 then
            db.scale=math.max(8,math.min(12,math.floor(n*10+.5)))/10
        end
    end
    if type(old.favourites)=="table" then
        for _,p in ipairs(W.Travel.places) do
            if old.favourites[p.name]==true then db.favourites[p.name]=true end
        end
    end
    if db.keep and type(old.history)=="table" then
        for i=1,25 do
            local r = cleanRow(old.history[i])
            if r then db.history[#db.history+1]=r end
        end
    end
    WuberDB.rx3Local, W.db = db, db
    W.journal, W.palette = db.keep and db.history or {}, S.Palette(db.theme)
end

function W.HistoryPreference(on)
    W.db.keep = on == true
    W.db.history = on and W.journal or {}
end
function W.ForgetTrips()
    W.journal = {}
    W.HistoryPreference(W.db.keep)
end
function W.Amount(text)
    if type(text) ~= "string" or #text>10 then return end
    local g, f = text:match("^(%d+)%.(%d+)$")
    if not g then g, f = text:match("^(%d+)$"), "" end
    if g and #g<=5 and #f<=4 then return tonumber(g)*10000+tonumber((f.."0000"):sub(1,4)) end
end
function W.Gold(n)
    return ("%dg %02ds %02dc"):format(math.floor(n/10000),math.floor(n/100)%100,n%100)
end
function W.Record(dest,kind,role,text)
    local now = type(GetServerTime)=="function" and GetServerTime() or time()
    local entry=cleanRow({place=dest,kind=kind,role=role,at=now,copper=W.Amount(text)})
    if not entry then return nil,"Enter 0 to 99999 gold, with up to four decimal places." end
    local a = W.journal
    table.insert(a,1,entry)
    if #a>25 then table.remove(a) end
    return true
end
-- The same read-only food, water and Soul Shard IDs as 4.3.0.
local items = {
    water={5350,2288,2136,3772,8077,8078,8079},
    food={5349,1113,1114,1487,8075,8076,22895},
    shard={6265},
}
function W.Stock(kind)
    local fn = C_Item and C_Item.GetItemCount or GetItemCount
    if type(fn)~="function" then return end
    local total = 0
    for _,id in ipairs(items[kind]) do
        local ok, n=pcall(fn,id)
        if not ok or not whole(safe(n),0,999999) then return end
        total=total+n
    end
    return total
end
-- Keep optional Baganator corner marks via its own widget API.
function W.RegisterMarks()
    local api=Baganator and Baganator.API
    if not (api and type(api.RegisterCornerWidget)=="function") or W.marks then return end
    local ids={}
    for _,group in pairs(items) do for _,id in ipairs(group) do ids[id]=true end end
    local function wants(_,details)
        if type(details)~="table" then return false end
        local id=safe(details.itemID)
        return id and ids[id] or false
    end
    local function mark(button)
        local t=button:CreateTexture(nil,"OVERLAY")
        t:SetTexture("Interface\\AddOns\\Wuber\\Media\\icon")
        t:SetSize(14,14)
        return t
    end
    W.marks=pcall(api.RegisterCornerWidget,"Wuber","wuber_mark",wants,mark,{corner="top_right",priority=99},true)
end
