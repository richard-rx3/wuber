-- SPDX-License-Identifier: GPL-3.0-only
-- Run from the repository root with Lua 5.1. No other players or group APIs.
local W={}
assert(loadfile("Wuber/Core/Registry.lua"))("Wuber",W)
local private=setmetatable({},{
    __tostring=function() error("formatted a secret") end,
    __index=function() error("inspected a secret") end,
})
local function unit(value)
    return function(who)
        assert(who=="player","read another player")
        return value
    end
end
local function class(who) assert(who=="player") return "Warlock","WARLOCK" end
local function knows(id) assert(id==698) return true end
local function shards(id) assert(id==6265) return 3 end
local env={
    ipairs=ipairs,pairs=pairs,table=table,type=type,tonumber=tonumber,tostring=tostring,
    math=math,pcall=pcall,select=select,string=string,
    issecretvalue=function(v) return rawequal(v,private) end,
    UnitClass=class,UnitIsDeadOrGhost=unit(false),UnitAffectingCombat=unit(false),UnitIsAFK=unit(false),
    InCombatLockdown=function() return nil end, IsPlayerSpell=knows, C_Item={GetItemCount=shards},
    GetRealZoneText=function() return "Tirisfal Glades" end,
    GetSubZoneText=function() return "Scarlet Monastery" end,
    C_Map={GetBestMapForUnit=unit(1420)},
}
for _,file in ipairs({"Theme/Tokens","RX3/Places","RX3/Travel","RX3/Studio","RX3/Local","RX3/Readiness"}) do
    local chunk=assert(loadfile("Wuber/"..file..".lua"))
    setfenv(chunk,env)("Wuber",W)
end
W.CheckModules()
local R,T=W.Readiness,W.Travel
local place=assert(T.Find("SM"))
local function confirm()
    local token=assert(R.Confirm(place))
    local result=R.Check(place,token)
    assert(result.ready and result.confirmed and result.eligible and result.shards==3)
    return token
end

local status=R.Check(place)
assert(status.eligible and not status.ready and not status.confirmed and status.ritual)
assert(not R.Check(place,true).ready and not R.Check(place,{}).ready)
assert(not R.Confirm("SM") and not R.Confirm({name=place.name}) and not R.Confirm(nil))
local changed=confirm()
assert(not R.Check(T.Find("Ratchet"),changed).ready)
assert(not R.Check(place,changed).ready)
for _,change in ipairs({
    {"GetRealZoneText",function() return "Tanaris" end},
    {"GetSubZoneText",function() return "Brill" end},
    {"C_Map",{GetBestMapForUnit=unit(1446)}},
}) do
    local t=confirm()
    local old=env[change[1]]
    env[change[1]]=change[2]
    local result=R.Check(place,t)
    assert(result.eligible and not result.ready and not result.confirmed)
    env[change[1]]=old
    assert(not R.Check(place,t).ready,"old confirmation survived an area change")
end

local function fails(key, replacement, expected)
    local token,old=confirm(),env[key]
    env[key]=replacement
    local result=R.Check(place,token)
    local blocked,reason=R.Confirm(place)
    assert(not blocked and reason==result.reason and reason:find(expected,1,true),result.reason)
    assert(not result.ready and not result.eligible and not result.confirmed)
    env[key]=old
    assert(not R.Check(place,token).ready,"recovered without a new click")
end
fails("UnitClass",function() return "Mage","MAGE" end,"Warlock")
fails("UnitClass",function() return private,private end,"Class")
fails("UnitClass",nil,"Class")
fails("UnitIsDeadOrGhost",unit(true),"Resurrect")
fails("UnitIsDeadOrGhost",unit(private),"Life")
fails("InCombatLockdown",function() return true end,"combat")
fails("UnitAffectingCombat",unit(true),"combat")
fails("UnitAffectingCombat",unit(private),"Combat")
fails("UnitIsAFK",unit(true),"AFK")
fails("C_Item",{GetItemCount=function() return 0 end},"Soul Shard")
fails("C_Item",{GetItemCount=function() return private end},"unavailable")
fails("C_Item",{GetItemCount=function() error("not readable") end},"unavailable")
fails("IsPlayerSpell",function() return false end,"not learned")
fails("IsPlayerSpell",function() return private end,"Spellbook")
env.IsPlayerSpell=nil
env.IsSpellKnown=knows
assert(R.Check(place,confirm()).ritual)
env.IsSpellKnown=nil
assert(R.Check(place).reason:find("Ritual") and not R.Check(place).ready)
assert(not R.Check(place,confirm()).ritual)
env.C_Map=nil
confirm()
fails("GetRealZoneText",function() return private end,"area")

assert(R.Estimate(0,1)==1 and R.Estimate(2,4)==12 and R.Estimate(9,10)==100)
assert(R.Describe(2,2)=="2 ahead · ~6 min")
for q=0,9 do
    for m=1,10 do assert(R.Estimate(q,m)==(q+1)*m) end
end
for _,bad in ipairs({-1,0.1,11,math.huge,0/0,private,"1",true,{}}) do
    assert(R.Estimate(bad,1)==nil and R.Estimate(0,bad)==nil)
end
assert(R.Estimate(10,1)==nil and R.Estimate(0,0)==nil)
assert(R.Describe(nil,nil)=="Wait unknown")
print("Readiness passed: player-only checks, pickup confirmation invalidation and all 100 queue/pace combinations.")
