-- The timed throw on the crank (device/timedcrank): wind, start, release, and the flick
-- core/swing measures.
import "device/timedcrank"
import "core/swing"
local timed, swing = tw.timedcrank, tw.swing

local DT = 1 / 50

-- a fresh state with the start rule `how` ("forward" by default), restored after
local function with(how, fn)
	local was = timed.tune.start
	timed.tune.start = how or "forward"
	local ok, err = pcall(fn, timed.new())
	timed.tune.start = was
	if not ok then error(err, 0) end
end

-- wind `deg` back over `frames` frames
local function wind(T, deg, frames)
	local ev
	for _ = 1, frames do ev = timed.update(T, -deg / frames, DT, false) or ev end
	return ev
end

test("timedcrank: the numbers are the web's and the iPhone's", function()
	local t = timed.tune
	expect.eq(t.sweep, 400)
	expect.eq(t.maxBack, 175)
	expect.eq(t.minBack, 20)
	expect.eq(t.cap, 180)
	expect.eq(t.flickDps, 1300)
	expect.eq(t.hz, 120)
	expect.eq(t.start, "button", "Jamie, 2026-12-04: the D-pad starts it")
end)

test("timedcrank: the crank back winds the arm, and it stays where it is left", function()
	with("forward", function(T)
		wind(T, 90, 30)
		expect.eq(T.phase, "winding")
		expect.near(T.back, 90, 1e-9)
		expect.near(T.arm, -90, 1e-9)
		for _ = 1, 50 do timed.update(T, 0, DT, false) end
		expect.eq(T.phase, "winding", "held still: still wound")
		expect.near(T.back, 90, 1e-9)
		wind(T, 300, 10)
		expect.eq(T.back, 175, "capped at maxBack")
	end)
end)

test("timedcrank: forward past startDeg starts the swing from the arm as wound", function()
	with("forward", function(T)
		wind(T, 120, 20)
		expect.eq(timed.update(T, 6, DT, false), nil, "6 forward: easing off")
		expect.near(T.back, 114, 1e-9)
		expect.eq(timed.update(T, 6, DT, false), "start", "12 forward in one go starts it")
		expect.eq(T.phase, "swinging")
		expect.near(T.back, 120, 1e-9, "the start turn does not ease the arm off")
	end)
end)

test("timedcrank: the sweep is 400 a second and the press is judged mid-frame", function()
	with("forward", function(T)
		wind(T, 100, 20)
		timed.update(T, 12, DT, false)
		-- 25 frames: 0.5 s swept, 200 degrees, the arm at +100
		for _ = 1, 24 do expect.eq(timed.update(T, 30, DT, false), nil) end
		expect.eq(timed.update(T, 0, DT, true), "release")
		expect.near(T.stop, -100 + 400 * (0.5 - DT / 2), 1e-9)
		expect.near(T.back, 100, 1e-9)
	end)
end)

test("timedcrank: too early, too late and too short throw nothing", function()
	with("forward", function(T)
		wind(T, 100, 20)
		timed.update(T, 12, DT, false)
		expect.eq(timed.update(T, 0, DT, true), "letdown")
		expect.eq(T.why, "early")
		expect.eq(T.phase, "idle")
	end)
	with("forward", function(T)
		wind(T, 100, 20)
		timed.update(T, 12, DT, false)
		local ev
		for _ = 1, 50 do ev = timed.update(T, 0, DT, false); if ev then break end end
		expect.eq(ev, "late", "swept past 12 o'clock")
		expect.eq(T.why, "late")
	end)
	with("forward", function(T)
		wind(T, 15, 5)
		expect.eq(timed.update(T, 12, DT, false), "letdown")
		expect.eq(T.why, "pull")
	end)
end)

test("timedcrank: the other start rules", function()
	with("stop", function(T)
		wind(T, 90, 10)
		local ev
		for i = 1, 20 do
			ev = timed.update(T, 0, DT, false)
			if ev then expect.eq(i, 13, "a quarter second still"); break end
		end
		expect.eq(ev, "start")
	end)
	with("button", function(T)
		wind(T, 90, 10)
		expect.eq(timed.update(T, 30, DT, false), nil, "forward eases off, never starts")
		expect.near(T.back, 60, 1e-9)
		expect.eq(timed.update(T, 0, DT, true), "start")
		for _ = 1, 10 do timed.update(T, 0, DT, false) end
		expect.eq(timed.update(T, 0, DT, true), "release", "the next press releases")
	end)
end)

test("timedcrank: the flick gives core/swing the back and stop as given, full and steady", function()
	local sw = swing.new()
	local n, sum = 0, 0
	local ev = timed.flick(sw, 110, 75, function(dt, d) n = n + 1; sum = sum + d end)
	expect.eq(ev, "release")
	local r = sw.result
	expect.near(r.back, 110, 1e-9)
	expect.near(r.releaseAngle, 75, 1e-9)
	expect.near(r.flickDps, 1300, 1e-6)
	expect.near(r.flickFrac, 1, 1e-9)
	expect.near(r.smoothness, 1, 1e-9)
	expect.eq(r.how, "stopped")
	-- the recorder's samples: the wind-up and the flick, raw crank sign
	expect.near(sum * swing.tune.forwardSign, 75, 1e-9)
	expect.eq(n, 1 + math.ceil(185 / 1300 * 120) + 2)
end)

