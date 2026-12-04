-- Scenario "timed-throw": the timed throw (docs/notes/throw.md "The timed throw"): the
-- crank winds into the power target, A starts the swing and A again releases it on the
-- release target's centre, and the baton takes a base kubb down. Frames: 1 aiming (the bar
-- with its targets), 2 wound inside the power target (PRESS!, the knob on the stripes),
-- 3 the swing on its way up (PRESS ON THE MARK!), 4 at rest (ON ON STEADY), 5 aiming again
-- (the last throw's notches on the bar).
import "selftest/_throw"

local st = tw.selftest
local woundPrompt, swingPrompt

st.scenarios["timed-throw"] = st.throwScenario {
	gesture = "timed",
	script = function(s) return st.planned(s) end,
	shots = {
		function(s, f) return f == 3 end,
		function(s)
			local T = s.timed
			if T.phase == "winding" and T.back >= s.sol.powerLo + 1.5 then woundPrompt = s.promptText; return true end
		end,
		function(s)
			local T = s.timed
			if T.phase == "swinging" and T.arm > 0 then swingPrompt = s.promptText; return true end
		end,
		st.restShot(30),
		function(s) return s.mode == "aim" and s.throws == 1 end,
	},
	maxFrames = 500,
	check = function(s)
		if woundPrompt ~= "PRESS!" then return "wound into the power target the prompt was " .. tostring(woundPrompt) end
		if swingPrompt ~= "PRESS ON THE MARK!" then return "swinging the prompt was " .. tostring(swingPrompt) end
		local r = s.swing.result
		if math.abs(r.flickDps - tw.timedcrank.tune.flickDps) > 1e-6 or r.smoothness < 1 - 1e-9 then
			return string.format("the flick %.0f deg/s, smoothness %.3f", r.flickDps, r.smoothness)
		end
		if math.abs(s.lastStop - s.sol.release) > 0.01 then
			return string.format("released at %.2f, the plan's %.2f", s.lastStop, s.sol.release)
		end
		if s.vPower ~= 0 or s.vRelease ~= 0 or not s.vSteady then
			return string.format("verdicts %s %s %s", tostring(s.vPower), tostring(s.vRelease), tostring(s.vSteady))
		end
		local res = s.result
		local down = 0
		for _, id in ipairs(res.toppled) do if id:match("^b%d$") then down = down + 1 end end
		if down < 1 then return "no base kubb down: " .. table.concat(res.toppled, ",") end
		return nil, string.format("back=%.0f/%.0f-%.0f stop=%.1f down=%d", s.lastBack, s.sol.powerLo, s.sol.powerHi,
			s.lastStop, down)
	end,
}
