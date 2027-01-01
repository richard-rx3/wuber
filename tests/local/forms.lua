-- SPDX-License-Identifier: GPL-3.0-only
-- The map, Add trip, Simulated drivers, Test together, Whispers and the lesson.
-- Every move there plays, comes to rest, and is skipped with Motion off or Quiet mode.
local path=arg[0]
arg[0]="tests/run.lua"
local H=dofile("tests/harness.lua")
dofile("tests/local/helpers.lua")(H)
arg[0]=path
local _,open=dofile("tests/local/film_scenes.lua")(H)
local OFFER="Summons to Scarlet Monastery, whisper me"
local function look(c)
    local out={}
    local function walk(frame,alpha)
        if not frame:IsVisible() then return end
        alpha=alpha*frame:GetAlpha()
        for _,g in ipairs({frame:GetRegions()}) do
            if g:IsVisible() and alpha*g:GetAlpha()>.004 then
                local ok,q=pcall(H.rect,g)
                if ok and q then
                    local r,k,b=g:GetVertexColor()
                    out[#out+1]=("%.2f %.2f %.2f %.2f %.3f %.3f %.2f"):format(q.l,q.b,q.w,q.h,alpha*g:GetAlpha(),H.state[g].rotation or 0,(r or 1)+(k or 1)+(b or 1))
                end
            end
        end
        for _,k in ipairs({frame:GetChildren()}) do walk(k,alpha) end
    end
    walk(c.U.frame,1)
    if c.r.env.WuberPractice then walk(c.r.env.WuberPractice,1) end
    return table.concat(out,"\n")
end
local function whispers(c) c.r:slash("/wuber private SM") c.wait(1.2) end
local function listen(c) whispers(c) c.click("enableLive") c.wait(1.2) end
local function offer(c,name) c.r:fire("CHAT_MSG_WHISPER",OFFER,name) end
local function riders(c) listen(c) c.click("inboxToggle") c.wait(1.2) end
local function asks(c,name) c.r:fire("CHAT_MSG_WHISPER",c.W.Services.Line(c.W.Services.Route()),name) end
local function show(tab) return function(c) c.open() c.W.Show(tab) c.wait(1.2) end end
local function lesson(c) c.open() c.W.Lesson() c.wait(1.2) end
local function tapLesson(c,id) local b=c.r.env.WuberPractice[id] assert(c.r:clickOn(b)==b) end
-- name, get there, do it, least frames of movement out of 30 at 30 a second, page
local moves={
    {"the map opens and its pin drops",show("Ride"),function(c) c.W.ShowMap(c.W.Travel.Find("Booty Bay")) end,15},
    {"the map zooms out",function(c) show("Ride")(c) c.W.ShowMap(c.W.Travel.Find("Booty Bay")) c.wait(2) end,function(c) c.click("mapZoom") end,8},
    {"Add trip: another kind",show("Record"),function(c) c.click("kind3") end,8},
    {"Add trip: ride or drive",show("Record"),function(c) c.click("role2") end,6},
    {"Add trip: one gold more",show("Record"),function(c) c.click("fareMore") end,6},
    {"Add trip: a fare that can't be right",show("Record"),function(c) c.r:type(c.U.controls.amount,"x",false) c.click("record") end,6},
    {"Add trip: the note lands",show("Record"),function(c) c.click("record") end,14},
    {"the practice list deals itself",show("Home"),function(c) c.W.Show("Drivers") end,8},
    {"the route preview slides out",show("Drivers"),function(c) c.click("fold") end,6},
    {"Test together: another driver",function(c) show("Drivers")(c) c.click("together") c.wait(1.2) end,function(c) c.click("scenario3") end,8},
    {"Whispers: the other source",whispers,function(c) c.click("source") end,6},
    {"Whispers: the imp wakes and walks",whispers,function(c) c.click("enableLive") end,5},
    {"Whispers: an offer slides in",listen,function(c) offer(c,"Mira Dusk") end,6},
    {"Whispers: a request slides in",riders,function(c) asks(c,"Talia Fernway") end,6},
    {"Whispers: a dismissed row leaves",function(c) riders(c) asks(c,"Talia Fernway") asks(c,"Kell Marrow") c.wait(1.5) end,function(c) c.click("dismiss1") end,4},
    {"Whispers: an ignored row leaves",function(c) listen(c) offer(c,"Mira Dusk") offer(c,"Osric Vane") c.wait(1.5) end,function(c) c.click("ignore1") end,4},
    {"Whispers: another duty",riders,function(c) c.click("duty2") end,6},
    {"the lesson turns to step two",lesson,function(c) tapLesson(c,"simulate") end,8},
    {"the lesson goes back to step one",function(c) lesson(c) tapLesson(c,"simulate") c.wait(1.2) end,function(c) tapLesson(c,"alternate") end,8},
    {"a lesson button goes down",lesson,function(c) local b=c.r.env.WuberPractice.simulate b:GetScript("OnMouseDown")(b,"LeftButton") end,3},
}
for _,layout in ipairs({"phone","window"}) do
    for _,quiet in ipairs({false,"motion","quiet"}) do
        for _,m in ipairs(moves) do
            local c=open(layout,"ROGUE",quiet and function(W) if quiet=="quiet" then W.db.quiet=true else W.db.theme.motion="off" end end)
            local what=layout.." "..tostring(quiet or "motion on")..": "..m[1]
            m[2](c)
            for _=1,20 do if c.W.Motion.Active() then c.wait(.1) end end
            c.r:moveMouse(4,4) c.wait(.3)
            assert(not c.W.Motion.Active(),what.." starts from a page that never rests")
            m[3](c)
            c.w:advance(.01)
            local last,moved,clock=look(c),0,0
            for _=1,30 do
                c.w:advance(1/30)
                local now=look(c)
                if now~=last then moved=moved+1 end
                last=now
            end
            assert(#c.w.errors==0,table.concat(c.w.errors,"\n"))
            if quiet then
                -- A tick may still bring the row itself, in one step.
                assert(moved<=2,what.." moved "..moved.." frames")
                assert(not c.W.Motion.Active(),what.." kept running")
            else
                assert(moved>=m[4],what.." moved only "..moved.." frames")
                c.wait(2)
                assert(not c.W.Motion.Active(),what.." never came to rest")
            end
            c.W.Practice.Close()
            c.U.Close()
            assert(not c.W.Motion.Active(),what.." ran on after closing")
        end
    end
end
-- Request stays put, whole and still while its row slides in around it.
do
    local c=open("phone","ROGUE")
    listen(c)
    offer(c,"Mira Dusk")
    local seen
    for i=1,40 do
        c.w:advance(.02)
        local b=c.U.controls.request1
        if b then
            local q=H.rect(b)
            local now=("%.3f %.3f %.3f %.3f %.3f"):format(q.l,q.b,q.w,q.h,b:GetAlpha())
            assert(not seen or seen==now,"Request moved while its row came in")
            seen=now
        end
    end
    assert(seen,"No offer row")
end
print("PASS map, trip, driver list, whispers and lesson moves play, rest, and stay still when asked")
