-- SPDX-License-Identifier: GPL-3.0-only
-- Every animated moment in Wuber RX3, as something a test or a picture can replay.
-- ready() brings the page to rest, act() starts the move, times are seconds after it.
return function(H)
    local LINE="Hi, still summoning to Ratchet?"
    local function prepare(env)
        env.RegisterStateDriver=function(b) b:Show() end
        env.UnregisterStateDriver=function() end
    end
    local function open(layout,class,look)
        local w=H.NewWorld({frameStep=.01})
        local r=w:addClient("Emil Rider",{class=class or "ROGUE",prepare=prepare,spot="Ratchet",faction="Horde",
            shards=12,screenW=1280,screenH=720})
        for _,name in ipairs({"Mira Dusk","Brenna Coalhand","Osric Vane","Tam Hollow","Talia Fernway","Kell Marrow"}) do
            w:addBot(name,{class="WARLOCK",faction="Horde"})
        end
        w.frameStep=.1
        w:advance(4)
        r.env.JoinChannelByName("WuberRX3PvE")
        w:advance(1)
        w.frameStep=.01
        local W=r.W
        W.db.layout=layout
        if look then look(W) end
        W.view.place=W.Travel.Find("Ratchet")
        W.view.query="Ratchet"
        local c={w=w,r=r,W=W,U=W.UI}
        function c.click(id)
            local b=assert(c.U.controls[id],id.." on "..tostring(c.U.sheet or c.U.tab))
            -- The pointer is on the button, as a hand would have it, so hover and light are real.
            local q=H.rect(b)
            r:moveMouse(q.l+q.w/2,q.b+q.h/2)
            assert(r:clickOn(b)==b,id)
            assert(#w.errors==0,table.concat(w.errors,"\n"))
            return b
        end
        function c.hold(id)
            local b=assert(c.U.controls[id])
            local q=H.rect(b)
            assert(r:moveMouse(q.l+q.w/2,q.b+q.h/2)==b)
            c.held=b
            b:GetScript("OnMouseDown")(b,"LeftButton")
        end
        function c.drop() c.held:GetScript("OnMouseUp")(c.held,"LeftButton") end
        function c.wait(s)
            w.frameStep=.05
            w:advance(s)
            w.frameStep=.01
        end
        function c.open(what) r:slash("/wuber"..(what and " "..what or "")) c.wait(1.2) end
        function c.reply(name,queue,minutes)
            local query
            for _,l in ipairs(w.addonLog) do if l.chatType=="CHANNEL" then query=l.text end end
            r:fire("CHAT_MSG_ADDON","RX3PV460",query..":"..queue..":"..minutes,"WHISPER",name)
        end
        function c.find(all)
            c.open()
            c.click("findLive")
            c.wait(1.5)
            if all then
                c.reply("Mira Dusk",0,3) c.wait(.6)
                c.reply("Brenna Coalhand",2,3) c.wait(.6)
                c.reply("Osric Vane",4,2) c.wait(7.8)
            end
        end
        function c.shift()
            c.open("duty Ratchet")
            for _,id in ipairs({"queueMore","queueMore","paceMore","confirmReady"}) do c.click(id) end
            c.wait(1.2)
        end
        local token=1000
        function c.ask(name)
            local id
            for i,p in ipairs(W.Travel.places) do if p.name=="Ratchet" then id=i end end
            token=token+1
            r:fire("CHAT_MSG_ADDON","RX3PV460",token..":"..id,"CHANNEL",name,"",0,r.env.GetChannelName("WuberRX3PvE"),"WuberRX3PvE",0)
            r:fire("CHAT_MSG_WHISPER",LINE,name)
        end
        return c
    end
    local lock="WARLOCK"
    local scenes={
        {id="find",title="Find drivers: the seal rises, the portal opens and turns",
            ready=function(c) c.open() end,act=function(c) c.click("findLive") end,times={.04,.10,.20,.40,.80,1.20}},
        {id="answer",title="First driver answers: runes turn into minutes, the imp lands and points",
            ready=function(c) c.find() end,act=function(c) c.reply("Brenna Coalhand",2,3) end,times={.06,.12,.20,.30,.45,1.20}},
        {id="pick",title="Pick a driver: the hand, the gold marker and the row mark move together",
            ready=function(c) c.find(true) end,act=function(c) c.click("row3") end,times={.03,.08,.14,.22,.35,.90}},
        {id="request",title="Request: the light flies to Your request",
            ready=function(c) c.find(true) end,act=function(c) c.click("request1") end,times={.05,.15,.28,.40,.52,.90}},
        {id="tab",title="Tabs: the mark stretches across and the tab picture plays once",
            ready=function(c) c.open() end,act=function(c) c.click("Drive") end,times={.04,.10,.18,.30,.60,1.10}},
        {id="eatstab",title="Eats tab: the sign swings",
            ready=function(c) c.open() end,act=function(c) c.click("Eats") end,times={.06,.15,.30,.45,.70,1.10}},
        {id="sheet",title="Theme Studio opens on top",
            ready=function(c) c.open() end,act=function(c) c.click(c.U.controls.gear and "gear" or "Studio") end,times={.03,.08,.14,.22,.35,.80}},
        {id="ride",title="Quick ride: the island widens and its portal spins",
            ready=function(c) c.open() end,act=function(c) c.click(c.U.controls.summon and "summon" or "quickRide") end,times={.04,.12,.25,.45,.70,1.00}},
        {id="line",title="Riders ahead: the dial, the numbers and the line follow plus",
            class=lock,ready=function(c) c.shift() end,act=function(c) c.click("queueMore") end,times={.03,.08,.14,.22,.35,.80}},
        {id="confirm",title="I'm ready: a disc spreads from the tap and the check draws itself",
            class=lock,ready=function(c) c.open("duty Ratchet") end,act=function(c) c.click("confirmReady") end,times={.03,.07,.11,.16,.25,.80}},
        {id="online",title="Go online: the light flies up to the island",
            class=lock,ready=function(c) c.shift() end,act=function(c) c.click("online") end,times={.05,.15,.28,.40,.52,.90}},
        {id="rider",title="A rider asks: the card arrives, the badge pops and the imp hops",
            class=lock,ready=function(c) c.shift() c.click("online") c.wait(3) end,
            act=function(c) c.ask("Talia Fernway") end,times={.06,.14,.24,.32,.45,1.20}},
        {id="ended",title="Shift ended: the totals count up",
            class=lock,ready=function(c) c.shift() c.click("online") c.wait(65) c.ask("Talia Fernway") c.wait(2) end,
            act=function(c) c.click("endShift") end,times={.05,.15,.25,.40,.60,1.00}},
        {id="tray",title="Order: the stack is thrown onto the tray and the total rolls",
            ready=function(c) c.open("eats") c.click("mage") c.wait(1.2) end,act=function(c) c.click("foodMore") end,times={.05,.12,.20,.30,.45,1.00}},
        {id="switch",title="Studio > Layout: the switch slides",
            ready=function(c) c.open("studio") c.click("tab-looks") c.wait(1.2) end,act=function(c) c.click("icon") end,times={.03,.07,.12,.18,.30,.70}},
        {id="cheer",title="Tap the imp: he jumps and cheers",
            ready=function(c) c.open() end,act=function(c) c.click("imp") end,times={.05,.12,.20,.32,.48,1.00},phone=true},
        {id="press",title="Press and hold, then let go",
            ready=function(c) c.open() end,act=function(c) c.hold("findLive") end,at={[.20]=function(c) c.drop() end},times={.02,.05,.15,.24,.30,.70}},
        {id="tabpress",title="Press and hold a tab: its picture dips",phone=true,
            ready=function(c) c.open() end,act=function(c) c.hold("Trips") end,at={[.20]=function(c) c.drop() end},times={.02,.05,.15,.24,.30,.70}},
    }
    return scenes,open
end
