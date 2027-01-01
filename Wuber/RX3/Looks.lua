-- SPDX-License-Identifier: GPL-3.0-only
-- Module: RX3.Looks
-- Theme Studio and the first choice of layout. Colours and layout are separate:
-- a preset, a code, a slot or a reset never changes the layout, and the layout
-- never changes the colours. Nothing is applied until Apply.
local _, W = ...
local Mod=W.Module("RX3.Looks", {"RX3.Pages","RX3.Art","RX3.Studio","RX3.Network"})
local U, K, M, S, V, B, pages = W.UI, W.Kit, W.Motion, W.Studio, W.view, W.Board, W.Pages
local text,btn,pic,card = K.Text,K.Btn,K.Pic,K.Card
local BOLD,HEADC,CENTRE,WRAP={b=true},{d=true,al="c"},{al="c"},{wrap=true}
local ACCENTS={"A974F5","A6FF00","66D1FF","3CE08E","F9C53E","FF7A3D","FF5C8A","2CE6FF","56B4E9"}
local BASES={"0B0B16","080C0B","071019","0F0C07","120A07","16161A","EEF0F6","F7F1E3","FFFFFF"}
-- Presets all at once, now against preview. The arithmetic runs once per look.
local cache={}
local function palette(d)
    local key=d.accent..d.base..d.variant..d.art..d.dim
    local p=cache[key]
    if not p then p=S.Palette(d) cache[key]=p end
    return p
end
local function same(a,b) return a.accent==b.accent and a.base==b.base end
local function nameOf(d) local i=S.Identify(d) return i and S.presets[i][1] or "Custom" end
local function state()
    V.studio=V.studio or {tab="themes",slot=1}
    return V.studio
end
local function current() return V.draft or W.db.theme end
-- Off the Studio, a look you were only trying on goes back.
function W.EndTryOn()
    if V.tryOn then W.palette=S.Palette(W.db.theme) end
    V.tryOn,V.draft,V.themeCode=nil,nil,nil
    if V.studio then V.studio.over,V.studio.msg,V.studio.accent,V.studio.base=nil,nil,nil,nil end
end
local function preview(d)
    local st=state()
    st.over,st.msg=nil,nil
    if d and not same(d,W.db.theme) then V.draft=d else V.draft=nil V.tryOn=nil end
    st.accent,st.base=nil,nil
    W.palette=S.Palette(V.tryOn and V.draft or W.db.theme)
end
-- Motion belongs to the player, so no preset, code or slot may turn it back on.
local function apply(d)
    local now=W.db.theme
    local out,why=S.Normalize(d)
    if not out then U.Message(why) return end
    out.motion=now.motion
    W.db.theme=out
    V.draft,V.tryOn=nil,nil
    W.palette=S.Palette(out)
    local st=state()
    st.over,st.accent,st.base=nil,nil,nil
    return true
end
Mod.Apply=apply

---------------------------------------------------------------------------
-- Pieces
---------------------------------------------------------------------------
local function sample(x,y,w,h,p,label,note)
    K.Fill(x,y,w,h,K.Radius(13),K.Mix(p.accent,p.bg,.35),nil,{layer="BACKGROUND",z=1})
    K.Fill(x+1,y+1,w-2,h-2,K.Radius(12),p.bg,nil,{layer="BACKGROUND",z=2})
    text(label,x+10,y+2,w*.6,18,12,p.muted,{name=true})
    if note then text(note,x+w-132,y+2,122,18,12,p.muted,{al="r"}) end
    local ry,rh=y+21,h-28
    K.Fill(x+7,ry,w-14,rh,K.Radius(10),p.card,nil,{layer="BACKGROUND",z=3})
    text("~3 min",x+15,ry,54,rh,14,p.accent,BOLD)
    local wide=w>280
    text("Mira Dusk",x+(wide and 74 or 68),ry,wide and 76 or w-168,rh,13,p.text,{min=11})
    if wide then
        for i=1,3 do W.Art.Person(x+w-134+(i-.5)*8,ry+rh/2,.95,i<3 and p.muted or p.you) end
    end
    K.Fill(x+w-96,ry+4,82,rh-8,K.Radius(9),p.gold)
    text("Request",x+w-96,ry+4,82,rh-8,13,p.ink,{b=true,al="c"})
