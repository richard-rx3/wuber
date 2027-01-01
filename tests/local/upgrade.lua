-- SPDX-License-Identifier: GPL-3.0-only
-- Simulate the upgrade, a reload, old opt-ins, malformed data and the local privacy controls.
local path=arg[0]
arg[0]="tests/run.lua"
local H=dofile("tests/harness.lua")
dofile("tests/local/helpers.lua")(H)
arg[0]=path
local w=H.NewWorld()
local theme={accent="AC79F5",base="0B0B16",variant="full",art="local",dim=65,motion="low",corner=14,glass=15,glow=55}
local old={advertOnline=true,autoReply=true,vig=true,groupShare=true,scale=0.81,reduceMotion=true,
    drive={on=true,autoInvite=true,autoTrade=true,autoPublic=true,autoPause=false,queue={{name="Example Rider"}}},
    vigProofs={["Example Rider"]="old"},mentioned={["Other Player"]=12},rx3Studio={profiles={["Personal label"]=theme}}}
local c=w:addClient("Example Rider",{savedAfterFiles=true,saved={Wuber=old},class="WARLOCK"})
local function clean()
    assert(#w.violations==0,table.concat(w.violations,"\n"))
    assert(#w.errors==0,table.concat(w.errors,"\n"))
    assert(#w.addonLog==0 and #w.invites==0 and #w.whispers==0 and #w.macros==0)
    assert(#w.blocked==0 and w.casts==0 and w.trades==0 and (w.tradeOpens or 0)==0)
    assert(not next(c.prefixes) and not next(c.chatFilters) and not c.chatBox)
    for asset in pairs(w.missingFiles) do error("Missing asset "..asset) end
end
local function reload()
    c=w:reload(c,{savedAfterFiles=true,simple=true})
    clean()
    return c.W
end
local function click(id)
    local item=assert(c.W.UI.controls[id],id)
    assert(c:clickOn(item)==item,id)
    clean()
end
local W=c.W
clean()
assert(W.VERSION=="4.7.0" and #W.CheckModules()==0)
assert(W.db==c.env.WuberDB.rx3Local and not W.db.drive and not W.db.vig and not W.db.autoInvite)
assert(W.db.scale==.8 and W.ReduceMotion())
assert(W.db.slots[1].value.accent==theme.accent and W.db.slots[1].value.art=="none")
assert(W.db.slots[1].name==nil and old.rx3Studio.profiles["Personal label"].art=="local")
assert(not W.db.icon and not W.db.keep and not W.Discovery.Current() and not W.UI.Visible())
assert(#c.gameBindings==1 and c:setGameKey("F9","WUBER_TOGGLE"))
c:pressKey("F9")
assert(W.UI.Visible())
c:pressKey("F9")
assert(not W.UI.Visible())
w:addBot("Other Player",{spot="Ratchet"})
w:advance(65)
w:chatFrom("Other Player","Anyone using Wuber?","SAY")
w:advance(40)
assert(W.Record("Ratchet","water","Ride","0.0123") and W.journal[1].copper==123)
assert(#W.db.history==0 and #W.journal==1)
for _,bad in ipairs({"-1","0.00001","1.3g","100000","0x10","1e2","NaN","" }) do assert(not W.Record("Ratchet","water","Ride",bad)) end
W=reload()
assert(#W.journal==0 and not W.UI.Visible())
W.HistoryPreference(true)
for i=1,29 do assert(W.Record("Ratchet","summon","Drive",tostring(i))) end
assert(#W.db.history==25 and W.journal[25].copper==50000)
W.db.autoTrade=true
W.db.history[2].name="Never save"
W.db.history[3].place="Corrupt"
W.db.favourites.Ratchet=true
W.db.favourites["Unknown location"]=true
W=reload()
assert(#W.journal==24 and W.journal[1].copper==290000)
assert(not W.db.autoTrade and not W.journal[2].name and W.db.favourites.Ratchet and not W.db.favourites["Unknown location"])
c:slash("/wuber privacy")
click("exportTrips")
local csv=W.UI.controls.csv:GetText()
assert(csv:find("Ratchet",1,true) and csv:find("290000",1,true) and not csv:find("Example",1,true))
click("legacy")
click("eraseNow")
assert(c.env.WuberDB.mentioned)
click("cancel")
click("legacy")
c:type(W.UI.controls.erase,"ERASE",false)
click("eraseNow")
assert(not c.env.WuberDB.mentioned and not c.env.WuberDB.drive and W.db.keep and #W.journal==24)
click("back")
click("retain")
assert(#W.journal==24 and #W.db.history==0)
W=reload()
assert(#W.journal==0 and not W.db.keep and not c.env.WuberDB.mentioned)
for _,entry in ipairs({{"pickup","offers"},{"flight","flight"},{"practice","offers"}}) do
    c:slash("/wuber "..entry[1])
    assert(W.Practice.IsShown() and c.env.WuberPractice.stage==entry[2])
    assert(not W.UI.Visible() and not W.Services.Route())
end
W=reload()
assert(not W.Practice.IsShown() and not W.UI.Visible())
-- An untouched 4.5.2 neon theme migrates once. Motion, manually selected
-- themes, favourites and named slot values survive reloads independently.
local oldNeon=W.Studio.Preset(2)
assert(oldNeon.accent=="A6FF00")
oldNeon.motion="off"
W.db.phoneVersion,W.db.theme=nil,oldNeon
W=reload()
assert(W.db.theme.accent=="A974F5" and W.ReduceMotion() and W.db.favourites.Ratchet)
assert(W.db.slots[1].value.accent==theme.accent)
W.db.theme=W.Studio.Preset(2)
W=reload()
assert(W.db.theme.accent=="A6FF00")
W.db.phoneVersion,W.db.theme=nil,W.Studio.Preset(3)
W=reload()
assert(W.db.theme.accent==W.Studio.Preset(3).accent)
w:advance(60)
clean()
print("PASS upgrade, keyboard, isolation, 25-entry cap, opt-out, export, confirmed purge and reload")
