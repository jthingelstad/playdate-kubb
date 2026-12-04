-- Scenario "timed-aim": the circle moved with the d-pad while the crank winds, 6 m out
-- (the plan solved every other frame while it moves: throw.tune.halfRateM), then the swing
-- started and thrown. Starting the swing lets the circle go and makes any solve the moving
-- skipped, so the targets on the bar through the swing are the ones the throw is judged
-- against (launch has nothing left to solve). Frames: 1 the swing, 2 in flight.
import "selftest/_throw"

local st = tw.selftest
local throw = tw.scenes.throw
local seen = {}

st.scenarios["timed-aim"] = st.throwScenario {
	gesture = "timed",
	setup = function(s) throw.aimAt(s, 0.4, 6.0) end,
	script = function(s)
		local steps = tw.input.swingSteps(s.sol.back, s.sol.release)
		-- the d-pad held right through the wind and its pause, up to the press that starts it
		for i = 1, #steps do
			local x = steps[i]
			if x.press then break end
			if x.crank or x.n then x.hold = { "right" } end
		end
		steps[#steps + 1] = { n = 300 }
		return steps
	end,
	shots = {
		function(s)
			if s.timed.phase == "swinging" then
				seen.moved = seen.moved or s.markerX > 0.45
				seen.swing = { s.dial.powerLo, s.dial.powerHi, s.dial.releaseLo, s.dial.releaseHi }
				seen.stale = s.planDirty or s.planSkipped or s.planStale
				return s.timed.arm > 0
			end
		end,
		function(s)
			if s.mode == "flight" then
				seen.launch = { s.sol.powerLo, s.sol.powerHi, s.sol.releaseLo, s.sol.releaseHi }
				return true
			end
		end,
	},
	maxFrames = 600,
	check = function(s)
		if not seen.moved then return "the circle did not move" end
		if seen.stale then return "a solve was still pending while it swung" end
		for i = 1, 4 do
			if math.abs(seen.swing[i] - seen.launch[i]) > 1e-9 then
				return string.format("target %d on the bar %.3f, judged against %.3f", i, seen.swing[i], seen.launch[i])
			end
		end
		return nil, string.format("circle at %.2f", s.last and s.last.markerX or s.markerX)
	end,
}