end
local function ring(x,y,w,h,r) K.Fill(x-2,y-2,w+4,h+4,r+2,"text",nil,{layer="BACKGROUND",z=1}) end
local function swatch(id,x,y,w,h,d,label,o)
    local p=palette(d)
    local r=K.Radius(11)
    btn(id,x,y,w,h,"","none",{act=o.act,hint=o.hint,on=o.on,draw=function()
        if o.on then ring(x,y,w,h,r) end
        K.Fill(x,y,w,h,r,K.Mix(p.accent,p.bg,.45),nil,{layer="BACKGROUND",z=2})
        K.Fill(x+1,y+1,w-2,h-2,math.max(1,r-1),p.bg,nil,{layer="BACKGROUND",z=3})
        if p.name~="Classic" then
            pic(nil,x+4,y+4,w-8,h-8,nil,{z=-4,alpha=p.light and .7 or .5,file="skins\\layer_"..p.skin.."_1",cell={0,1,.08,.28}})
        end
        K.Fill(x+7,y+h/2-7,14,14,K.Radius(7),p.accent,nil,{z=3})
        if p.name=="Classic" then K.Fill(x+12,y+h/2-2,9,9,K.Radius(4),p.gold,nil,{z=4}) end
        text(label,x+26,y+1,w-31,h-2,12,p.text,{b=true,wrap=h>34,min=11,lead=0})
        if o.mark then K.Fill(x+w-10,y+4,6,6,3,p.accent,nil,{z=4}) end
    end})
end
-- Two small pictures of the real layouts.
local function choice(name,x,y,w,h,upright,plain)
    local on=W.db.layout==name
    local phone=name=="phone"
    local title=phone and "Phone" or "Window"
    local about=phone and "Big, animated and one-handed. Your imp lives here." or "A classic add-on window. Tabs, and a Request on every row."
    btn("pick-"..name,x,y,w,h,"",on and "pick" or "card",{r=18,on=on,keep=true,act=function() U.SetLayout(name) end,
        hint=on and "You’re using this one." or "Use the "..title.." layout. Your theme stays the same.",draw=function()
            local ratio=phone and 147/256 or 229/256
            local room=plain and h-50 or upright and h-30 or h-86
            local most=upright and 150 or w-30
            local iw=math.min(room*ratio,most)
            local ih=iw/ratio
            local ix=upright and x+12+(150-iw)/2 or x+(w-iw)/2
            local iy=upright and y+13+(h-30-ih)/2 or y+10+(room-ih)/2
            pic("look_"..name,ix,iy,iw,ih)
            if plain then
                text(title,x+12,y+h-36,80,24,16,on and "accent" or "text",BOLD)
                if on then text("In use",x+w-62,y+h-36,50,24,12,"accent",{al="r"}) end
                return
            end
            local tx,tw=upright and x+176 or x+12,upright and w-188 or w-24
            local ty=upright and y+56 or y+h-70
            text(title,tx,ty,upright and tw or tw-60,26,20,on and "accent" or "text",{d=true})
            text(about,tx,ty+26,tw,upright and 66 or 36,12,"muted",WRAP)
            if on then text("In use",upright and tx or x+w-62,upright and ty-22 or ty+2,50,20,12,"accent",{b=true,al=upright and "l" or "r"}) end
        end})
end
function pages.First()
    if U.Square() then
        text("Welcome to Wuber",22,96,466,36,28,"text",HEADC)
        text("Pick a look. You can switch any time.",22,134,466,22,13,"muted",CENTRE)
        choice("phone",22,176,227,250) choice("window",261,176,227,250)
    else
        text("Welcome to Wuber",26,52,324,36,27,"text",HEADC)
        text("Pick a look. You can switch any time.",36,90,304,24,13,"muted",CENTRE)
        choice("phone",34,128,308,206,true) choice("window",34,346,308,206,true)
    end
    U.Message("")
end

---------------------------------------------------------------------------
-- Theme Studio
---------------------------------------------------------------------------
local function toTab(name) return function() local st=state() st.tab,st.over,st.msg=name,nil,nil U.Draw() end end
local TABS={{"themes","Themes","Browse 11 presets"},{"colours","Colours","Your own accent and base"},
    {"slots","Saved","12 slots on this device"},{"looks","Layout","Phone or Window, size and motion"}}
local function keepLook() local n=nameOf(W.db.theme) preview(nil) U.Draw("Kept "..n..".") end
local function applyDraft()
    local d=V.draft
    if d and apply(d) then U.Draw(nameOf(d).." applied. Your layout stays "..(U.Square() and "Window." or "Phone.")) end
