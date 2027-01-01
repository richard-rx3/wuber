-- SPDX-License-Identifier: GPL-3.0-only
-- Handset adapted from Anita Lift's Wuber 4.2.6 UI/Phone.lua, UI/Window.lua
-- and Theme/Tokens.lua. The island shows the RX3 session mode.
local _,W=...
local P=W.Module("RX3.Phone",{"Theme.Tokens","RX3.Studio"})
W.Phone=P
local media="Interface\\AddOns\\Wuber\\Media\\"
local aliases={trips="clock",drive="wheel",settings="gear",pin="ms_pin",portal="ms_portal",warp="ms_portal"}
-- Original 512px icon sheet and 1024px glyph sheet, in source pixels.
local icons={
    bell={2,2,64,64},
    bug={70,2,64,64},
    chat={138,2,64,64},
    check={206,2,64,64},
    click={274,2,64,64},
    clock={342,2,64,64},
    coin={410,2,64,64},
    gear={70,70,64,64},
    heart={206,70,64,64},
    heart_outline={274,70,64,64},
    lock={342,70,64,64},
    minimap={410,70,64,64},
    ms_pin={342,206,64,64},
    ms_portal={410,206,64,64},
    note={410,274,64,64},
    phone_glyph={2,342,64,64},
    question={70,342,64,64},
    ride={138,342,64,64},
    search={310,410,32,32},
    shield={206,342,64,64},
    soulshard={274,342,64,64},
    speaker={342,342,64,64},
    star={346,410,32,32},
    star_outline={382,410,32,32},
    summon={410,342,64,64},
    trophy={2,410,64,64},
    wheel={70,410,64,64},
}
local glyphs={
    back={300,730,24,24},
    next={326,730,24,24},
    chev={352,730,24,24},
    close={378,730,24,24},
    play={404,730,24,24},
    pause={430,730,24,24},
    signal={242,823,18,9},
    battery={758,805,22,12},
    battfill={836,805,22,12},
}
-- The corner mask for each physical radius. The other corners mirror this one.
local corner={
    [2]={17,857}, [3]={10,857}, [4]={2,857}, [5]={1010,812}, [6]={1000,812},
    [7]={989,812}, [8]={977,812}, [9]={964,812}, [10]={950,812}, [11]={935,812},
    [12]={919,812}, [13]={902,812}, [14]={884,812}, [15]={847,812}, [16]={827,812},
    [17]={806,812}, [18]={784,812}, [19]={761,812}, [20]={737,812}, [21]={712,812},
    [22]={686,812}, [23]={659,812}, [24]={631,812}, [25]={602,812}, [26]={572,812},
    [27]={541,812}, [28]={509,812}, [29]={476,812}, [30]={442,812}, [31]={407,812},
    [32]={371,812}, [33]={334,812}, [34]={296,812}, [35]={257,812}, [36]={217,812},
    [37]={176,812}, [38]={134,812}, [39]={91,812}, [40]={47,812}, [41]={2,812},
    [42]={937,749}, [43]={890,749}, [44]={842,749}, [45]={793,749}, [46]={743,749},
    [47]={692,749}, [48]={640,749}, [49]={587,749}, [50]={533,749}, [51]={478,749},
    [52]={422,749}, [53]={365,749}, [54]={307,749}, [55]={248,749}, [56]={188,749},
    [57]={127,749}, [58]={65,749}, [59]={2,749}, [60]={925,672}, [61]={860,672},
    [62]={794,672}, [63]={727,672}, [64]={659,672},
}

-- Pictures outside the two old sheets: file, left, right, top, bottom.
local function cell(file,i,cols,rows) return {file,i%cols/cols,(i%cols+1)/cols,math.floor(i/cols)/rows,(math.floor(i/cols)+1)/rows} end
P.sheets={tab_ride=cell("rx3_tabs",0,4,1),tab_trips=cell("rx3_tabs",1,4,1),tab_drive=cell("rx3_tabs",2,4,1),
    water=cell("RX3Next\\parts",0,4,4),food=cell("RX3Next\\parts",1,4,4),silver=cell("RX3Next\\parts",2,4,4),
    person=cell("RX3Next\\parts",4,4,4),glow=cell("RX3Next\\parts",6,4,4),spark=cell("RX3Next\\parts",7,4,4),
    to_phone=cell("RX3Next\\parts",8,4,4),to_window=cell("RX3Next\\parts",9,4,4),tick=cell("RX3Next\\parts",10,4,4),ring=cell("RX3Next\\parts",11,4,4),
    gnome={"eats_gnome",0,1,0,1},swirl={"portal_still",0,1,0,1},
    -- Anything that turns has a file of its own: a turned cell could show its neighbour.
    turn_gear={"RX3Next\\turn_gear",0,1,0,1},turn_question={"RX3Next\\turn_question",0,1,0,1},
    look_phone={"RX3Next\\look_phone",0,147/256,0,1},look_window={"RX3Next\\look_window",0,229/256,0,1}}
