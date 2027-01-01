-- SPDX-License-Identifier: GPL-3.0-only
-- From repo root: lua5.1 tests/local/travel.lua
local path = arg[0]
arg[0] = "tests/run.lua"
local H = dofile("tests/harness.lua")
dofile("tests/local/helpers.lua")(H)
arg[0] = path
H.memFiles[H.ADDONS.Wuber .. "/Wuber.toc"] =
    "## Interface: 16001\nCore\\Registry.lua\nTheme\\Tokens.lua\nRX3\\Places.lua\nRX3\\Travel.lua\n"
local w = H.NewWorld()
local c = w:addClient("Local Rider", {class="ROGUE", faction="Alliance", spot="Ratchet"})
local T = c.W.Travel
local function clean()
    assert(#w.errors == 0, table.concat(w.errors,"\n"))
    assert(#w.violations == 0, table.concat(w.violations,"\n"))
    assert(#w.addonLog == 0 and #w.whispers == 0 and #w.invites == 0)
    assert(w.casts == 0 and (w.tradeOpens or 0) == 0)
    for asset in pairs(w.missingFiles) do error("Missing asset " .. asset) end
end
clean()
assert(#T.places == 139 and #T.Search("") == 139)
assert(T.Find("Kharanos")==T.places[139] and T.Find("Kharanos")~=T.Find("Dun Morogh"))
assert(T.places[1].name == "Undercity" and T.places[138].name == "Hyjal Summit")
assert(T.Find("LHC").name == "Light's Hope Chapel")
assert(T.Find("SW").name == "Stormwind")
assert(T.Find("ePl").name == "Eastern Plaguelands")
assert(T.Find("DM") == nil and #T.Search("DM") == 2)
assert(T.Search("barrow")[1].name == "The Barrow Deeps")
assert(#T.Search("x.*[unknown]") == 0)
assert(not T.Find("unknown") and not T.Pin("unknown"))
local count, legs = 0, 0
for _,p in ipairs(T.places) do
    assert(T.Find(p.name) == p and T.Search(p.name)[1] == p)
    if p.mapID then
        count = count + 1
        assert(p.x >= 0 and p.x <= 1 and p.y >= 0 and p.y <= 1)
    end
    local a,b = T.Describe(p)
    assert(#a > 0 and #b > 0 and #a < 60 and #b < 60)
end
assert(count == 138)
for from, list in pairs(T.legs) do
    assert(T.nodes[from])
    for i=1,#list,2 do
        assert(T.nodes[list[i]] and list[i+1] > 0)
        legs = legs+1
    end
end
assert(legs == 286)
assert(T.Here().name=="Ratchet")
local seconds,mode = T.Estimate("bb")
assert(seconds > 240 and mode=="Boat")
local function checkAt(id, x, y, expected)
    w:placePlayer(c.player, {mapID=id, x=x, y=y, zone="Test Zone"})
    assert(T.Here().name == expected, T.Here().name)
end
checkAt(1454,0.526,0.49,"Ragefire Chasm")
checkAt(1454,0.5,0.7,"Orgrimmar")
checkAt(1423,0.416,0.165,"Stratholme")
checkAt(1420,0.632,0.675,"Ruins of Lordaeron")
checkAt(1445,0.754,0.139,"Alcaz Prison")
checkAt(1453,0.5,0.5,"Stormwind")
seconds,mode = T.Estimate("if")
assert(seconds > 0 and mode=="Flight")
local ok,msg = T.Pin("org")
assert(ok,msg)
assert(T.Pin("sw"))
assert(T.Pin("sw"))
T.ClearPin()
assert(not T.Pin("Tidegear Coast"))
c.player.combat = true
assert(not T.Pin("if"))
c.player.combat = false
local cm = c.env.C_Map
local textures = cm.GetMapArtLayerTextures
cm.GetMapArtLayerTextures = nil
assert(not T.Pin("sw"))
assert(T.Describe("sw") == "Stormwind  /  Map center")
cm.GetMapArtLayerTextures = textures
cm.GetMapArtLayers = function() error("unavailable") end
assert(not T.Pin("sw"))
w:advance(2)
clean()
print("PASS  RX3 local travel. 139 destinations, 286 flight legs, entrances, aliases, preview, fallbacks, no traffic.")
