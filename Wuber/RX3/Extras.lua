-- SPDX-License-Identifier: GPL-3.0-only
-- Module: RX3.Extras
-- Wuber Eats (a practice order, with a tray), the bag checklist, trip notes,
-- Quiet tools and Help. The practice order never whispers, trades or pays, and
-- has nothing to do with the bag checklist, which keeps its own count.
local _, W = ...
W.Module("RX3.Extras", {"RX3.Pages","RX3.Art","RX3.Live","RX3.Network"})
local U, K, A, M, T, V, L, S, B, pages = W.UI, W.Kit, W.Art, W.Motion, W.Travel, W.view, W.Live, W.Services, W.Board, W.Pages
local text,btn,pic,card = K.Text,K.Btn,K.Pic,K.Card
local BOLD,BOLDC,HEAD,HEADC={b=true},{b=true,al="c"},{d=true},{d=true,al="c"}
local CENTRE,RIGHT,WRAP,WRAPC={al="c"},{al="r"},{wrap=true},{wrap=true,al="c"}
local function plural(n,one) return n.." "..one..(n==1 and "" or "s") end
local function foot(square,bottom) return square and bottom-34 or 466,square and 34 or 48 end

---------------------------------------------------------------------------
-- Wuber Eats
---------------------------------------------------------------------------
local PRICE,MOST,MAGE=15,6,"Miarosalind"
local MENU={{"water","Conjured Crystal Water","Level 55+. Ready now"},{"food","Conjured Cinnamon Roll","Level 55+. Made to order"}}
local function go(page,dir) V.eats.page=page U.dir=dir or 1 U.Draw() end
local function add(kind,d)
    local E=V.eats
    local n=E[kind]+d
    if n<0 then U.Message("None left to send back.") return end
    if n>MOST then U.Message("Six stacks is the most you can carry.") return end
    E[kind]=n
    M.Kick("bob "..kind,d*.3,d*16,"set",0)
    M.Kick("tray",d*.2,d*22,"set",0)
    U.Draw()
end
local function bag() go("bag") end
local function listing()
    local function order() go("order") end
    if U.Square() then
        K.Rect(22,132,180,180,"line",{layer="BACKGROUND",z=1})
        pic("gnome",23,133,178,178)
        pic("eats",218,128,172,86)
        text("1 Mage is conjuring",222,216,266,30,22,"text",HEAD)
        text("Food and water, brought to you. This is a practice listing, so nobody is contacted.",222,250,262,56,13,"muted",WRAP)
        for _,c in ipairs({{"Mage",30},{"Where",190},{"A stack",300}}) do text(c[1],c[2],326,100,18,12,"muted") end
        K.Rule(22,345,466)
        text(MAGE,30,346,150,44,15,"text",BOLD)
        text("In your zone",190,346,100,44,13,"text")
        A.Coin(308,368,8)
        text(PRICE.." silver",322,346,80,44,14,"warn",BOLD)
        btn("mage",412,352,76,32,"Order","accent",{size=13,act=order,hint="Build a practice order."})
        K.Rule(22,390,466)
        btn("bagopen",22,494,150,34,"Bag checklist","card",{size=13,act=bag,hint="Your own bags. Separate from the order."})
        U.Message("Practice. Your position stays private.")
        return
    end
    U.Title("Wuber Eats")
    pic("glow",58,42,260,260,"accent",{z=-6,alpha=.3,add=true})
    pic("gnome",110,94,156,156)
    pic("eats",104,214,168,84,nil,{z=1})
    text("1 Mage is conjuring",26,300,324,32,24,"text",HEADC)
    text("Food and water, brought to you.",26,330,324,20,13,"muted",CENTRE)
    btn("mage",26,360,324,64,"","card",{r=16,act=order,hint="Build a practice order.",draw=function()
        pic(nil,38,372,38,38,"pick",{file="circle"})
        text("M",38,372,38,38,20,"accent",HEADC)
        text(MAGE,88,370,140,22,16,"text",BOLD)
        text("In your zone. Water and food",88,391,178,18,12,"muted")
        A.Coin(272,381,8)
        text(PRICE,284,370,40,22,17,"warn",BOLD)
        text("a stack",268,391,54,18,12,"muted")
        pic("next",322,382,18,18,"accent")
    end})
    text("PRACTICE  ·  SIMULATED MAGE",26,432,324,20,12,"accent",BOLDC)
    btn("bagopen",26,466,324,48,"Bag checklist","card",{act=bag,hint="Your own bags. Separate from the order."})
    U.Message("No players are contacted. Your position stays private.")