function P.Icon(t,name,share)
    local key=name:lower()
    if P.sheets[key] then
        local d=P.sheets[key]
        t:SetTexture(media..d[1])
        t:SetTexCoord(d[2],d[2]+(d[3]-d[2])*(share or 1),d[4],d[5])
        return
    end
    key=aliases[key] or key
    if key=="eats" then
        t:SetTexture(media.."eats_sign")
        t:SetTexCoord(0,1,0,1)
        t:SetVertexColor(1,1,1,1)
    elseif key=="fold" or key=="unfold" then
        -- Left half invites the user to expand, right half folds it back.
        local u=key=="unfold" and 0 or .5
        t:SetTexture(media.."fold")
        t:SetTexCoord(u,u+.5,0,1)
    else
        local cell=glyphs[key] or icons[key] or icons.question
        local n=glyphs[key] and 1024 or 512
        t:SetTexture(media..(glyphs[key] and "v3\\glyph" or "icons"))
        t:SetTexCoord(cell[1]/n,(cell[1]+cell[3]*(share or 1))/n,cell[2]/n,(cell[2]+cell[4])/n)
    end
end

local function place(t,f,x,y,w,h)
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y)
    t:SetSize(w,h)
end

-- Four quarter circles, two edge strips and a central rectangle. Reuse the
-- same regions when an existing button is pooled, resized or changes shape.
local function section(o,i,x,y,w,h)
    local t=o[i]
    o.used[i]=w>.001 and h>.001
    if not o.used[i] then t:Hide() return end
    place(t,o.frame,o.x+x,o.y+y,w,h)
    o.top[i],o.bottom[i]=y/o.h,(y+h)/o.h
    if not o.hidden then t:Show() end
end

local function layout(o)
    local f=o.frame
    local w,h=o.width or f:GetWidth(),o.height or f:GetHeight()
    local r=math.min(o.radius,w/2,h/2)
    local n=math.max(2,math.min(64,math.floor(r*f:GetEffectiveScale()+.5)))
    if w==o.w and h==o.h and r==o.r and n==o.n then return end
    o.w,o.h,o.r,o.n=w,h,r,n
    local p=corner[n]
    local a,b,c,d=p[1]/1024,(p[1]+n)/1024,p[2]/1024,(p[2]+n)/1024
    o[1]:SetTexCoord(a,b,c,d)
    o[2]:SetTexCoord(b,a,c,d)
    o[3]:SetTexCoord(a,b,d,c)
    o[4]:SetTexCoord(b,a,d,c)
    section(o,1,0,0,r,r)
    section(o,2,w-r,0,r,r)
    section(o,3,0,h-r,r,r)
    section(o,4,w-r,h-r,r,r)
    section(o,5,0,r,r,h-2*r)
    section(o,6,w-r,r,r,h-2*r)
    section(o,7,r,0,w-2*r,h)
end

local function show(o)
    o.hidden=false
    layout(o)
    for i=1,7 do if o.used[i] then o[i]:Show() end end
end
local function hide(o)
    o.hidden=true
    for i=1,7 do o[i]:Hide() end
end
local function setShown(o,on) if on then show(o) else hide(o) end end
-- Move or stretch the same shape. Used for the sliding marks under tabs.
local function move(o,x,y,w,h)
    if o.x~=x or o.y~=y then o.w=nil end
    o.x,o.y,o.width,o.height=x,y,w,h
    layout(o)
end
local function level(o,layer,sub)
    if o.layer==layer and o.sub==sub then return end
    o.layer,o.sub=layer,sub
    for i=1,7 do o[i]:SetDrawLayer(layer,sub) end
end
local function radius(o,r) o.radius=math.max(0,r) layout(o) end
local function fill(o,r,g,b,a)
    layout(o)
    for i=1,7 do o[i]:SetVertexColor(r,g,b,a or 1) end