end
local function bar(st,x,w,by,bh)
    local d=V.draft
    if d then
        btn("cancel",x,by,108,bh,"Cancel","card",{act=keepLook,hint="Keep "..nameOf(W.db.theme).."."})
        btn("apply",x+120,by,w-120,bh,"Apply "..nameOf(d),"gold",{act=applyDraft,hint="Changes colours only. Your layout stays."})
        return
    end
    local now,slot=nameOf(W.db.theme),nil
    for i=1,12 do if not slot and W.db.slots[i] and same(W.db.slots[i].value,W.db.theme) then slot=i end end
    text(slot and now.." is applied, and saved in slot "..slot or now.." is applied. It isn’t saved in a slot",x,by,w,bh,13,"muted",CENTRE)
end
local function compare(x,y,w,h)
    local p,n=palette(current()),palette(W.db.theme)
    local now,pv="Now: "..nameOf(W.db.theme),V.draft and "Preview: "..nameOf(V.draft) or "Pick one below"
    if U.Square() then
        local half=(w-10)/2
        sample(x,y,half,h,n,now)
        sample(x+half+10,y,half,h,p,pv)
        return y+h+8
    end
    sample(x,y,w,h,n,now)
    sample(x,y+h+6,w,h,p,pv,V.draft and ("%.1f to 1 contrast"):format(p.worst) or nil)
    return y+2*h+14
end
local function tryButton(x,y,w,h)
    btn("tryOn",x,y,w,h,V.tryOn and "Stop trying it on" or "Try it on",V.tryOn and "accent" or "card",{size=13,off=not V.draft,act=function()
        V.tryOn=not V.tryOn or nil
        W.palette=S.Palette(V.tryOn and V.draft or W.db.theme)
        U.Draw()
    end,hint="Paints everything in the preview. Nothing is applied yet."})
end
local function themes(st,x,y,w,h)
    local square=U.Square()
    y=compare(x,y,w,h)
    local cols,gap=square and 4 or 3,6
    local cw,ch=(w-(cols-1)*gap)/cols,square and 46 or 38
    for i=1,12 do
        local cx,cy=x+((i-1)%cols)*(cw+gap),y+math.floor((i-1)/cols)*(ch+gap)
        if i<=11 then
            local d=S.Preset(i)
            swatch("theme"..i,cx,cy,cw,ch,d,(S.presets[i][1]:gsub("-"," ")),{on=same(current(),d),mark=same(W.db.theme,d),
                act=function() preview(d) U.Draw() end,hint=S.presets[i][1]..(same(W.db.theme,d) and ", applied now" or "")})
        else btn("make",cx,cy,cw,ch,"Make your own","card",{size=12,r=11,act=toTab("colours"),hint="Your own accent and base colours."}) end
    end
    if square then
        local ty=y+3*(ch+gap)+8
        tryButton(x,ty,150,32)
        if V.draft then
            local worst=palette(V.draft).worst
            text(("%.1f to 1 contrast. %s"):format(worst,worst>=4.5 and "Easy to read" or "Hard to read"),x+162,ty,300,32,13,"muted")
        end
    else
        tryButton(x,521,159,34)
        btn("copyLook",x+165,521,159,34,"Save a copy","card",{size=13,act=toTab("slots"),hint="Opens your 12 slots."})
    end
end
local function recolour(key,value)
    local d=S.Normalize(current())
    d[key]=value
    preview(d)
