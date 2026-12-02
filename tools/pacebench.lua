-- The flight's pacing off the device (docs/notes/performance.md "Flight frame
-- pacing, 2026-12-02"). Plays core/bench's three match throws (a hit, a miss
-- and a drill) through the throw scene's flight loop on a virtual clock that
-- charges each physics step and each frame's draw what they cost on the
-- device, with the pacing of main (swingPeriod on every turning frame, no
-- after-physics estimate), with each of device/flightpace's two changes alone
-- and with both (the scene now), and prints per throw:
-- live flight frames, their mean and max frame time, release to rest, the
-- lowest pace, starved frames, physics steps and the final state's hash.
--
--   lua5.4 tools/pacebench.lua [--draw MS] [--after MS]
--
-- The device costs are measurements, the loop is a copy: the step costs are
-- the autobench's per kind of step (telemetry/2026-11-27, lone flight on),
-- the draw build 22's (a full frame 28 ms, a frame from the layer 19), the
-- update around the physics a guess (1 ms before, --after ms after; 2 by
-- default). The loop restates scenes/throw.lua's flightUpdate (the period and
-- budget come from device/flightpace itself; the half circle starts at the
-- first hit and turns for swingTime of shown time). It is a model: it ranks
-- the two pacings and checks the physics is untouched, and the device's
-- performance check is what measures them.
--
-- Every run must end on the same steps and the same hash as playback.finish:
-- the pacing decides when frames are shown, never what the physics does. The
-- tool exits non-zero if any differs.

local here = arg[0]:match("^(.*)/[^/]*$") or "."
local sourceDir = here .. "/../source"
local imported = {}
function import(name)
	if imported[name] then return nil end
	imported[name] = true
	return assert(loadfile(sourceDir .. "/" .. name .. ".lua"))()
end
import "core/bench"
import "core/match"
import "core/drill"
import "core/camera"
import "core/playback"
import "device/enginetune"
import "device/flightpace"
local bench, world, playback, flightpace, camera = tw.bench, tw.world, tw.playback, tw.flightpace, tw.camera

local opt = { draw = 28, layer = 19, before = 1, after = 2, post = 2 }
for i = 1, #arg do
	if arg[i] == "--draw" then opt.draw = tonumber(arg[i + 1]) end
	if arg[i] == "--after" then opt.after = tonumber(arg[i + 1]) end
end

-- throw.tune's pacing values (scenes/throw.lua), copied: the scene needs the Playdate to load
local T = { framePeriod = 0.040, swingPeriod = 0.060, tailPeriod = 0.100, minBudget = 0.003,
	estRise = 0.25, ahead = 50, refreshRate = 50, swingTime = 0.8 }

-- device ms per physics step by kind (autobench 2026-11-27, lone flight on)
local COST = { lone = 0.785, air = 2.864, ground = 6.502, multi = 10.941 }
local function stepCost(w)
	local c
	if w.loneStep == w.steps then c = "lone"
	elseif w.awakeCount >= 2 then c = "multi"
	elseif w.contacts > 0 then c = "ground"
	else c = "air" end
	return COST[c] / 1000
end

local function newWorld(t)
	local s = bench.matchSetup(t.projectile)
	local w = world.new { surface = "grass", pieces = tw.match.worldPieces(s) }
	local a = bench.matchThrow(t)
	if a.drill then
		local drill = tw.drill
		local sol = drill.solve(a.drill.markerX, a.drill.markerY, 0, {})
		local L = drill.launch(sol, { power = sol.band, smoothness = 1, tilt = 0 }, 0, {})
		world.launchDrill(w, s.kubb, sol.x, 0, L.swivel, L.loft, L.speed, L.noseDown, L.rollLand, L.spin, L.wobble)
	else
		world.launchBaton(w, a.x, a.y, a.swivel, a.loftDeg, a.speed, a.tumbleRate, a.tilt, s.batonId)
	end
	return w
end

-- a hash over every body's pose and velocity, printed to 17 digits (as source/perfbench.lua)
local function hash(w)
	local h = 7
	for i = 1, w.n do
		local b = w.bodies[i]
		local str = string.format("%.17g %.17g %.17g %.17g %.17g %.17g %.17g %.17g %.17g %.17g", b.x, b.y, b.z, b.qw, b.qx, b.qy, b.qz, b.vx, b.vy, b.vz)
		for k = 1, #str do h = (h * 31 + str:byte(k)) % 2147483647 end
	end
	return string.format("%08x", h)
end