end

function P.Round(frame,layer,sublevel,r,x,y,w,h)
    local o={frame=frame,radius=r or 12,x=x or 0,y=y or 0,width=w,height=h,used={},top={},bottom={},
        layer=layer,sub=sublevel or 0,SetColorTexture=fill,SetRadius=radius,Show=show,Hide=hide,SetShown=setShown,
        Move=move,SetDrawLayer=level}
    for i=1,7 do
        local t=frame:CreateTexture(nil,layer,nil,sublevel)
        t:SetTexture(media.."v3\\corner")
        if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) end
        if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
        if i>4 then t:SetTexCoord(870/1024,878/1024,816/1024,824/1024) end
        t:Hide()
        o[i]=t
    end
    return o
end

-- Use the same vertical colour ramp across all seven slices.
local function blend(a,b,t)
    return a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t,a[3]+(b[3]-a[3])*t
end
local function ramp(o,top,bottom,alpha)
    layout(o)
    alpha=alpha or 1
    if not (CreateColor and o[1].SetGradient) then fill(o,bottom[1],bottom[2],bottom[3],alpha) return end
    local function at(k)
        local r,g,b=blend(top,bottom,k)
        return CreateColor(r,g,b,alpha)
    end
    for i=1,7 do
        if o.used[i] then o[i]:SetGradient("VERTICAL",at(o.bottom[i]),at(o.top[i])) end
    end
end
P.Ramp=ramp

-- The portal is painted purple. Other themes colour a white copy of it.
function P.Purple()
    local n=W.palette.name
    return n=="Classic" or n=="Arcane Plasma"
end
function P.Portal(t)
    local C,own=W.palette,P.Purple()
    t:SetTexture(media..(own and "portal_still" or "RX3Next\\portal_tint"))
    if own then t:SetVertexColor(1,1,1,1) return end
    t:SetVertexColor(blend(C.accent,{1,1,1},C.light and 0 or .2))
end

local function clock(p)
    local h,m=GetGameTime()
    p.clock:SetText(("%02d:%02d"):format(h,m))
end

function P.Build(f)
    local p={frame=f}
    local function shell(layer,r,x,y,h)
        return P.Round(f,"BACKGROUND",layer,r,x,y,f:GetWidth()-x*2,h)
    end
    p.shadow=shell(-8,41,1,2,655)
    p.rim=shell(-7,39,3,0,654)
    p.frameFill=shell(-6,38,4,1,652)
    p.glass=shell(-5,34,8,5,644)
    p.skin=f:CreateTexture(nil,"BACKGROUND",nil,-4)
    p.footer=shell(-3,34,8,578,71)
    p.strip=f:CreateTexture(nil,"BACKGROUND",nil,-2)

    -- Keep the entire status strip available for dragging the handset.
    local status=CreateFrame("Frame",nil,f)
    status:EnableMouse(false)
    p.status=status
    p.clock=status:CreateFontString(nil,"OVERLAY")
    W.Theme.Font(p.clock,true,12)
    p.clock:SetJustifyH("LEFT")
    place(p.clock,status,36,10,65,22)
    for _,key in ipairs({"signal","battery","battfill"}) do
        p[key]=status:CreateTexture(nil,"ARTWORK",nil,key=="battfill" and 1 or 0)
        P.Icon(p[key],key,key=="battfill" and .72 or 1)
    end
    local island=CreateFrame("Frame",nil,status)
    island:EnableMouse(false)
    p.island=island
    p.pill=P.Round(island,"BACKGROUND",0,12)
    p.portal=island:CreateTexture(nil,"ARTWORK")
    p.portal:SetTexture(media.."portal_still")
    place(p.portal,island,7,1,22,22)
    p.mode=island:CreateFontString(nil,"OVERLAY")
    W.Theme.Font(p.mode,true,11)
    p.mode:SetJustifyH("CENTER")
    -- A clock update never repaints the page or starts network activity.
    status:SetScript("OnShow",function()
        clock(p)
        if not p.timer then p.timer=C_Timer.NewTicker(10,function() clock(p) end) end
    end)
    status:SetScript("OnHide",function()
        if p.timer then p.timer:Cancel() p.timer=nil end
    end)
    -- The 15px home strip starts below all four tabs.
    p.home=CreateFrame("Button",nil,f)
    p.homeBar=P.Round(p.home,"ARTWORK",0,2.5,13,5,124,5)
    p.home:SetScript("OnEnter",function(b) b:SetAlpha(1) end)
    p.home:SetScript("OnLeave",function(b) b:SetAlpha(.68) end)
    p.home:SetScript("OnClick",function() if not InCombatLockdown() then f:Hide() end end)
    return p