end
-- A little hop for the stack you just added.
local function sample(kind,x,y,size)
    local t=A.Loose(kind,x,y,size)
    local move=K.Mover(t,0,0)
    M.Bind("bob "..kind,0,"release",function(v)
        move(x-size/2,y-size/2-math.abs(v)*3)
        t:SetRotation(-v*.25)
    end,.02)
end
local function order()
    local E=V.eats
    local n=E.water+E.food
    U.View("Order")
    U.Title("Your order",function() go("eats",-1) end)
    local function clear() E.water,E.food=0,0 U.Draw() end
    local function buy() go("done") end
    local function stepper(q,x,y,w,h,size)
        K.Stepper(q[1],x,y,w,h,E[q[1]],{name=q[2],lo=0,hi=MOST,size=size,step=function(d) add(q[1],d) end,
            less="Send one back",more="Conjure one more"})
    end
    if U.Square() then
        text(MAGE..", "..PRICE.." silver a stack",250,128,238,28,13,"muted",RIGHT)
        for i,q in ipairs(MENU) do
            local y=168+(i-1)*54
            card(22,y,466,48)
            sample(q[1],46,y+24,36)
            text(q[2],74,y+5,232,20,14,"text",BOLD)
            text(q[3],74,y+24,220,18,12,"muted")
            A.Coin(318,y+24,7)
            K.Num("cost "..q[1],E[q[1]]*PRICE,330,y,34,48,14,"warn",{al="l"})
            stepper(q,372,y+6,108,36,18)
        end
        card(22,284,466,150,{flat=true,col=K.Mix("bg","card",.6)})
        text(n>0 and "Your tray" or "Your tray is empty. Press + to conjure something",34,288,330,22,13,"text",BOLD)
        if n>0 then text(plural(n,"stack"),376,288,100,22,12,"muted",RIGHT) end
        K.Group(2,160,506,274,{clip=true},function() A.Tray(60,312,390,106,E,{water={46,192},food={46,246}}) end)
        text("Total",22,444,60,36,15,"text",BOLD)
        A.Coin(84,463,10)
        K.Num("sum",n*PRICE,100,444,46,38,24,"warn",{d=true,al="l"})
        text("silver, practice only",148,445,200,36,13,"muted")
        btn("bagopen",22,494,108,34,"Bag checklist","card",{size=12,act=bag,hint="Separate from this order."})
        btn("clear",136,494,84,34,"Clear tray","card",{size=12,off=n==0,act=clear,hint="Empty the tray."})
        btn("order",318,494,170,34,n>0 and "Order, "..n*PRICE.." silver" or "Add a stack first","gold",{size=14,off=n==0,act=buy,
            hint="Practice only. Nothing is sent or spent."})
    else
        text(MAGE,26,88,200,28,19,"text",BOLD)
        text("Mage, in your zone. "..PRICE.." silver a stack",26,114,240,18,12,"muted")
        A.Coin(298,103,11)
        K.Num("sum",n*PRICE,314,88,40,30,25,"warn",{d=true,al="l"})
        for i,q in ipairs(MENU) do
            local y=140+(i-1)*66
            card(26,y,324,60,{r=15})
            sample(q[1],52,y+30,42)
            text(q[2],76,y+10,158,20,13,"text",BOLD)
            text(q[3],76,y+30,156,18,12,"muted")
            stepper(q,236,y+10,108,40,20)
        end
        text(n>0 and "Your tray" or "Your tray is empty",26,276,200,20,13,"text",BOLD)
        text(n>0 and plural(n,"stack") or "Tap + to conjure something",150,276,200,20,12,"muted",RIGHT)
        card(26,298,324,156,{r=18,flat=true,col=K.Mix("bg","card",.6)})
        K.Group(9,80,358,378,{clip=true},function() A.Tray(44,330,288,110,E,{water={52,170},food={52,236}}) end)
        if n==0 then A.Imp("impT",188,420,.62,"shrug",{hit=false}) end
        btn("order",26,466,324,48,"","gold",{off=n==0,act=buy,hint="Practice only. Nothing is sent or spent.",draw=function(c)
            if n==0 then text("Add a stack first",30,466,316,45,15,c,BOLDC) return end
            local wide=K.Width("Order",15,BOLD)
            local bx=188-(wide+54)/2
            text("Order",bx,466,wide+4,45,15,c,BOLD)
            A.Coin(bx+wide+18,488.5,8)
            K.Num("sumB",n*PRICE,bx+wide+30,466,40,45,15,c,{al="l"})
        end})
        btn("bagopen",26,521,159,34,"Bag checklist","card",{size=13,act=bag,hint="Your own bags. Separate from this order."})
        btn("clear",191,521,159,34,"Clear tray","card",{size=13,off=n==0,act=clear,hint="Empty the tray."})
    end
    U.Message("Practice only. No whisper, trade or payment takes place.")
