-- Scenario "skid": the plan's clean throw (arc half past 3) at the circle on
-- bare ground 5 m out, past the king, on grass: the baton lands there and kicks on along the
-- lawn. Frames: 1 the landing,
-- 2 0.3 s later, 3 at rest. The check wants a kick of 0.15 to 2.5 m from the
-- first touch to the rest point. (skid-sand and skid-snow, the same throw on sand and
-- snow, went in game 1.5.0: since Kubb Engine 1.10 the Playdate plays grass alone.)
import "selftest/_throw"

local st = tw.selftest

function st.skidScenario(surface, minKick, maxKick)
	return st.throwScenario {
		-- the circle on bare ground 5 m out, the arc half past 3 (flatter than
		-- a base kubb's: at 3 o'clock it comes down steeply and stops on grass)
		setup = function(s)
			s.surface = surface
			tw.scenes.throw.aimAt(s, 0, 5)
			tw.scenes.throw.setArc(s, 75)
		end,
		script = function(s) return st.planned(s) end,
		shots = {
			function(s) local d = st.sinceContact(s); return d and d >= 0 end,
			function(s) local d = st.sinceContact(s); return d and d >= 0.3 end,
			st.restShot(30),
		},
		maxFrames = 400,
		check = function(s)
			local r = s.result
			if not r then return "no result" end
			local fc = r.firstContact
			if not fc or fc.with ~= "ground" then return "first contact " .. tostring(fc and fc.with) end
			if fc.y < 3.5 or fc.y > 6 then return string.format("landed at %.2f", fc.y) end
			local b = r.bodies.baton
			local kick = b.y - fc.y
			s.kick = kick
			if kick < minKick or kick > maxKick then
				return string.format("%s kick %.2f m, want %.1f to %.1f", surface, kick, minKick, maxKick)
			end
		end,
	}
end

-- (engine 1.5.0: the square arrival brings the baton down level and end on, not upright
-- and turning over, and it kicks on less: 0.26 m on grass where 1.4's went 1.5)
st.scenarios.skid = st.skidScenario("grass", 0.15, 2.5)
