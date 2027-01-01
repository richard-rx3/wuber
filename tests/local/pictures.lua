-- SPDX-License-Identifier: GPL-3.0-only
-- What the first recording in the real game showed: pictures too dark away from the
-- purple themes, a drake that blinked out while its sheet loaded, and cut-off words.
local path=arg[0]
arg[0]="tests/run.lua"
local H=dofile("tests/harness.lua")
dofile("tests/local/helpers.lua")(H)
arg[0]=path
local _,open=dofile("tests/local/film_scenes.lua")(H)
local function file(t) return (tostring(H.state[t].texture or ""):gsub("\\","/"):gsub("^.*Media/","")) end
-- Every picture under a frame, whether it is showing or not.
local function pictures(frame,out)
    out=out or {}
    for _,g in ipairs({frame:GetRegions()}) do if g:GetObjectType()=="Texture" then out[#out+1]=g end end
    for _,k in ipairs({frame:GetChildren()}) do pictures(k,out) end
    return out
end
local function lit(frame,name)
    for _,t in ipairs(pictures(frame)) do if file(t)==name and t:IsVisible() and t:GetAlpha()>.5 then return t end end
end

-- WoW's grey filter keeps about half the light. Use a white copy of the picture.
for line in io.popen("ls Wuber/RX3/*.lua"):lines() do
    local body=assert(io.open(line)):read("*a")
    assert(not body:find("SetDesaturated%("),line.." uses SetDesaturated: a purple picture would go dark")
end

for _,layout in ipairs({"phone","window"}) do
    local c=open(layout,"ROGUE")
    local W,U=c.W,c.U
    for i=1,#W.Studio.presets do
        c.open("studio")
        c.click("theme"..i)
        if U.controls.apply and not U.controls.apply.off then c.click("apply") end
        local C=W.palette
        local own=C.name=="Classic" or C.name=="Arcane Plasma"
        local swirl=own and "portal_still" or "RX3Next/portal_tint"
        assert(lit(U.frame,swirl) or layout=="phone" and U.phone.portal and file(U.phone.portal)==swirl,layout.." "..C.name.." portal")
        if layout=="phone" then
            c.click("Trips") c.wait(1.2)
            for _,tab in ipairs({"Ride","Drive","Trips"}) do
                c.click(tab)
                c.w:advance(.4)
                local film=assert(lit(U.frame,own and "rx3_tabs_anim" or "RX3Next/tabs_tint"),C.name.." "..tab.." film")
                local r,g,b=film:GetVertexColor()
                local want=own and {1,1,1} or C.accent
                assert(math.abs(r-want[1])+math.abs(g-want[2])+math.abs(b-want[3])<.01,C.name.." "..tab.." film colour")
                local glow=lit(U.frame,"RX3Next/tabs_glow")
                assert((glow~=nil)==not own,C.name.." "..tab.." light")
                if glow then
                    local a,d={film:GetTexCoord()},{glow:GetTexCoord()}
                    for k=1,#a do assert(a[k]==d[k],"The two layers show different frames") end
                end
                c.wait(1.2)
                assert(not lit(U.frame,"RX3Next/tabs_tint") and not lit(U.frame,"RX3Next/tabs_glow"),"A film stayed on its tab")
            end
        end
    end
end

-- Every sheet a flight can show is loaded before the flight starts.
do
    local c=open("phone","ROGUE")
    local need={map=true}
    local function gather(t)
        if type(t)~="table" then return end
        if type(t[1])=="string" and t[1]:find("^sheet") then need[t[1]]=true end
        for _,v in pairs(t) do gather(v) end
    end
    gather(c.W.PickupData)
    local function warm(frame,where)
        local have={}
        for _,t in ipairs(pictures(frame)) do have[file(t)]=true end
        for name in pairs(need) do assert(have["Pickup/"..name],where.." starts without "..name) end
    end
    c.open()
    assert(c.W.Practice.Open())
    warm(c.r.env.WuberPractice,"The lesson")
    c.W.Practice.Close()
    c.W.Show("Home")
    c.wait(1)
    c.click("summon")
    warm(c.U.bookingScene.map,"The practice ride")
    for _,t in ipairs(pictures(c.U.bookingScene.map)) do
        local w=t:GetWidth()
        assert(w~=1 or t:GetAlpha()<.004,"A picture kept ready can be seen")
    end
end

-- Words: the island's word is whole while it grows, a long line starts at its start,
-- and no place is said to be in itself.
do
    -- Measured with the real font, as the game does.
    local TL=dofile("tools/preview/textlayout.lua")
    H.textMetrics,H.localeFonts=TL,TL.LF
    local c=open("phone","ROGUE")
    local W,U=c.W,c.U
    c.open()
    c.click("summon")
    local mode=U.phone.mode
    assert(mode:GetText()=="PRACTICE")
    for i=1,30 do
        c.w:advance(.01)
        assert(mode:GetWidth()>=W.Kit.Width("PRACTICE",11,{b=true}),"The island cuts its word at "..i*.01 .." s")
    end
    local start={}
    local class=H.classes.EditBox
    local was=class.SetCursorPosition
    class.SetCursorPosition=function(self,n) start[self]=n end
    c.wait(10)
    local recap=assert(U.controls.recap,"No recap after a practice ride")
    assert(#recap:GetText()>20 and start[recap]==0,"The recap shows its end, not its start")
    class.SetCursorPosition=was
    c.click("goBack")
    c.click("change")
    for _=1,40 do
        for id,b in pairs(U.controls) do
            if id:find("^route%d") and b.hint then
                local name=b.hint:match("^(.-): ")
                assert(not b.hint:find(" in "..name,1,true),b.hint)
            end
        end
        if U.controls.next.off then break end
        c.click("next")
    end
end
print("PASS pictures at full light in every theme, loaded ahead, whole words and plain place hints")