-- One throw through the flight loop. pacing: "main" (swingPeriod on every
-- turning frame, nothing counted after the physics), "lever 1" (flightpace's
-- period), "lever 3" (flightpace's after-physics estimate) or "both" (the scene now).
local function play(t, pacing)
	local w = newWorld(t)
	local pb = playback.new(w, 1 / T.refreshRate)
	pb.v = 1
	local now, seen = 0, w.steps
	local function clock()
		if w.steps ~= seen then now = now + stepCost(w); seen = w.steps end
		return now
	end
	local st = flightpace.new()
	local drawEst, postEst = 0.018, 0.002
	local showTime, dt = 0, 1 / T.refreshRate
	local swingFrom, swinging = nil, false
	local frames, sum, max, minPace, starvedN, tailN = 0, 0, 0, 1, 0, 0
	local t0 = now
	for _ = 1, 100000 do
		local frameStart = now
		now = now + opt.before / 1000
		local tail = pb.calmFrom and showTime >= pb.calmFrom * pb.frameDt
		local budget
		local period
		if pacing == "main" or pacing == "lever 3" then
			period = tail and T.tailPeriod or (swinging and T.swingPeriod or T.framePeriod)
		else
			period = flightpace.period(st, T, swinging, pb.frames * pb.frameDt - showTime, pb.done, tail)
		end
		budget = flightpace.budget(st, period, now - frameStart, drawEst, postEst, T.minBudget)
		playback.advance(pb, budget, clock, (not tail) and T.ahead or nil)
		clock()
		local physEnd = now - frameStart
		local hitAt = pb.w.firstHit and pb.w.firstHit.t or nil
		local slow = playback.speed(showTime, hitAt)
		local pace = playback.pace(pb, showTime, dt)
		local speed = math.min(slow, pace)
		if pace < minPace then minPace = pace end
		local have = pb.frames * pb.frameDt
		local want = showTime + dt * speed
		if want > have and not pb.done and not tail then starvedN = starvedN + 1 end
		if tail then
			if pb.done then showTime = have end
		else
			showTime = math.min(want, have)
		end
		pb.frame = math.min(pb.frames, math.floor(showTime / pb.frameDt + 0.5))
		if not swingFrom and hitAt and showTime >= hitAt then swingFrom = hitAt end
		swinging = false
		if swingFrom then swinging = camera.smooth((showTime - swingFrom) / T.swingTime) < 1 end
		local landed = pb.done and showTime >= have
		now = now + opt.after / 1000
		local drawStart = now - frameStart
		now = now + ((swinging or not hitAt) and opt.draw or opt.layer) / 1000
		local drawEnd = now - frameStart
		now = now + opt.post / 1000
		local raw = now - frameStart
		if tail then tailN = tailN + 1 else
			frames, sum = frames + 1, sum + raw
			if raw > max then max = raw end
		end
		if landed then break end
		-- the next frame's estimates (throw.update)
		local post = raw - drawEnd
		postEst = postEst + (post - postEst) * ((post > postEst) and T.estRise or 0.25)
		local d = drawEnd - drawStart
		drawEst = drawEst + (d - drawEst) * ((d > drawEst) and T.estRise or 0.25)
		if pacing == "lever 3" or pacing == "both" then flightpace.after(st, drawStart - physEnd, T.estRise) end
		dt = math.min(raw, 0.1)
	end
	return { frames = frames, mean = sum / frames * 1000, max = max * 1000, rest = now - t0,
		minPace = minPace, starved = starvedN, tail = tailN, steps = pb.steps, hash = hash(w),
		short = st.turnShort, long = st.turnLong }
end

local bad = 0
print(string.format("draw %d ms (layer %d), update %d ms before the physics and %d after, display %d",
	opt.draw, opt.layer, opt.before, opt.after, opt.post))
for _, t in ipairs(bench.matchThrows) do
	local ref = newWorld(t)
	local rpb = playback.new(ref, 1 / T.refreshRate)
	playback.finish(rpb)
	local want = { steps = rpb.steps, hash = hash(ref) }
	print(string.format("%-6s playback.finish: %d steps, hash %s", t.name, want.steps, want.hash))
	for _, pacing in ipairs { "main", "lever 1", "lever 3", "both" } do
		local r = play(t, pacing)
		local same = r.steps == want.steps and r.hash == want.hash
		if not same then bad = bad + 1 end
		print(string.format("  %-7s live frames %3d, frame ms mean %.1f max %.1f; rest %.2f s; lowest pace %.2f; starved %d; tail %d; turning at 40/60 ms %d/%d; %d steps, hash %s%s",
			pacing, r.frames, r.mean, r.max, r.rest, r.minPace, r.starved, r.tail, r.short, r.long, r.steps, r.hash, same and "" or "  DIFFERS"))
	end
end
if bad > 0 then print(bad .. " runs differ from playback.finish"); os.exit(1) end
