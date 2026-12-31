-- SPDX-License-Identifier: GPL-3.0-only
-- Opt-in. See docs/RX3-TESTING.md. Each client loads its own addon tree.
local T = ...
local stockDir = os.getenv("RX3_STOCK_DIR")
if not stockDir or stockDir == "" then return end
local version = assert(os.getenv("RX3_STOCK_VERSION"), "set RX3_STOCK_VERSION")
local testDir = os.getenv("RX3_TEST_DIR") or T.H.ADDONS.Wuber

for _, stockRole in ipairs({ "driver", "rider" }) do
	T.test("RX3 mixed versions " .. version .. " as " .. stockRole, function()
		local methods = setmetatable({}, { __index = T })
		local function loadRole(role)
			return function(w, name, o)
				local stock = role == stockRole
				o.addonDirs = { Wuber = stock and stockDir or testDir }
				local c = T[role](w, name, o)
				if stock then
					T.eq(c.W.VERSION, version, "stock " .. role)
				else
					-- The simulator reads this flag for GetAddOnMetadata.
					c.testBuild = true
					T.eq(c.W.WireVersion(), "4.2.3-dev", "test " .. role)
				end
				return c
			end
		end
		methods.driver, methods.rider = loadRole("driver"), loadRole("rider")
		local P = dofile(T.dir .. "/oldnew/lib.lua")(methods)
		local w = T.newWorld()
		local d, r = P.driver(w), P.rider(w)
		T.settle(w)
		r.W.db.autoLeave = false
		d.W.Drive.SetOpt("autoTrade", false)
		P.open(w, d)
		P.knows(w, r, P.DRIVER)
		P.request(w, r, P.DRIVER)
		P.reach(w, r, "ingroup")
		P.cast(w, d, P.RIDER)
		P.portal(w, P.CLICK1, P.CLICK2)
		P.takeSummon(w, r)
		P.reach(w, r, "arrived")
		-- The simulator traces the thank-you whisper back to a registered addon
		-- folder. Keep the normal chat rules active for both external trees.
		local dirs = T.H.ADDONS
		local stock, test = dirs.RX3Stock, dirs.RX3Test
		dirs.RX3Stock, dirs.RX3Test = stockDir, testDir
		local ok, err = pcall(P.pay, w, d, r, 10000, true)
		dirs.RX3Stock, dirs.RX3Test = stock, test
		if not ok then error(err) end
		T.ok(r.W.ride and r.W.ride.paid, "rider sees the fare as paid")
		T.clean(w)
	end)
end