end
local function colours(st,x,y,w,h)
    local square=U.Square()
    for _,q in ipairs({{"accent","Accent",ACCENTS},{"base","Base",BASES}}) do
        local key=q[1]
        local value=st[key] or current()[key]
        local good=value:match("^#?%x%x%x%x%x%x$")
        text(q[2],x,y,62,34,14,"text",BOLD)
        K.Field(key,x+66,y,100,34,value,{max=7,size=14,hint="Six digits, like A974F5.",changed=function(v)
            if v==(st[key] or current()[key]) then return end
            local hex=v:gsub("#",""):upper()
            if hex:match("^%x%x%x%x%x%x$") then recolour(key,hex) U.Later() end
            st[key]=v
        end,submit=function() U.Draw() end})
        if not good then text("Needs six digits, like A974F5",x+176,y,w-176,34,12,"warn") end
        y=y+40
        local n=#q[3]
        local s=math.min(30,(w-(n-1)*6)/n)
        for i,c in ipairs(q[3]) do
            local cx=x+(i-1)*((w-s)/(n-1))
            local rgb={tonumber(c:sub(1,2),16)/255,tonumber(c:sub(3,4),16)/255,tonumber(c:sub(5,6),16)/255}
            btn(key..i,cx,y,s,s,"","none",{hint=q[2].." "..c,act=function() recolour(key,c) U.Draw() end,draw=function()
                if current()[key]==c then ring(cx,y,s,s,K.Radius(s/2)) end
                K.Fill(cx,y,s,s,K.Radius(s/2),"line",nil,{layer="BACKGROUND",z=2})
                K.Fill(cx+1,y+1,s-2,s-2,K.Radius(s/2-1),rgb,nil,{layer="BACKGROUND",z=3})
            end})
        end
        y=y+s+(square and 10 or 12)
    end
    if square then y=compare(x,y,w,h)+2
    else
        local p=palette(current())
        sample(x,y,w,h,p,V.draft and "Preview: "..nameOf(V.draft) or "Now: "..nameOf(W.db.theme),("%.1f to 1 contrast"):format(p.worst))
        y=y+h+8
    end
    K.Field("code",x,y,w,34,V.themeCode or "",{max=80,size=13,empty="Paste an RX3 theme code",changed=function(v) V.themeCode=v end,
        hint="Only colours. A code never changes your layout."})
    local third=(w-12)/3
    local function import()
        local d,why=S.Decode(V.themeCode or "")
        if not d then U.Message(why) return end
        V.themeCode=nil
        preview(d)
        U.Draw(V.draft and "Imported as a preview. Apply it or cancel." or "That theme is already on.")
    end
    local function export()
        V.themeCode=S.Encode(current())
        local edit=U.controls.code
        edit:SetText(V.themeCode)
        edit.given=V.themeCode
        edit:SetFocus()
        edit:HighlightText()
        U.Message("The code is in the box. Copy it with Ctrl+C.")
    end
    local by=square and 32 or 36
    btn("import",x,y+42,third,by,"Import","card",{size=13,act=import,hint="Preview a code. Your layout stays."})
    btn("export",x+third+6,y+42,third,by,"Export","card",{size=13,act=export,hint="Puts your theme’s code in the box to copy."})
    btn("reset",x+2*(third+6),y+42,third,by,"Reset look","card",{size=13,act=Mod.Reset,hint="Back to Classic at 100%. Your layout stays."})
    if not square then text("Wuber adjusts colours only as much as it needs to stay readable.",x,521,w,34,12,"muted",{wrap=true,al="c"}) end
end
local function slots(st,x,y,w,h,by,bh)
    local square=U.Square()
    local cols,gap=square and 4 or 3,6
    local cw,ch=(w-(cols-1)*gap)/cols,square and 58 or 62
    local r=K.Radius(11)
    for i=1,12 do
        local cx,cy=x+((i-1)%cols)*(cw+gap),y+math.floor((i-1)/cols)*(ch+gap)
        local slot=W.db.slots[i]
        local function pick() st.slot,st.over,st.msg=i,nil,nil U.Draw() end
        if slot then
            swatch("slot"..i,cx,cy,cw,ch,slot.value,i..". "..nameOf(slot.value):gsub("-"," "),{on=st.slot==i,act=pick,hint="Slot "..i..": "..nameOf(slot.value)})
        else
            btn("slot"..i,cx,cy,cw,ch,"","none",{act=pick,on=st.slot==i,hint="Slot "..i.." is empty",draw=function()
                if st.slot==i then ring(cx,cy,cw,ch,r) end
                K.Fill(cx,cy,cw,ch,r,"line",nil,{layer="BACKGROUND",z=2})
                K.Fill(cx+1,cy+1,cw-2,ch-2,math.max(1,r-1),"bg",nil,{layer="BACKGROUND",z=3})
                text(i..". Empty",cx+6,cy,cw-12,ch,12,"muted",CENTRE)
            end})
        end
    end
    local held=W.db.slots[st.slot]
    local over=st.over==st.slot
    local now=nameOf(W.db.theme)
    local ty=y+(square and 3 or 4)*(ch+gap)+4
    text(over and "This replaces "..nameOf(held.value).." in slot "..st.slot or held and "Slot "..st.slot.." holds "..nameOf(held.value)
        or "Slot "..st.slot.." is empty",x,ty,w,22,15,over and "warn" or "text",{b=true,al="c"})
    text(st.msg or over and now.." goes in its place." or "Saving stores the applied theme, "..now..".",x,ty+22,w,20,12,"muted",CENTRE)
    btn("load",x,by,108,bh,over and "Keep it" or "Preview it","card",{size=13,off=not over and not held,act=function()
        if over then st.over=nil U.Draw() return end
        if same(held.value,W.db.theme) then U.Message("That theme is already on.") return end
        preview(S.Normalize(held.value))
        st.tab="themes"
        U.Draw()
    end,hint=over and "Cancel. Nothing changes." or "Opens it as a preview first."})
    btn("store",x+120,by,w-120,bh,over and "Replace slot "..st.slot or "Save "..now.." in slot "..st.slot,over and "accent" or "gold",{size=14,act=function()
        if held and not over then
            if same(held.value,W.db.theme) then U.Message("That slot already holds this theme.") return end
            st.over=st.slot
            U.Draw()
            return
        end
        W.db.slots[st.slot]={value=S.Normalize(W.db.theme)}
        st.over=nil
        st.msg="Saved in slot "..st.slot.."."
        U.Draw(now.." saved in slot "..st.slot..".")
    end,hint="Slots keep colours only, never your layout."})
    if not square then text("Slots keep colours only, never your layout.",x,521,w,34,12,"muted",CENTRE) end
