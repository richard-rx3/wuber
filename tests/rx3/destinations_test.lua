-- SPDX-License-Identifier: GPL-3.0-only
-- RX3 regression coverage adapted from Wuber's PR #1372 place_first_test.lua.
-- All observations use the actual World and injected protocol messages.
local T = ...
local cases = {
    {"Undercity",1458,500,500,"Ruins of Lordaeron",1420,632,675},
    {"Orgrimmar",1454,500,700,"Ragefire Chasm",1454,526,490},
    {"Dustwallow Marsh",1445,500,500,"Alcaz Prison",1445,754,139},
}
local function scene(a, town, gate, purse)
    local w=T.newWorld()
    local r=T.rider(w,T.TESTCHAR,{spot="Ratchet",money=purse or 5000000,faction="Horde"})
    T.settle(w)
    local W=r.W
    W.SetAdvanced(false)
    local function listing(who,j,copper)
        if not copper then return end
        w:addBot(who,{class="WARLOCK"})
        local f={a[1],a[j+1],a[j+2],a[j+3],copper,"","open",1,2,"",W.VERSION,"","","","Stormrage"}
        w:inject(who,"D~1~"..table.concat(f,"~"),"WHISPER",r)
        T.eq(W.drivers[W.Key(who)].dest,a[j],"driver location")
    end
    listing("City Lock",1,town)
    listing("Gate Lock",5,gate)
    local function offer()
        return W.Mod("UI.Rider.Confirm").Data({view="place",place=a[1]})
    end
    return w,r,W,offer
end
for _,a in ipairs(cases) do
    T.test("RX3 exact location preferred / "..a[1],function()
        local w,r,W,offer=scene(a,30000,10000)
        local plan=W.Booking.Plan(a[1]).drivers
        T.eq(#plan,2,"both drivers present")
        T.eq(plan[1].driver.dest,a[1],"first destination at 3g vs 1g gate")
        T.eq(plan[2].driver.dest,a[5],"entrance retained as fallback")
        local d=offer()
        T.eq(d.to,a[1],"where we land")
        T.eq(d.slot.max,30000,"price ceiling")
        T.clean(w)
    end)
    T.test("RX3 entrance only / "..a[5],function()
        local w,r,W,offer=scene(a,nil,10000)
        local d=offer()
        T.eq(d.title,W.Lf("Summon to %s", W.PlaceLabel(a[5])),"actual landing shown")
        T.eq(d.slot.lands,a[5],"click promises exact landing")
        T.eq(d.slot.max,10000,"price ceiling")
        T.clean(w)
    end)
end
local uc=cases[1]
for _,p in ipairs({{100000,10000,1,100000},{120000,10000,5,10000},{120000,130000,1,120000},{90000,10000,5,10000,50000}}) do
    T.test("RX3 agreed price / "..p[1].." vs "..p[2],function()
        local w,r,W,offer=scene(uc,p[1],p[2],p[5])
        local d=offer()
        T.eq(d.slot.lands,uc[p[3]],"affordable landing")
        T.eq(d.slot.max,p[4],"displayed price ceiling")
        T.clean(w)
    end)
end
T.test("RX3 free guild entrance does not inflate the quoted maximum",function()
    local w,r,W,offer=scene(uc,30000,50000)
    W.GuildRideWith=function(d) return d and (d.raw or d).key==W.Key("Gate Lock") end
    local d=offer()
    T.eq(d.to,uc[5],"free guild entrance retained")
    T.eq(d.slot.max,30000,"paid backup only")
    T.clean(w)
end)
T.test("RX3 replaced destination disarms an old click",function()
    local w,r,W,offer=scene(uc,30000,10000)
    W.UI.Show("home")
    w:advance(1)
    W.UI.state.wherePlace=uc[1]
    W.UI.RefreshNow()
    w:advance(3)
    local function click()
        local b=W.UI.SlotButtons().request
        T.ok(b,"available request button")
        local brect=T.H.rect(b)
        local x,y=brect.l+brect.w/2,brect.b+brect.h/2
        r:moveMouse(x,y)
        r:clickAt(x,y)
        w:advance(0.3)
    end
    W.drivers[W.Key("City Lock")].state="paused"
    click()
    T.eq(W.ride,nil,"no request when it changed before the click")
    w:advance(3)
    T.eq(offer().slot.lands,uc[5],"new landing available after refresh")
    click()
    T.eq(W.ride,nil,"no request before confirming the new landing")
    w:advance(1)
    r:clickOn(r.env.WuberRX3Pickup.live)
    w:advance(0.3)
    T.eq(W.ride and W.ride.dest,uc[5],"confirmation books the new landing")
    T.clean(w)
end)

-- Home shows the landing beside its quote. On the detailed page the pinned
-- payment strip keeps the landing visible even when the header scrolls away.
for _,p in ipairs({
    {30000,nil,"Exact","Undercity","3g"},
    {30000,10000,"Exact","Undercity","up to 3g"},
    {120000,10000,"Nearby entrance","Ruins of Lordaeron","1g"},
}) do
    T.test("RX3 pinned landing / "..p[3],function()
        local w,r,W,offer=scene(uc,p[1],p[2])
        W.UI.Show("home")
        w:advance(1)
        W.UI.state.wherePlace=uc[1]
        W.UI.RefreshNow()
        w:advance(3)
        local home=W.UI.state.screens.home.where
        T.eq(home.pay1:GetText(),p[3],"exact versus nearby and fallback")
        T.ok(home.go.sub:GetText():find(p[4],1,true),"landing beside price")
        T.ok(home.go.sub:GetText():find(p[5],1,true),"home fare")
        W.UI.Show("place",uc[1])
        w:advance(2)
        local s=W.UI.state.screens.confirm
        T.ok(s.pay:IsShown(),"pinned strip visible")
        T.ok(s.pay.text:GetText():find(p[3],1,true),"location class pinned")
        T.ok(s.pay.text:GetText():find(p[4],1,true),"landing pinned")
        T.ok(s.request.label:GetText():find(p[5],1,true),"price still pinned")
        T.ok(not s.pay.text:IsTruncated(),"whole route readable")
        T.clean(w)
    end)
end