end
local function receipt(x,y,w)
    local E=V.eats
    local lines={}
    for _,q in ipairs(MENU) do if E[q[1]]>0 then lines[#lines+1]=q end end
    card(x,y,w,62+#lines*40,{r=16})
    for i,q in ipairs(lines) do
        local ly=y+10+(i-1)*40
        A.Item(q[1],x+26,ly+18,34)
        text(q[2],x+50,ly,w-130,36,14,"text",BOLD)
        text("×"..E[q[1]],x+w-76,ly,60,36,15,"accent",{b=true,al="r"})
    end
    local ty=y+14+#lines*40
    K.Rule(x+14,ty,w-28)
    text("Practice total",x+16,ty+4,140,36,14,"text",BOLD)
    A.Coin(x+w-62,ty+22,9)
    text((E.water+E.food)*PRICE,x+w-50,ty+4,38,36,19,"warn",HEAD)
end
local function done()
    local E=V.eats
    U.View("Practice done")
    local function edit() go("order",-1) end
    local function finish() V.eats={page="eats",water=1,food=0} U.dir=-1 U.Draw() end
    local pose=E.food>0 and "bread" or "water"
    U.Title("Practice done",edit)
    if U.Square() then
        if A.ImpOn() then A.Imp("impD",82,296,1.25,pose) else pic("gnome",32,180,110,110) end
        text("That’s the whole order",168,168,320,30,22,"text",HEAD)
        text("Nothing was sent or spent.",168,198,320,20,13,"muted")
        receipt(168,230,320)
        btn("editOrder",22,494,108,34,"Edit order","card",{size=13,act=edit})
        btn("finish",318,494,170,34,"Done","gold",{act=finish,hint="Clears this practice order."})
    else
        if A.ImpOn() then A.Imp("impD",188,196,1.06,pose) else pic("gnome",138,92,100,100) end
        text("That’s the whole order",26,206,324,32,24,"text",HEADC)
        text("Nothing was sent or spent.",26,236,324,20,13,"muted",CENTRE)
        receipt(26,268,324)
        btn("editOrder",26,466,118,48,"Edit order","card",{act=edit})
        btn("finish",156,466,194,48,"Done","gold",{act=finish,hint="Clears this practice order."})
    end
    U.Message("Practice orders never go into your trip history.")
end

---------------------------------------------------------------------------
-- The bag checklist. Real counts from your own bags, for a real handoff.
---------------------------------------------------------------------------
local function checklist()
    U.View("Bag checklist")
    U.Title("Bag checklist",function() go("eats",-1) end)
    local square=U.Square()
    local x,y,w,bottom=U.Area(true)
    local half=(w-12)/2
    if V.kind=="summon" then V.kind="water" end
    text("In your bags",x,y,200,22,13,"accent",BOLD)
    for i,q in ipairs({{"food","Food"},{"water","Water"}}) do
        local bx=x+(i-1)*(half+12)
        local on=V.kind==q[1]
        local n=W.Stock(q[1])
        btn("bag"..q[2],bx,y+26,half,62,"",on and "pick" or "card",{r=14,on=on,act=function() V.kind=q[1] U.Draw() end,
            hint="Counts single items, not stacks.",draw=function()
                A.Item(q[1],bx+30,y+55,38)
                text(q[2],bx+54,y+35,half-60,20,15,on and "accent" or "text",BOLD)
                text((n or "?").." in bags",bx+54,y+55,half-60,18,12,"muted")
            end})
    end
    card(x,y+100,w,52)
    text("Stacks you want",x+14,y+100,180,52,14,"text",BOLD)
    K.Stepper("want",x+w-130,y+107,120,40,V.stacks,{name="Stacks you want",lo=1,hi=6,size=19,
        step=function(d) V.stacks=math.max(1,math.min(6,V.stacks+d)) U.Draw() end})
    text("Meeting point",x,y+166,200,22,13,"accent",BOLD)
    text(V.place and V.place.name or "No place yet",x,y+186,w,30,19,"text",{d=true,min=13,name=true})
    btn("choose",x,y+222,half,36,"Choose place","card",{size=13,act=function() W.Search("","Eats") end,hint="Opens the list, then comes back here."})
    btn("here",x+half+12,y+222,half,36,"My location","card",{size=13,hint="Uses your zone. It’s never sent.",act=function()
        local p=T.Here()
        if p then V.place,V.query=p,p.name U.Draw() else U.Message("Your position is unavailable. Choose a place instead.") end
    end})
    text("Arrange the handoff yourself. This list is only for you.",x,y+270,w,20,13,"muted",CENTRE)
    local by,bh=foot(square,bottom)
    btn("refresh",x,by,half,bh,"Refresh bags","card",{act=function() U.Draw("Counted your bags again.") end,hint="Count your bags again."})
    btn("add",x+half+12,by,half,bh,"Add trip","accent",{act=function() V.role="Drive" W.Show("Record") end,hint="Adds a note to Trips."})
    U.Message("Private checklist. It isn’t part of any order.")
end
function pages.Eats()
    local page=V.eats.page
    if page=="order" then order() elseif page=="done" then done() elseif page=="bag" then checklist() else listing() end
end

---------------------------------------------------------------------------
-- Trips
---------------------------------------------------------------------------
function pages.Trips()
    local rows=W.journal
    local square=U.Square()
    local x,y,w,bottom=U.Area(true)
    U.Title("Trips")
    text(#rows>0 and plural(#rows,"note") or "No trips yet",x,y,200,24,16,"text",BOLD)
    text(W.db.keep and "Kept on this device" or "Kept until you reload",x+w-180,y,180,24,12,"muted",RIGHT)
    local step,rh=square and 38 or 52,square and 34 or 46
    local last=math.max(1,math.ceil(#rows/6))
    V.log=math.max(1,math.min(last,V.log or 1))
    if #rows==0 then
        A.Imp("impR",x+w/2,y+176,1.05,"wide")
        text("Nothing in the log",x,y+190,w,32,23,"text",HEADC)
        text("Add a note after a real trip. Practice rides and practice orders never write here.",x+w/2-140,y+222,280,42,13,"muted",WRAPC)
    end
    local got,spent=0,0
    for _,r in ipairs(rows) do
        if r.role=="Drive" then got=got+r.copper else spent=spent+r.copper end
    end
    for i=1,6 do
        local r=rows[(V.log-1)*6+i]
        if r then
            local ry=y+30+(i-1)*step
            local g=K.Group(x,ry,w,rh,nil,function()
                card(x,ry,w,rh,{r=12})
                text(r.place,x+12,ry+rh/2-19,w-140,20,14,"text",{b=true,name=true})
                text((r.role=="Drive" and "Drove" or "Rode")..", "..W.kinds[r.kind]:lower()..", "..date("%d %b %H:%M",r.at),x+12,ry+rh/2-1,w-130,18,12,"muted")
                text(r.copper>0 and W.Gold(r.copper) or "No fare",x+w-122,ry,110,rh,13,"accent",{b=true,al="r"})
            end)
            -- A note you just saved lands on top. The others make room for it.
            if V.log==1 then
                M.Run("trip",.3,i==1 and .34 or .1,function(k)
                    k=M.Out(k)
                    if i==1 then g.Move(x,ry-16*(1-k),k) else g.Move(x,ry-step*(1-k)) end
                end)
                if i==1 and M.Marked("trip") then A.Burst(3,x+w-50,ry+rh/2,M.Marked("trip")+.38) end
            end
        end
    end
    if #rows>0 then
        local ty=y+30+6*step
        text("Received "..W.Gold(got)..". Spent "..W.Gold(spent),x,ty,w-94,22,12,"muted",{min=11})
        if last>1 then
            local function turn(d) V.log=(V.log-1+d)%last+1 U.Draw() end
            btn("more",x+w-88,ty-1,88,24,"Page "..V.log.." of "..last,"hover",{size=12,r=12,act=function() turn(1) end,hint="The mouse wheel works too."})
            U.wheel=turn
        end
    end
    local by,bh=foot(square,bottom)
    local function privacy() U.Sheet("Privacy") end
    local function keep()
        W.HistoryPreference(not W.db.keep)
        U.Draw(W.db.keep and "Your last 25 notes stay on this device." or "Notes go when you reload or log out.")
    end
    local kept=W.db.keep and "Keep on device: on" or "Keep on device: off"
    local KEEP="Off by default. On keeps your last 25 notes."
    btn("clear",x,by,square and 84 or 110,bh,V.clear and "Really clear?" or "Clear",V.clear and "accent" or "card",{size=square and 12 or 13,min=11,off=#rows==0,
        act=function()
            if V.clear then W.ForgetTrips() V.clear=nil U.Draw("Trip notes cleared.")
            else V.clear=true U.Draw("Tap again to erase every note.") end
        end,hint="Erase these notes."})
    if square then
        btn("privacy",x+90,by,70,bh,"Privacy","card",{size=12,act=privacy,hint="What Wuber keeps, and for how long."})
        btn("retain",x+166,by,134,bh,kept,"card",{size=12,act=keep,hint=KEEP,on=W.db.keep})
        btn("add",x+306,by,w-306,bh,"Add trip","gold",{act=function() W.Show("Record") end,hint="A note for yourself. No names are saved."})
    else
        btn("add",x+122,by,w-122,bh,"Add trip","gold",{act=function() W.Show("Record") end,hint="A note for yourself. No names are saved."})
        btn("privacy",x,521,159,34,"Privacy","card",{size=13,act=privacy,hint="What Wuber keeps, and for how long."})
        btn("retain",x+165,521,159,34,kept,"card",{size=12,act=keep,hint=KEEP,on=W.db.keep})
    end
    U.Message("Manual notes only. Wuber can’t verify a payment.")
end

---------------------------------------------------------------------------
-- Quiet tools and Help. Both open on top and end nothing.
---------------------------------------------------------------------------
local ignoredPage=1
function pages.Quiet()
    local square=U.Square()
    local x,y,w=U.Area(true)
    U.Title("Quiet tools",function() U.Sheet(nil) end)
    local h,step=square and 44 or 50,square and 50 or 56
    K.Toggle("dnd",x,y,w,h,"Do not disturb","Pauses requests. Stays on next time",W.db.dnd,L.ToggleDnd)
    K.Toggle("quietMode",x,y+step,w,h,"Quiet mode","No light, sparks or hops. Words only",W.db.quiet,function()
        W.db.quiet=not W.db.quiet
        U.Draw()
    end)
    K.Toggle("imp",x,y+2*step,w,h,"Familiar","Your imp. Off shows a plain clock hand",W.db.imp,function()
        W.db.imp=not W.db.imp
        U.Draw()
    end)
    K.Toggle("filterRepeats",x,y+3*step,w,h,"Hide repeat ads","Repeated summon ads in public chat",L.Filtering(),L.ToggleFilter,
        "Only matching English summon ads. Whispers are never filtered. Off when you reload.")
    local top=y+4*step+6
    local list=S.Ignored()
    local per=square and 2 or 3
    local last=math.max(1,math.ceil(#list/per))
    ignoredPage=math.min(ignoredPage,last)
    text("Ignored until you reload",x,top,220,22,13,"accent",BOLD)
    if #list==0 then text("Nobody. Ignore a driver on Live drivers to hide them.",x,top+24,w,24,13,"muted",{min=12}) end
    for i=1,per do
        local who=list[(ignoredPage-1)*per+i]
        if who then
            local ry=top+26+(i-1)*42
            card(x,ry,w,38,{r=11})
            text((who:gsub("-"," ")),x+12,ry,w-110,38,14,"text",{b=true,name=true})
            btn("unignore"..i,x+w-78,ry+3,72,32,"Undo","hover",{size=13,act=function() S.Unignore(who) U.Draw("You’ll see them again in new results.") end,
                hint="Stop ignoring "..(who:gsub("-"," "))})
        end
    end
    if last>1 then
        local function turn(d) ignoredPage=(ignoredPage-1+d)%last+1 U.Draw() end
        btn("more",x+w-100,top-1,100,24,"Page "..ignoredPage.." of "..last,"hover",{size=12,r=12,act=function() turn(1) end})
        U.wheel=turn
    end
    U.Message(B.OnDuty() and "Your shift keeps running behind this page." or "Quiet tools never message anyone.")
end
function pages.Help()
    local square=U.Square()
    local x,y,w=U.Area(true)
    U.Title("Help",function() U.Sheet(nil) end)
    local rows={{"Find a driver","Pick a place, join the test channel, press the seal."},
        square and {"Read the line","Each block is a rider ahead. The gold block is you."}
            or {"Read the clock","Each rune is a driver’s wait in minutes. Gold is your pick."},
        {"Request","One click sends one whisper. They answer in WoW chat."},
        {"Drive","Warlocks set their line, confirm, then go online."}}
    if square then rows[1][2]="Pick a place, join the test channel, press Find drivers." end
    local h=square and 50 or 62
    for i,r in ipairs(rows) do
        local ry=y+(i-1)*(h+8)
        card(x,ry,w,h,{r=14})
        K.Fill(x+12,ry+h/2-15,30,30,square and 3 or 15,"pick")
        text(i,x+12,ry+h/2-15,30,30,18,"accent",HEADC)
        text(r[1],x+54,ry+h/2-(square and 19 or 25),w-66,20,14,"text",BOLD)
        text(r[2],x+54,ry+h/2-(square and 1 or 6),w-64,square and 18 or 32,12,"muted",square and nil or WRAP)
    end
    local by=y+4*(h+8)+4
    local half=(w-12)/2
    btn("practice",x,by,half,40,"Pickup lesson","accent",{size=13,act=function()
        if B.OnDuty() then U.Message("End your shift before practising.") return end
        W.Lesson()
    end,hint="The six-step practice pickup."})
    btn("privacy",x+half+12,by,half,40,"Privacy","card",{size=13,act=function() U.Sheet("Privacy") end,hint="What Wuber keeps, and for how long."})
    U.Message("Type /wuber to open, or /wuber layout to switch.")
end
