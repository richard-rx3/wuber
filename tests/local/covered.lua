-- SPDX-License-Identifier: GPL-3.0-only
-- No word may sit under a solid shape of a higher frame: at rest, under the
-- pointer, after a tap, or half way through a move. Both layouts.
local path=arg[0]
arg[0]="tests/run.lua"
local H=dofile("tests/harness.lua")
dofile("tests/local/helpers.lua")(H)
arg[0]=path
local scenes,open=dofile("tests/local/film_scenes.lua")(H)

local function cut(b,c)
    if not c then return b end
    return {l=math.max(b.l,c.l),b=math.max(b.b,c.b),r=math.min(b.r,c.r),t=math.min(b.t,c.t)}
end
local function box(o) local q=H.rect(o) return {l=q.l,b=q.b,r=q.l+q.w,t=q.b+q.h} end
local function solid(g)
    local s=tostring(H.state[g].texture)
    return s=="color" or s:find("circle") or s:find("corner")
end
local function check(c,where)
    if not c.U.frame or not c.U.Visible() then return end
    local words,shapes={},{}
    local function walk(f,alpha,clip)
        if not f:IsVisible() then return end
        alpha=alpha*f:GetAlpha()
        for _,g in ipairs({f:GetRegions()}) do
            if g:IsVisible() and pcall(H.rect,g) and H.rect(g) and H.rect(g).w>0 then
                local a=alpha*g:GetAlpha()
                if g:GetObjectType()=="FontString" then
                    if (g:GetText() or "")~="" and a>.3 then words[#words+1]={g:GetText(),box(g),f:GetFrameLevel()} end
                elseif a>.6 and solid(g) then shapes[#shapes+1]={cut(box(g),clip),f:GetFrameLevel()} end
            end
        end
        if H.state[f].clips then clip=cut(box(f),clip) end
        for _,k in ipairs({f:GetChildren()}) do walk(k,alpha,clip) end
    end
    walk(c.U.frame,1,nil)
    for _,t in ipairs(words) do
        local x,y=(t[2].l+t[2].r)/2,(t[2].b+t[2].t)/2
        for _,p in ipairs(shapes) do
            local b=p[1]
            assert(not (p[2]>t[3] and x>b.l and x<b.r and y>b.b and y<b.t and b.r-b.l>4),where..' covers "'..t[1]..'"')
        end
    end
end

local moments,taps=0,0
for _,layout in ipairs({"phone","window"}) do
    for _,scene in ipairs(scenes) do
        if not (scene.phone and layout=="window") then
            local c=open(layout,scene.class)
            scene.ready(c)
            scene.act(c)
            for i=1,24 do c.w:advance(.02) check(c,("%s %s at %.2f s"):format(layout,scene.id,i*.02)) end
            moments=moments+1
        end
    end
    for _,page in ipairs({"","duty Ratchet","network Ratchet","drivers Ratchet","trips","quiet","help","privacy","studio",
            "eats","bags","find S","private SM","live SM","map Ratchet"}) do
        local c=open(layout,"WARLOCK")
        local function show() c.r:slash("/wuber "..page) c.wait(.6) end
        show()
        local where=layout.." /wuber "..page
        check(c,where)
        local ids={}
        for id in pairs(c.U.controls) do ids[#ids+1]=id end
        table.sort(ids)
        for _,id in ipairs(ids) do
            local b=c.U.controls[id]
            if id~="close" and b and b:GetObjectType()=="Button" and b:IsVisible() and not b:IsProtected() then
                local q=H.rect(b)
                if c.r:moveMouse(q.l+q.w/2,q.b+q.h/2)==b then
                    c.w:advance(.2)
                    check(c,where.." under the pointer on "..id)
                    c.r:clickOn(b)
                    c.wait(.5)
                    check(c,where.." after "..id)
                    taps=taps+1
                    c.U.Close()
                    show()
                end
            end
        end
    end
end
print("PASS no covered words in "..moments.." moves and after "..taps.." taps")
