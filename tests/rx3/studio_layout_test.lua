-- SPDX-License-Identifier: GPL-3.0-only
-- The five Studio pages, with real font advances and pointer hits.
local T = ...
local H = T.H
local E = assert(loadfile(T.dir .. "/layout/engine.lua"))(H)
local TL = dofile(T.dir .. "/../tools/preview/textlayout.lua")
for _, cfg in ipairs({ {1280,720,1}, {1920,1080,1}, {3440,1440,1.5}, {1024,768,1}, {1920,1080,1.25} }) do
	T.test("RX3 Studio layout " .. cfg[1] .. "x" .. cfg[2] .. " at " .. cfg[3], function()
		local reset = E.tag({ Wuber = H.ADDONS.Wuber })
		local old = H.textMetrics
		local function check()
			local unit = 768 / cfg[3]
			H.textMetrics = TL
			TL.PX, TL.SNAP, TL.SIZE_SNAP = cfg[2] / unit, "round", "round"
			local w = T.newWorld()
			local r = T.rider(w, T.TESTCHAR, {simple=true, class="ROGUE", noPopups=true,
				realm = cfg[1] == 3440 and "CAMWOW US2 Realm 1 Normal" or "", faction = "Alliance",
				prepare = function(env)
					if cfg[1] == 1024 then
						env.GetCurrentRegion = function() return 110 end
						env.UnitFactionGroup = function() return nil end
					end
				end,
				screenW=unit*cfg[1]/cfg[2],screenH=unit,physH=cfg[2]})
			w:advance(12)
			local function click(button)
				local p = H.rect(button)
				r:moveMouse(p.l + p.w/2, p.b + p.h/2)
				r:clickAt(p.l + p.w/2, p.b + p.h/2)
				w:advance(0.4)
			end
			local setup = r.env.WuberRX3Welcome
			click(setup.next)
			click(setup.studio)
			local panel = r.env.WuberRX3Studio
			local hits = {}
			panel.words:SetText(cfg[1] == 1024 and "ivory" or "sunset")
			click(panel.build)
			for i=1,5 do
				if i == 5 then click(panel.tab1) click(panel.mix) else click(panel["tab" .. i]) end
				if i == 2 then click(panel.mine) end
				if i == 4 then click(panel.export) end
				T.eq(panel.page, i, "visible step")
				local issues, sc = E.check(r, {TL=TL})
				local found = 0
				for _, t in ipairs(sc.texts) do
					if t.text and t.text:find("Theme Studio", 1, true) then found = found + 1 end
				end
				T.ok(found > 0, "card measured")
				for _, item in ipairs(issues) do
					local s = item.what .. " " .. item.detail .. " " .. tostring(item.key)
					if s:find("Studio", 1, true) then hits[#hits+1] = i .. " " .. item.kind .. " " .. s end
				end
			end
			click(panel.cancel)
			T.ok(not panel:IsShown(), "finished by clicking")
			T.eq(#hits, 0, table.concat(hits, " | "))
			T.clean(w)
		end
		local ok, err = pcall(check)
		H.textMetrics = old
		reset()
		if not ok then error(err) end
	end)
end
