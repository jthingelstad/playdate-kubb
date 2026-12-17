-- The timed throw on the crank (the one throw, 2026-12-04: the web sweep rates, manual power). Pure: no playdate.*.
--
-- Three moments: the crank turned back winds the arm (one crank degree, one arm degree; the
-- arm stays where it is left), the swing starts, and a press of the D-pad, A or B releases.
-- Once started the arm sweeps forward at the thrower’s tempo (240°/s on Easy,
-- 400°/s otherwise) whatever the crank does. At the press the throw is a clean full flick from
-- the wound arm to where the sweep had reached (timedcrank.flick), fed to core/swing as
-- crank samples, so the throw scene launches swing.result as it always has and the
-- release's error is the player's timing alone.
--
-- What starts the swing is tune.start. Jamie chose "button" (2026-12-04, decision 6: "D-pad
-- starts it"): the right hand winds, the left thumb presses the D-pad to start the swing and
-- again to release; A and B do the same for a player who lets go of the crank first.
--   "button"   a press of the D-pad, A or B once wound; the next press releases (the one)
--   "forward"  the crank turned forward startDeg (10) or more in one go; a smaller forward
--              turn eases the arm off (tried, not chosen)
--   "stop"     the crank held still stopS seconds once wound past minBack (not chosen)
-- Under "button" a forward turn eases the arm off.
--
-- Arm degrees as core/swing counts them: 0 at the bottom of the turn (6 o'clock), the
-- backswing negative, the forward swing positive; `fwd` is the crank change times
-- swing.tune.forwardSign (forward positive).
--
--   T = timedcrank.new()
--   ev = timedcrank.update(T, fwd, dt, press, level)   once a frame; press: a release button went
--        down this frame. ev is nil, "start", "release", "letdown" or "late" (T.why says
--        why nothing was thrown: "pull", "early" or "late").
--   After "release": T.back, T.stop (degrees) for timedcrank.flick.
--   T.phase "idle" | "winding" | "swinging" (core/swing's names, so the HUD reads either)
--   T.arm, T.back as core/swing's: where the arm is drawn, and how far it was wound
--
-- The press is seen at the start of the frame after it happened, so it is judged at the
-- middle of the frame it fell in (t - dt / 2): an unbiased estimate, uniform within half a
-- frame (10 ms at 50 fps; the Playdate has no time stamp on a button).
import "core/tw"
import "core/swing"

local swing = tw.swing
local ceil, max, min, abs = math.ceil, math.max, math.min, math.abs

local timedcrank = {}

timedcrank.tune = {
	sweep = 400,       -- Standard and Hard, degrees a second
	easySweep = 240,
	maxBack = 175,
	minBack = 20,      -- a smaller wind lets the piece down instead of swinging
	cap = 180,         -- swept past 12 o'clock: let down (too late)
	flickDps = 1300,   -- the synthesized forward stroke: a steady full flick
	hz = 120,          -- synthesized samples a second
	windDeg = 3,       -- back this far from idle before it counts as winding
	start = "button",  -- what starts the swing: "button" | "forward" | "stop" (above)
	startDeg = 10,     -- "forward": the forward turn that starts the swing
	stopS = 0.25,      -- "stop": seconds held still
	stillDps = 20,     -- "stop": slower than this is still
}

function timedcrank.sweepFor(level)
	return level == "easy" and timedcrank.tune.easySweep or timedcrank.tune.sweep
end

function timedcrank.new()
	return { phase = "idle", arm = 0, back = 0, run = 0, runFrom = 0, still = 0, t = 0, stop = nil, why = nil }
end

function timedcrank.reset(T)
	T.phase, T.arm, T.back, T.run, T.runFrom, T.still, T.t, T.stop = "idle", 0, 0, 0, 0, 0, 0, nil
end

-- The swing starts from the arm as wound (or a short wind is let down).
local function start(T, level)
	if T.back < timedcrank.tune.minBack then
		timedcrank.reset(T)
		T.why = "pull"
		return "letdown"
	end
	T.sweep = timedcrank.sweepFor(level)
	T.phase, T.t, T.arm, T.why = "swinging", 0, -T.back, nil
	return "start"
end

function timedcrank.update(T, fwd, dt, press, level)
	local t = timedcrank.tune
	if dt <= 0 then return nil end
	local ph = T.phase
	if ph == "swinging" then
		T.t = T.t + dt
		local arm = -T.back + T.sweep * T.t
		T.arm = arm
		if press then
			local stop = -T.back + T.sweep * (T.t - dt / 2)
			if stop > t.cap then
				timedcrank.reset(T)
				T.why = "late"
				return "late"
			end
			if stop < 1 then
				timedcrank.reset(T)
				T.why = "early"
				return "letdown"
			end
			T.stop, T.phase = stop, "idle"
			return "release"
		end
		if arm > t.cap then
			timedcrank.reset(T)
			T.why = "late"
			return "late"
		end
		return nil
	end
	if ph == "idle" then
		if fwd < 0 then
			T.back = min(t.maxBack, T.back - fwd)
			if T.back >= t.windDeg then
				T.phase, T.run, T.still, T.why, T.stop = "winding", 0, 0, nil, nil
				T.arm = -T.back
			end
		elseif T.back > 0 then
			T.back = 0
		end
		return nil
	end
	-- winding
	if t.start == "button" and press then return start(T, level) end
	if fwd < 0 then
		T.back = min(t.maxBack, T.back - fwd)
		T.run = 0
	elseif fwd > 0 then
		if T.run == 0 then T.runFrom = T.back end
		T.run = T.run + fwd
		if t.start == "forward" and T.run >= t.startDeg then
			T.back = T.runFrom   -- the turn that starts the swing does not ease the arm off
			return start(T, level)
		end
		T.back = max(0, T.back - fwd)
	end
	if t.start == "stop" then
		if abs(fwd) / dt < t.stillDps then T.still = T.still + dt else T.still = 0 end
		if T.still >= t.stopS and T.back >= t.minBack then return start(T, level) end
	end
	T.arm = -T.back
	if T.back <= 0 then
		timedcrank.reset(T)
		return "letdown"
	end
	return nil
end

-- The throw as core/swing measures it: a clean full flick from `back` to `stop`, fed to
-- the swing state `sw` (reset first) at tune.flickDps in equal steps of at most 1/hz s,
-- then stopped there. Returns "release" with sw.result filled. `add(dt, delta)`, if
-- given, gets each sample as the raw crank change (the recorder's trace). A trace of a
-- wind under core/swing's startBackDeg (30; the timed throw takes 20 and up) cannot
-- replay through swing.replay, which never leaves idle under it, and the core is the
-- engine's: such a trace still carries its back and releaseAngle in its result, and the
-- scene marks every timed trace gesture = "timed" (docs/notes/throw.md "The timed throw").
function timedcrank.flick(sw, back, stop, add)
	local t = timedcrank.tune
	local sign = swing.tune.forwardSign
	swing.reset(sw)
	-- wound: core/swing's winding state with the arm at -back
	sw.phase, sw.arm, sw.back, sw.far, sw.n = "winding", -back, min(back, swing.tune.backswingMaxDeg), -back, 0
	if add then add(0.3, -sign * back) end
	local travel = back + stop
	local steps = max(2, ceil(travel / t.flickDps * t.hz))
	local d = travel / steps
	local dt = d / t.flickDps
	for i = 1, steps do
		if add then add(dt, sign * d) end
		local ev = swing.update(sw, sign * d, dt, true)
		if ev then return ev end
	end
	sw.far = stop
	-- two still samples end the flick for a trace's replay (core/swing's stop test averages
	-- speedWindow frames); the release itself trims them
	if add then add(dt, 0); add(dt, 0) end
	return swing.stop(sw)
end

tw.timedcrank = timedcrank
