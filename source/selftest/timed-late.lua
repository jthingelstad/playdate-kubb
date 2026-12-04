-- Scenario "timed-late": the timed throw's misses throw nothing and say why. The crank
-- winds and starts the swing, and nothing is pressed: past 12 o'clock it is let down with
-- TOO LATE: PRESS SOONER in the hint. Then a wind and a press before the bottom of the
-- turn: TOO EARLY. Frames: 1 TOO LATE, 2 TOO EARLY.
import "selftest/_throw"

local st = tw.selftest
local lateSeen, earlySeen

local function script(s)
	local sign = tw.swing.tune.forwardSign
	return {
		{ crank = -sign * 4, n = 25 },    -- 100 back
		{ press = { "a" } },              -- the swing starts
		{ n = 60 },                       -- 1.2 s: past 12 o'clock
		{ n = 10 },
		{ crank = -sign * 4, n = 25 },
		{ press = { "a" } },
		{ n = 3 },
		{ press = { "a" } },              -- the arm at about -70: too early
		{ n = 20 },
	}
end

st.scenarios["timed-late"] = st.throwScenario {
	gesture = "timed",
	script = script,
	shots = {
		function(s) if s.hintText == "TOO LATE: PRESS SOONER" then lateSeen = true; return true end end,
		function(s) if s.hintText == "TOO EARLY" then earlySeen = true; return true end end,
	},
	maxFrames = 300,
	check = function(s)
		if s.throws ~= 0 then return "a throw was made" end
		if not lateSeen or not earlySeen then return "late " .. tostring(lateSeen) .. ", early " .. tostring(earlySeen) end
	end,
}
