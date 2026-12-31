-- SPDX-License-Identifier: GPL-3.0-only
-- RX3 independent regression checks, Dec 30 2026. Run from Wuber repository root
-- lua5.1 tests/run.lua --files=rx3/observations_test
-- Check the edge cases and the successful trades they must preserve.
local T = ...
local P = dofile(T.dir .. "/oldnew/lib.lua")(T)
local Rides = dofile(T.dir .. "/v3_slots_riding/setup.lua")(T).Rides
local function pair()
  local w = T.newWorld()
  local d, r = P.driver(w), P.rider(w)
  T.settle(w)
  d.W.Drive.SetOpt("autoTrade", false)
  Rides.tradeWindow(r)
  r.W.db.tipPct, r.W.db.autoLeave = 0, false
  P.open(w,d)
  P.knows(w,r,P.DRIVER)
  return w,d,r
end
T.test("RX3 balance below fare is blocked at request",function()
  local w,d,r = pair()
  r.player.money = 1
  local ride,why=r.W.RequestRide(r.W.Key(P.DRIVER))
  T.eq(ride,nil,"no ride")
  T.eq(why,"purse","balance check")
  T.clean(w)
end)
T.test("RX3 current driver stays eligible when the crew becomes empty",function()
  local w,d,r = pair()
  local ride=P.request(w,r,P.DRIVER)
  local stage=r.W.Mod("Net.Rides").heardStage
  local extra="Extra Guard"
  stage(ride.driverKey,{ride.id,"invited","",extra})
  T.ok(r.W.RideTrader(ride,extra),"crew initially eligible")
  stage(ride.driverKey,{ride.id,"arrived"})
  T.eq(ride.stage,"arrived","updated stage received")
  T.ok(r.W.RideTrader(ride,ride.driverKey),"driver still eligible")
  T.eq(r.W.RideTrader(ride,"Other Rider"),false,"unrelated person excluded")
  T.clean(w)
  T.eq(r.W.RideTrader(ride,extra),false,"former crew should be ineligible")
end)
for _, order in ipairs({"recorded","real","closeMoneyLine","old"}) do
  local function landed()
    local w,d,r=pair()
    if order~="recorded" then w.tradeOrder=order end
    P.request(w,r,P.DRIVER)
    P.reach(w,r,"ingroup")
    P.cast(w,d,P.RIDER)
    P.portal(w,P.CLICK1,P.CLICK2)
    P.takeSummon(w,r)
    P.reach(w,r,"arrived")
    return w,d,r
  end
  for _,api in ipairs({"normal","missing"}) do
    T.test("RX3 unrelated purse drop after empty trade / "..api.." / "..order,function()
      local w,d,r=landed()
      local ride=r.W.ride
      local before=d.player.money
      if api=="missing" then rawset(r.env,"GetPlayerTradeMoney",false) end
      T.eq(ride.price,10000,"1g fare")
      T.ok(w:openTrade(r,d),"open trade")
      w:advance(1.2)
      w:tradeAccept(d)
      w:tradeAccept(r)
      T.ok(not r.player.trade,"completed")
      w:advance(1)
      T.eq(ride.paid,nil,"before unrelated spending")
      r.player.money=r.player.money-10000
      r:fire("PLAYER_MONEY")
      w:advance(0.3)
      T.eq(d.player.money,before,"driver received no money")
      T.clean(w)
      T.eq(ride.paid,nil,"unrelated 1g spend should not settle fare")
    end)
  end
  T.test("RX3 unrelated gain after empty trade / "..order,function()
    local w,d,r=landed()
    local row=P.row(d,P.RIDER)
    local before=r.player.money
    rawset(d.env,"GetTargetTradeMoney",false)
    T.ok(w:openTrade(r,d),"open trade")
    w:advance(1.2)
    w:tradeAccept(d)
    w:tradeAccept(r)
    T.ok(not r.player.trade,"completed")
    w:advance(1)
    T.eq(row.paid or 0,0,"no payment yet")
    d.player.money=d.player.money+10000
    d:fire("PLAYER_MONEY")
    -- Recheck the completed trade as a delayed callback would.
    d.W.Drive.TradeDone(d.W.Drive.lastTrade)
    w:advance(0.6)
    T.eq(r.player.money,before,"rider paid nothing")
    T.eq(row.paid or 0,0,"unrelated gain should not settle fare")
    T.eq(d.W.Drive.session.copper,0,"no phantom earnings")
    T.clean(w)
  end)
  T.test("RX3 prompt fare counts even if amount reads zero / "..order,function()
    local w,d,r=landed()
    local ride,before=r.W.ride,d.player.money
    r.env.GetPlayerTradeMoney=function() return 0 end
    rawset(d.env,"GetTargetTradeMoney",false)
    T.ok(w:openTrade(r,d),"open trade")
    w:advance(1)
    w:typeTradeMoney(r.player,1,0,0)
    w:advance(0.2)
    w:tradeAccept(r)
    w:tradeAccept(d)
    w:advance(1.5)
    T.eq(d.player.money,before+10000,"driver received 1g")
    T.eq(ride.paid,10000,"reader fallback counted once")
    T.eq(d.W.Drive.session.copper,10000,"driver fallback counted once")
    T.clean(w)
  end)
end