test("timedcrank: the recorded flick replays as thrown (core/swing.replay)", function()
	local sw, samples = swing.new(), {}
	timed.flick(sw, 110, 75, function(dt, d) samples[#samples + 1] = dt; samples[#samples + 1] = d end)
	local ev, r = swing.replay(samples)
	expect.eq(ev, "release")
	expect.near(r.back, 110, 1e-9)
	expect.near(r.releaseAngle, 75, 1e-6)
	expect.near(r.flickDps, 1300, 1e-6)
end)

test("timedcrank: a wind under core/swing's start (20 to 29) throws live but cannot replay", function()
	local sw, samples = swing.new(), {}
	expect.eq(timed.flick(sw, 25, 60, function(dt, d) samples[#samples + 1] = dt; samples[#samples + 1] = d end), "release")
	expect.near(sw.result.back, 25, 1e-9, "the live throw")
	expect.eq(swing.replay(samples), nil, "swing.replay never leaves idle under startBackDeg (the trace says gesture timed)")
end)

test("timedcrank: a flick to 12 o'clock is core/swing's sky ball", function()
	local sw = swing.new()
	expect.eq(timed.flick(sw, 90, 180), "release")
	expect.eq(sw.result.how, "sky")
end)

-- Pinned from the web game's tests/fixtures/timed-throw.csv. The web has event
-- timestamps; the Playdate judges a press at the midpoint of its frame.
test("timedcrank: the web's reference releases", function()
	local here = arg[0]:match("^(.*)/[^/]*$") or "."
	local file <close> = assert(io.open(here .. "/../fixtures/timed-throw.csv"))
	expect.eq(file:read("l"), "case,backDegrees,elapsedSeconds,outcome,stopDegrees")
	local count = 0
	for row in file:lines() do
		local name, back, elapsed, outcome, stop = row:match("^([^,]+),([^,]+),([^,]+),([^,]+),([^,]*)$")
		assert(name, "invalid timed-throw example: " .. row)
		back, elapsed = assert(tonumber(back)), assert(tonumber(elapsed))
		with("button", function(T)
			wind(T, back, 1)
			local event = timed.update(T, 0, DT, true)
			if outcome ~= "pull" then
				expect.eq(event, "start", name)
				local dt = 1 / 64
				expect.eq(timed.update(T, 0, elapsed - dt / 2, false), nil, name)
				event = timed.update(T, 0, dt, true)
			end
			if outcome == "release" then
				expect.eq(event, outcome, name)
				expect.near(T.back, back, 1e-9, name)
				expect.near(T.stop, assert(tonumber(stop)), 1e-9, name)
			else
				expect.eq(event, outcome == "late" and "late" or "letdown", name)
				expect.eq(T.why, outcome, name)
			end
		end)
		count = count + 1
	end
	expect.truthy(count > 0, "the reference gives at least one throw")
end)

test("timedcrank: only Easy slows the forward sweep, set once per throw", function()
	local T = timed.new()
	for _, level in ipairs { "easy", "hard", "easy", "standard" } do
		local speed = level == "easy" and 240 or 400
		timed.update(T, -90, DT, false, level)
		expect.near(T.back, 90)
		expect.eq(timed.update(T, 0, DT, true, level), "start")
		for _ = 1, 24 do timed.update(T, 0, DT, false) end
		expect.near(T.arm, speed * 24 * DT - 90)
		expect.eq(timed.update(T, 0, DT, true), "release")
		expect.near(T.stop, speed * 24.5 * DT - 90)
		timed.reset(T)
	end
end)

-- Build 27 reference throws. Keep the crank's effect on elevation, its
-- existing sideways pull and the neutral wrist spiral at SPIN 0.
test("timedcrank: early, centred and late releases keep the Playdate trajectories", function()
	import "core/throwplan"
	local plan = tw.plan
	for _, k in ipairs { "baton", "kubb" } do
		local baton = k == "baton"
		local sol = plan.solve({ projectile = k, px = 0, py = 0, tx = 0, ty = baton and 8 or 6,
			release = baton and plan.arcFor("baton", 8) or plan.arcFor("drill"),
			meter = plan.meter(), surface = "grass", spin = 0, aimZ = baton and plan.aimZFor("kubb") or nil }, {})
		for delta = -1, 1 do
			local sw = swing.new()
			expect.eq(timed.flick(sw, sol.back, sol.release + 12 * delta), "release")
			local l = plan.launch(sol, sw.result, { projectile = k, tilt = 0, spin = 0 }, {})
			expect.eq(l.releaseV, delta)
			expect.near(l.loft, baton and 22 + 2.5 * delta or 47 + 1.783333 * delta, 0.001)
			expect.near(l.swivel, -delta * (baton and 0.034918 or 0.012378), 0.00001)
			expect.near(l.speed, baton and 10.08767 or 7.18370, 0.001)
			if not baton then expect.near(l.spin, 3) end
		end
	end
end)
