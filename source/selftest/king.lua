-- Scenario "king": the circle on the king (the king arc, half past 3) and
-- the plan's clean throw, to
-- look at how the king is drawn (crown and groove) from the impact camera.
-- Frames: 1 the baton arriving, 2 just after, 3 at rest.
import "selftest/_throw"

local st = tw.selftest
local sawFlash = false
local function shot(want)
	return function(s, f)
		if s.burst.kind == "king" and s.burst.age < tw.render.burst.tune.flash then
			assert(not s.burst.inverted, "king flash with Reduce Flashing enabled")
			sawFlash = true
		end
		return want(s, f)
	end
end

st.scenarios.king = st.throwScenario {
	setup = function(s)
		-- Simulate the accessibility preference for this launch only.
		playdate.getReduceFlashing = function() return true end
		tw.scenes.throw.aimAt(s, 0, 4)
	end,
	script = function(s) return st.planned(s) end,
	shots = {
		shot(function(s) return s.mode == "flight" and tw.flight.progress(s.flight) >= 0.85 end),
		shot(function(s) return s.mode == "flight" and tw.flight.progress(s.flight) >= 1 end),
		shot(st.restShot(30)),
	},
	check = function(s)
		if not sawFlash then return "no king burst to check" end
		if not s.result then return "no result" end
	end,
}
