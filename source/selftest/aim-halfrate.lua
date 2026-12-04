-- Scenario "aim-halfrate" (engine 1.5.0, game 1.2.0): the plan solved every other frame
-- while the d-pad moves the circle anywhere on the pitch (throw.tune.halfRateM 9, the
-- Playdate's alone: docs/notes/performance.md "Engine 1.5"), and no stale plan thrown.
-- The circle starts 6 m out; the crank winds up, then the d-pad holds right through the
-- flick and past the release, so the circle is still moving on the frame the baton goes.
-- The check: frames were skipped while it moved (the half rate is on at 6 m), and the
-- plan the throw used is the plan for where the circle was at the release: solved again
-- from the scene's own question there, it gives the same release, power and line.
-- The plan is solved and skipped on alternate moving frames, so the release frame skips
-- its own solve in one of the two runs: "aim-halfrate" holds the d-pad from the flick,
-- "aim-halfrate-odd" from a frame earlier, and each says which kind its release frame was
-- (onSkip: the frame before it solved, so this one skipped, and the launch solved it).
-- Frames: 1 the circle moving (the arc may trail it by a frame), 2 in flight.
import "selftest/_throw"

local st = tw.selftest
local throw, plan = tw.scenes.throw, tw.plan

function st.halfRateScenario(lead, wantOnSkip)
local seen = {}
return st.throwScenario {
	gesture = "clock", -- the crank as a clock (throw.tune.gesture)
	setup = function(s)
		if throw.tune.halfRateM ~= 9 then error("throw.tune.halfRateM is " .. tostring(throw.tune.halfRateM)) end
		throw.aimAt(s, 0.4, 6.0)
		seen.skipped, seen.moving = 0, 0
	end,
	script = function(s)
		local steps = tw.input.swingSteps(s.sol.back, s.sol.release)
		local flick = steps[#steps]
		flick.hold = { "right" }
		if lead > 0 then table.insert(steps, #steps, { hold = { "right" }, n = lead }) end
		steps[#steps + 1] = { hold = { "right" }, n = 4 }
		steps[#steps + 1] = { n = 300 }
		return steps
	end,
	shots = {
		function(s)
			if s.mode == "aim" and s.markerMoving then
				seen.moving = seen.moving + 1
				if s.planSkipped then seen.skipped = seen.skipped + 1 end
				seen.lastSkipped = s.planSkipped
				return seen.moving == 3
			end
		end,
		function(s)
			if s.mode == "aim" and s.markerMoving then
				seen.moving = seen.moving + 1
				if s.planSkipped then seen.skipped = seen.skipped + 1 end
				seen.lastSkipped = s.planSkipped
			end
			if s.mode == "flight" and not seen.flight then
				seen.onSkip = seen.lastSkipped == false
				seen.flight = true
				-- the scene's question as it stood at the release, solved again afresh
				local q, fresh = s.planQ, {}
				plan.solve(q, fresh)
				seen.q = { q.tx, q.ty, s.markerX, s.markerY }
				seen.fresh = fresh
				return true
			end
		end,
	},
	maxFrames = 400,
	check = function(s)
		if seen.moving < 6 then return "the circle moved on only " .. seen.moving .. " aim frames" end
		if seen.skipped < 2 then return "no frame skipped its plan while the circle moved at 6 m (" .. seen.skipped .. ")" end
		local q, f, sol = seen.q, seen.fresh, s.sol
		if q[1] ~= q[3] or q[2] ~= q[4] then
			return string.format("the plan was for (%.3f, %.3f), the circle at (%.3f, %.3f)", q[1], q[2], q[3], q[4])
		end
		for _, k in ipairs { "release", "back", "speed", "swivel", "loft", "aimZ" } do
			if math.abs((sol[k] or 0) - (f[k] or 0)) > 1e-9 then
				return string.format("the thrown plan's %s %.6f, the circle's own %.6f", k, sol[k] or 0, f[k] or 0)
			end
		end
		if s.planDirty or s.planSkipped then return "the throw left a dirty plan" end
		if seen.onSkip ~= wantOnSkip then return "the release frame was not the run's kind: onSkip " .. tostring(seen.onSkip) end
		return nil, string.format("moving=%d skipped=%d onSkip=%s x=%.2f", seen.moving, seen.skipped,
			tostring(seen.onSkip), s.markerX)
	end,
}
end

st.scenarios["aim-halfrate"] = st.halfRateScenario(0, false)
