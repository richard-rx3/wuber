-- SPDX-License-Identifier: GPL-3.0-only
-- The motion lock. Replays every animated moment in both layouts and compares
-- what is painted, frame by frame, with film.txt. It fails on a move that was
-- dropped, retimed, or swapped for a plain fade.
--   lua5.1 tests/local/film.lua            compare
--   lua5.1 tests/local/film.lua --write    accept a new look, only after the owner's yes
local write=arg[1]=="--write"
local path=arg[0]
arg[0]="tests/run.lua"
local H=dofile("tests/harness.lua")
dofile("tests/local/helpers.lua")(H)
arg[0]=path
local scenes,open=dofile("tests/local/film_scenes.lua")(H)
local GOLD="tests/local/film.txt"

local function short(s) return (tostring(s):gsub("\\","/"):gsub("^.*Media/",""):gsub("%.tga$","")) end
local function hex(v) return ("%x"):format(math.max(0,math.min(15,math.floor((v or 1)*15+.500001)))) end
-- Colour and layer, so a ring that empties or a mark that covers a name counts too.
local function dress(g,s)
    local r,a,b=g:GetVertexColor()
    if s.texture=="color" and s.color then r,a,b=s.color[1],s.color[2],s.color[3] end
    if s.gradient then r,a,b=s.gradient[3].r,s.gradient[3].g,s.gradient[3].b end
    local layer,z=g:GetDrawLayer()
    return "#"..hex(r)..hex(a)..hex(b).." "..layer:sub(1,2)..(z or 0)
end
-- What every visible picture, shape and word looks like now, in page units.
-- Things on the page are placed from the page, so its slide is one line, not hundreds.
local function look(U)
    local f=U.frame
    local scale=f:GetEffectiveScale()
    local root=H.rect(f)
    local page=H.rect(U.page.f)
    local top,left=root.b+root.h,root.l
    local out={}
    local function put(o,name,q,alpha,turn,onPage,skin)
        local ol,ot=left,top
        if onPage then ol,ot=page.l,page.b+page.h end
        out[o]={name=name,x=(q.l+q.w/2-ol)/scale,y=(ot-q.b-q.h/2)/scale,w=q.w/scale,h=q.h/scale,a=alpha,r=turn or 0,skin=skin or ""}
    end
    local function walk(frame,alpha,onPage)
        if not frame:IsVisible() then return end
        if frame==U.page.f then onPage=true else alpha=alpha*(frame==f and 1 or frame:GetAlpha()) end
        for _,g in ipairs({frame:GetRegions()}) do
            if g:IsVisible() then
                local ok,q=pcall(H.rect,g)
                local a=alpha*g:GetAlpha()
                if ok and q and q.w>0 and a>.004 then
                    if g:GetObjectType()=="FontString" then
                        local s=g:GetText() or ""
                        if s~="" and not s:find("^%d+:%d%d$") then put(g,'"'..s:gsub("\n"," ")..'"',q,a,0,onPage,"L"..(frame:GetFrameLevel()-f:GetFrameLevel())) end
                    else
                        local s=H.state[g]
                        local name=s.texture=="color" and "shape" or short(s.texture)
                        -- Which picture of a sheet: the imp's pose, the frame of a tab
                        -- film, how much of a check is drawn.
                        if name:find("imp_") or name:find("anim") or name:find("parts") then
                            local l,r,t=g:GetTexCoord()
                            name=("%s[%.3f,%.3f,%.3f]"):format(name,l,r,t)
                        end
                        put(g,name,q,a,s.rotation,onPage,dress(g,s).." L"..(frame:GetFrameLevel()-f:GetFrameLevel()))
                    end
                end
            end
        end
        for _,k in ipairs({frame:GetChildren()}) do walk(k,alpha,onPage) end
    end
    walk(f,1,false)
    return out,(page.l-root.l)/scale,U.page.f:GetAlpha()
end
local function round(v,n) v=math.floor(v*n+.500001)/n return v==0 and 0 or v end
local function words(p) return ("%s %g,%g %gx%g a%g r%g %s"):format(p.name,round(p.x,1),round(p.y,1),round(p.w,1),round(p.h,1),round(p.a,10),round(p.r,10),p.skin) end

local function film(scene,layout)
    local c=open(layout,scene.class)
    scene.ready(c)
    for _=1,20 do if c.W.Motion.Active() and scene.id~="answer" then c.wait(.1) end end
    assert(not c.W.Motion.Active() or scene.id=="answer",layout.." "..scene.id.." was not at rest")
    scene.act(c)
    local frames,now={},0
    local stops={}
    for _,t in ipairs(scene.times) do stops[#stops+1]={t,true} end
    for t,fn in pairs(scene.at or {}) do stops[#stops+1]={t,false,fn} end
    table.sort(stops,function(a,b) return a[1]<b[1] end)
    for _,s in ipairs(stops) do
        c.w:advance(s[1]-now)
        now=s[1]
        if s[2] then
            local shot,x,a=look(scene.root and scene.root(c) or c.U)
            frames[#frames+1]={t=s[1],shot=shot,x=x,a=a}
        else s[3](c) end
    end
    assert(#c.w.errors==0,table.concat(c.w.errors,"\n"))
    -- Only what differs from the last frame is motion: places, sizes, light, turns
    -- and rolling numbers. Other words may change without a move.
    local last=frames[#frames].shot
    local lines={}
    for i=1,#frames do
        local q=frames[i]
        lines[#lines+1]=("%s %s %.2f page %g a%g"):format(layout,scene.id,q.t,round(q.x,1),round(q.a,10))
        if i<#frames then
            local moved={}
            for o,p in pairs(q.shot) do
                local s,e=words(p),last[o]
                local number=e and p.name:find('^"%d+"$') and p.name~=e.name
                if not e or number or s:gsub('^".-" ',"")~=words(e):gsub('^".-" ',"") then moved[#moved+1]="  "..s end
            end
            -- What isn't there yet, or not any more.
            for o,p in pairs(last) do
                if not q.shot[o] then moved[#moved+1]="  without "..words(p) end
            end
            table.sort(moved)
            for _,s in ipairs(moved) do lines[#lines+1]=s end
        end
    end
    return lines
end

local all={}
for _,layout in ipairs({"phone","window"}) do
    for _,scene in ipairs(scenes) do
        if not (scene.phone and layout=="window") then
            local lines=film(scene,layout)
            -- The window's Request page only fades in, so its frame line counts too.
            local first,final=lines[1]:match("page.*"),lines[#lines]:match("page.*")
            assert(#lines>#scene.times or first~=final,layout.." "..scene.id.." never moved")
            for _,s in ipairs(lines) do all[#all+1]=s end
        end
    end
end
if write then
    local fh=assert(io.open(GOLD,"wb"))
    fh:write(table.concat(all,"\n"),"\n")
    fh:close()
    print("Wrote "..GOLD..", "..#all.." lines")
    return
end
local want={}
for s in assert(io.lines(GOLD)) do want[#want+1]=s:gsub("\r$","") end
local head=""
for i=1,math.max(#all,#want) do
    local a,b=all[i] or "(nothing)",want[i] or "(nothing)"
    if b:sub(1,1)~=" " then head=b end
    if a~=b then
        error(("Motion changed in: %s\n  was  %s\n  now  %s\nPut the motion back. Only the owner accepts a new one."):format(head,b,a),0)
    end
end
print("PASS motion lock, "..#scenes.." animated moments in both layouts, frame by frame")