end
function Mod.Reset()
    W.db.scale=1
    V.themeCode=nil
    U.Center()
    if apply(S.Preset(1)) then U.Draw("Classic at 100%. Your layout stays.") end
end
local function looks(x,y,w,by,bh)
    local square=U.Square()
    local half=(w-12)/2
    if square then
        choice("phone",x,y,half,210) choice("window",x+half+12,y,half,210)
    else
        choice("phone",x,y,half,168,false,true) choice("window",x+half+12,y,half,168,false,true)
    end
    local d=W.db.theme
    local sy,h=y+(square and 220 or 178),square and 40 or 46
    local sw=square and (w-10)/2 or w
    card(x,sy,sw,h,{r=13})
    text("Size",x+12,sy,80,h,14,"text",BOLD)
    local n=math.floor(W.Scale()*10+.5)
    K.Stepper("scale",x+sw-148,sy+(h-36)/2,140,36,n*10,{name="Size",lo=80,hi=120,post="%",size=16,step=function(q)
        W.db.scale=math.max(8,math.min(12,n+q))/10
        U.Draw()
    end})
    local hw=(w-8)/2
    local list={{"motion","Motion",d.motion~="off" and d.variant~="quiet",function()
            if d.motion~="off" and d.variant~="quiet" then d.motion="off"
            else d.motion="low" if d.variant=="quiet" then d.variant="full" end end
            M.Stop()
            U.Draw()
        end,"Off shows each change at once"},
        {"imp","Familiar",W.db.imp,function() W.db.imp=not W.db.imp U.Draw() end,"Your imp"},
        {"icon","Minimap",W.db.icon,function() W.db.icon=not W.db.icon W.Launcher() U.Draw() end,"A small minimap button that opens Wuber"}}
    for i,q in ipairs(list) do
        local tx=square and x+(i%2)*(sw+10) or x+((i-1)%2)*(hw+8)
        local ty=square and sy+math.floor(i/2)*46 or sy+54+math.floor((i-1)/2)*54
        K.Toggle(q[1],tx,ty,square and sw or hw,h,q[2],nil,q[3],q[4],q[5])
    end
    if square then btn("reset",x,by,120,bh,"Reset look","card",{size=13,act=Mod.Reset,hint="Back to Classic at 100%. Your layout stays."})
    else
        btn("reset",x+hw+8,sy+108,hw,h,"Reset look","card",{size=14,act=Mod.Reset,hint="Back to Classic at 100%. Your layout stays."})
        text("Themes never change your layout, and layouts never change your theme.",x+10,521,w-20,34,12,"muted",{wrap=true,al="c"})
    end
end
function pages.Studio()
    local st=state()
    st.open=true
    local square=U.Square()
    local x,y,w,bottom=U.Area(false)
    if not square then U.Title("Theme Studio",function() U.Sheet(nil) end) end
    local opts,at={},1
    for i,t in ipairs(TABS) do
        opts[i]={"tab-"..t[1],t[2],t[3],toTab(t[1])}
        if t[1]==st.tab then at=i end
    end
    K.Segment("studio",x,y,w,square and 30 or 36,opts,at)
    local top=y+(square and 40 or 46)
    local bh=square and 34 or 48
    local by=square and bottom-34 or 466
    local h=square and 66 or 62
    if st.tab=="themes" then themes(st,x,top,w,h) bar(st,x,w,by,bh)
    elseif st.tab=="colours" then colours(st,x,top,w,h) bar(st,x,w,by,bh)
    elseif st.tab=="slots" then slots(st,x,top,w,h,by,bh)
    else looks(x,top,w,by,bh) end
    U.Message((B.Active() and (B.OnDuty() and "Your shift" or "Your search").." keeps running behind this page.")
        or square and "Themes and layout are separate. Changing one keeps the other." or "")
end
