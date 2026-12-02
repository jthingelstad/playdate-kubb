-- device/flightpace: the flight frame's period and the physics' budget, and
-- the rule behind both: the budget a frame gives the physics never changes
-- the physics (the same steps to the same rest, bit for bit).
import "device/flightpace"
import "core/bench"
import "core/match"
import "core/playback"
local flightpace, playback, world, bench = tw.flightpace, tw.playback, tw.world, tw.bench

local T = { framePeriod = 0.040, swingPeriod = 0.060, tailPeriod = 0.100 }

test("flightpace: a turning frame is long only while the physics is behind", function()
	local st = flightpace.new()
	local k = flightpace.tune
	expect.eq(flightpace.period(st, T, true, 0.1, false, false), T.swingPeriod, "behind")
	expect.eq(flightpace.period(st, T, true, k.leave - 0.01, false, false), T.swingPeriod, "still behind under leave")
	expect.eq(flightpace.period(st, T, true, k.leave, false, false), T.framePeriod, "caught up at leave")
	expect.eq(flightpace.period(st, T, true, k.enter + 0.01, false, false), T.framePeriod, "ahead over enter")
	expect.eq(flightpace.period(st, T, true, k.enter - 0.01, false, false), T.swingPeriod, "behind again under enter")
	expect.eq(st.turnLong, 3, "turning frames at swingPeriod")
	expect.eq(st.turnShort, 2, "turning frames at framePeriod")
	expect.eq(flightpace.period(st, T, false, 0.0, false, false), T.framePeriod, "not turning")
	expect.eq(flightpace.period(st, T, true, 0.0, true, false), T.framePeriod, "physics done")
	expect.eq(flightpace.period(st, T, true, 0.0, false, true), T.tailPeriod, "calm tail")
	flightpace.reset(st)
	expect.eq(st.turnLong + st.turnShort, 0, "reset clears the counts")
	expect.eq(st.behind, false, "reset")
end)

test("flightpace: the budget counts the work after the physics", function()
	local st = flightpace.new()
	expect.near(flightpace.budget(st, 0.040, 0.001, 0.025, 0.002, 0.003), 0.012, 1e-12)
	for _ = 1, 40 do flightpace.after(st, 0.002, 0.25) end
	expect.near(st.afterEst, 0.002, 1e-6, "follows a steady 2 ms")
	expect.near(flightpace.budget(st, 0.040, 0.001, 0.025, 0.002, 0.003), 0.010, 1e-6)
	expect.eq(flightpace.budget(st, 0.040, 0.030, 0.025, 0.002, 0.003), 0.003, "never under the minimum")
	flightpace.after(st, -1, 0.25)
	expect.truthy(st.afterEst >= 0, "a negative reading counts as none")
end)

-- core/bench's three match throws, stepped to rest once in one go and once in
-- frames of varying budgets and look-ahead caps on a fake clock: the same
-- steps, recorded frames and final state, bit for bit.
local function launch(t)
	local s = bench.matchSetup(t.projectile)
	local w = world.new { surface = "grass", pieces = tw.match.worldPieces(s) }
	local a = bench.matchThrow(t)
	if a.drill then
		local sol = tw.drill.solve(a.drill.markerX, a.drill.markerY, 0, {})
		local L = tw.drill.launch(sol, { power = sol.band, smoothness = 1, tilt = 0 }, 0, {})
		world.launchDrill(w, s.kubb, sol.x, 0, L.swivel, L.loft, L.speed, L.noseDown, L.rollLand, L.spin, L.wobble)
	else
		world.launchBaton(w, a.x, a.y, a.swivel, a.loftDeg, a.speed, a.tumbleRate, a.tilt, s.batonId)
	end
	return w
end
local function state(w)
	local p = {}
	for i = 1, w.n do
		local b = w.bodies[i]
		p[i] = string.format("%a %a %a %a %a %a %a %a %a %a", b.x, b.y, b.z, b.qw, b.qx, b.qy, b.qz, b.vx, b.vy, b.vz)
	end
	return table.concat(p, "|")
end

test("flightpace: no frame budget changes the physics", function()
	import "core/drill"
	for _, t in ipairs(bench.matchThrows) do
		local ref = playback.new(launch(t), 1 / 50)
		playback.finish(ref)
		local w = launch(t)
		local pb = playback.new(w, 1 / 50)
		local now, seen = 0, w.steps
		local function clock()
			if w.steps ~= seen then now = now + 0.001 * (1 + (w.steps * 7) % 5); seen = w.steps end
			return now
		end
		local i = 0
		while not pb.done do
			i = i + 1
			local budget = ({ 0.003, 0.010, 0.027, 0.006, 0.050 })[i % 5 + 1]
			local ahead = (i % 3 == 0) and nil or 10 + (i % 7) * 6
			playback.advance(pb, budget, clock, ahead)
			pb.frame = math.min(pb.frames, pb.frame + 1 + i % 2)
		end
		expect.eq(pb.steps, ref.steps, t.name .. " steps")
		expect.eq(pb.frames, ref.frames, t.name .. " recorded frames")
		expect.eq(state(w), state(ref.w), t.name .. " state at rest")
		expect.truthy(i > 20, t.name .. " was played in many frames")
	end
end)