end

function P.Paint(p,stage)
    local c,f=W.palette,p.frame
    local w=f:GetWidth()
    if p.palette~=c or p.width~=w or p.scale~=f:GetEffectiveScale() then
        p.palette,p.width,p.scale=c,w,f:GetEffectiveScale()
        p.shadow.width,p.rim.width,p.frameFill.width=w-2,w-6,w-8
        p.glass.width,p.footer.width=w-16,w-16
        fill(p.shadow,0,0,0,.62)
        ramp(p.rim,{blend(c.accent,{1,1,1},.28)},{blend(c.accent,{0,0,0},.35)})
        fill(p.frameFill,.023,.021,.046,1)
        ramp(p.glass,{blend(c.bg,c.accent,.075*(c.glow or 0))},c.bg)
        if c.skin and (c.alpha or 0)>0 and CreateColor and p.skin.SetGradient then
            place(p.skin,f,8,39,w-16,150)
            p.skin:SetTexture(media.."skins\\layer_"..c.skin.."_1")
            p.skin:SetGradient("VERTICAL",CreateColor(1,1,1,0),CreateColor(1,1,1,c.alpha*.65))
            p.skin:Show()
        else p.skin:Hide() end
        fill(p.footer,unpack(c.panel))
        place(p.strip,f,8,578,w-16,34)
        p.strip:SetColorTexture(unpack(c.panel))
        place(p.status,f,0,0,w,34)
        place(p.signal,p.status,w-78,17,18,9)
        place(p.battery,p.status,w-54,15,22,12)
        place(p.battfill,p.status,w-54,15,22*.72,12)
        p.clock:SetTextColor(unpack(c.text))
        p.battery:SetVertexColor(unpack(c.text))
        p.battery:SetAlpha(.65)
        p.battfill:SetVertexColor(unpack(c.text))
        place(p.home,f,(w-150)/2,634,150,15)
        p.home:SetAlpha(.68)
        fill(p.homeBar,unpack(c.text))
    end
    clock(p)
    if type(stage)=="table" then return P.Stage(p,stage) end
    stage=stage or "LOCAL"
    local flight=stage=="FLIGHT"
    local iw=flight and 152 or 92
    place(p.island,p.status,(w-iw)/2,9,iw,24)
    fill(p.pill,.01,.01,.025,1)
    place(p.mode,p.island,29,0,iw-38,24)
    p.mode:SetText(flight and "SIM  /  FLIGHT" or stage)
    if flight then p.mode:SetTextColor(1,.82,.36) else p.mode:SetTextColor(.95,.93,1) end
    p.signal:SetVertexColor(unpack(c.text))
    p.signal:SetAlpha(stage=="LIVE" and 1 or .46)
    P.Portal(p.portal)
    p.portal:SetAlpha(stage=="OFF" and .48 or 1)
end
local BOLD={b=true}
-- The island in the RX3 Next pages. stage: words, width, on (something is running), paused.
function P.Stage(p,stage)
    local c,w,M=W.palette,p.frame:GetWidth(),W.Motion
    p.mode:SetText(stage[1])
    if stage.paused then p.mode:SetTextColor(.976,.773,.243) else p.mode:SetTextColor(.95,.93,1) end
    -- The words keep their full width while the island grows, so they never end in dots.
    local need=math.ceil(W.Kit.Width(stage[1],11,BOLD))+2
    M.Bind("island",stage[2],"pop",function(iw)
        place(p.island,p.status,(w-iw)/2,9,iw,25)
        p.pill.width,p.pill.height=iw,25
        fill(p.pill,.012,.008,.031,1)
        local room=math.max(iw-34,need)
        place(p.mode,p.island,26+(iw-34-room)/2,0,room,25)
    end,.05)
    place(p.portal,p.island,5,1.5,22,22)
    M.Run("island",.8,0,function(k) p.portal:SetRotation(k<1 and -M.Out(k)*math.pi*3 or 0) end)
    P.Portal(p.portal)
    p.portal:SetAlpha(stage.on and 1 or .5)
    p.signal:SetVertexColor(unpack(c.text))
    p.signal:SetAlpha(stage.on and 1 or .42)
end
