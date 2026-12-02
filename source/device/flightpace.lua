-- How long a flight frame is and how much of it the physics gets (the throw
-- scene's pacing, docs/notes/throw.md "Playback"; docs/notes/performance.md
-- "Flight frame pacing, 2026-12-02"). Pure: no playdate.*; the scene passes
-- its clock readings in and tests/lua/test_flightpace.lua and tools/pacebench.lua
-- run the same code on the desktop.
--
-- Nothing here touches the physics: the world steps the same steps to the same
-- rest whatever budget a frame gives it (core/playback.advance only decides
-- when to stop stepping this frame). What changes is when frames are shown.
--
-- 1. The period. A flight frame is throw.tune.framePeriod (40 ms). While the
--    camera's half circle turns, every frame is a full draw, so the scene gave
--    those frames swingPeriod (60 ms) to leave the physics its time
--    (2026-11-14). Build 22 on the device (2026-11-29) showed that the 8 m base
--    ran at 51.6 ms a frame with no frame starved: the physics was filling 60 ms
--    frames to compute up to throw.tune.ahead (1 s) past the picture, time the
--    picture did not need yet. So a turning frame gets swingPeriod only while the
--    physics is behind: its recorded lead over the picture under `enter` seconds,
--    until it is back over `leave` (the gap keeps the period from flipping
--    every frame). core/playback.pace starts slowing the picture at a lead of
--    paceTune.horizon (0.4 s), so `enter` sits a little above it.
-- 2. The budget. The physics gets the period less what the frame spends on
--    everything else: the update so far, the draw and the display (estimated
--    from the frames before, as before), and now also the update's own work
--    after the physics (the picture's poses, bursts, knocks and camera), which
--    no estimate counted, so the drill's frames ran over 40 ms by about that.
import "core/tw"

local flightpace = {}

flightpace.tune = {
	enter = 0.5,  -- s of recorded lead under which a turning frame is behind (swingPeriod)
	leave = 0.7,  -- s of lead over which it is caught up again (framePeriod)
	fall = 0.25,  -- the after-physics estimate follows a faster frame by this share of the step
}

function flightpace.new()
	return {
		behind = false,  -- the physics is behind the picture (hysteresis on the lead)
		afterEst = 0,    -- s the update takes after the physics (estimated per frame)
		turnShort = 0,   -- this throw's turning frames given framePeriod (the physics ahead)
		turnLong = 0,    -- and given swingPeriod (behind): the performance check prints both
	}
end

-- Reset for a new throw (keeps the estimate: the work is the scene's, not the throw's).
function flightpace.reset(st)
	st.behind = false
	st.turnShort, st.turnLong = 0, 0
end

-- The period of this flight frame. t: throw.tune (framePeriod, swingPeriod,
-- tailPeriod); swinging: the half circle is turning; lead: seconds recorded
-- past the picture; done: the physics has reached rest; tail: the calm tail.
function flightpace.period(st, t, swinging, lead, done, tail)
	if tail then return t.tailPeriod end
	local k = flightpace.tune
	if done then
		st.behind = false   -- nothing left to compute: no frame needs to be longer
	elseif st.behind then
		if lead >= k.leave then st.behind = false end
	elseif lead < k.enter then
		st.behind = true
	end
	if swinging then
		if st.behind then
			st.turnLong = st.turnLong + 1
			return t.swingPeriod
		end
		st.turnShort = st.turnShort + 1
	end
	return t.framePeriod
end

-- The physics' budget for this frame: the period less the update so far
-- (used), the draw and display estimates and the after-physics estimate,
-- never under minBudget.
function flightpace.budget(st, period, used, drawEst, postEst, minBudget)
	local b = period - used - drawEst - postEst - st.afterEst
	if b < minBudget then b = minBudget end
	return b
end

-- Fold in the last frame's after-physics time d (s): up by rise of the step,
-- down by tune.fall of it (as the scene's draw estimate: the budget errs short).
function flightpace.after(st, d, rise)
	if d < 0 then d = 0 end
	local e = st.afterEst
	st.afterEst = e + (d - e) * ((d > e) and rise or flightpace.tune.fall)
end

tw.flightpace = flightpace
