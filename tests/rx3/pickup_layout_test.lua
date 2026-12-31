-- SPDX-License-Identifier: GPL-3.0-only
-- Exercise every screen with measured font advances and real mouse hit tests.
local T = ...
local H = T.H
local E = assert(loadfile(T.dir .. "/layout/engine.lua"))(H)
local TL = dofile(T.dir .. "/../tools/preview/textlayout.lua")
for _, cfg in ipairs({ {1280,720,1}, {1920,1080,1}, {3440,1440,1.5}, {1024,768,1}, {1920,1080,1.25} }) do
	T.test("RX3 practice layout " .. cfg[1] .. "x" .. cfg[2] .. " at " .. cfg[3], function()
		local reset = E.tag({ Wuber = H.ADDONS.Wuber })
		local old, px, snap, size = H.textMetrics, TL.PX, TL.SNAP, TL.SIZE_SNAP
		local function check()
			local unit = 768 / cfg[3]
			H.textMetrics = TL
			TL.PX, TL.SNAP, TL.SIZE_SNAP = cfg[2] / unit, "round", "round"
			local w = T.newWorld()
			local r = T.rider(w, T.TESTCHAR, {simple=true, class="ROGUE", noPopups=true,
				screenW=unit*cfg[1]/cfg[2],screenH=unit,physH=cfg[2]})
			T.settle(w)
			r:slash("/wuber practice")
			local f = r.env.WuberRX3Pickup
			local hits = {}
			local function screen(title)
				w:advance(0.85)
				T.eq(f.title:GetText(), title, "current practice step")
				local issues, sc = E.check(r, {TL=TL})
				local seen = false
				for _, t in ipairs(sc.texts) do
					if t.text and t.text:find(title, 1, true) then seen = true end
				end
				T.ok(seen, "practice card measured")
				for _, item in ipairs(issues) do
					local s = item.what .. " " .. item.detail .. " " .. tostring(item.key)
					-- This modal must cover the phone, as it blocks real booking clicks.
					local overPhone = item.kind == "windows" and item.key == "WuberRX3Pickup over WuberFrame"
					if not overPhone and s:find("Pickup", 1, true) then
						hits[#hits+1] = title .. " " .. item.kind .. " " .. s
					end
				end
			end
			screen("Choose a landing")
			r:clickOn(f.alternate)
			screen("Ready for pickup?")
			r:clickOn(f.simulate)
			screen("Request sent")
			r:clickOn(f.simulate)
			screen("Driver on the way")
			r:clickOn(f.simulate)
			screen("Check the summon")
			r:clickOn(f.simulate)
			screen("Enter the fare")
			r:type(f.gold.edit, "1", false)
			r:clickOn(f.simulate)
			screen("Practice complete")
			r:clickOn(f.cancel)
			T.ok(not f:IsShown(), "closed by clicking")
			T.eq(#hits, 0, table.concat(hits, " | "))
			T.clean(w)
		end
		local ok, err = pcall(check)
		H.textMetrics, TL.PX, TL.SNAP, TL.SIZE_SNAP = old, px, snap, size
		reset()
		if not ok then error(err) end
	end)
end
