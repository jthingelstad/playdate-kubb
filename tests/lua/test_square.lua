-- Engine 1.5.0 on the Playdate: the square arrival reaches the crank's throw and the
-- computer's (device/batonhand, scenes/throw's fire). The real pieces staying off is
-- tests/lua/test_corepieces.lua (engine 1.7.0: every faithful switch).
--
-- The square arrival (kubb-engine docs/notes/throw.md "The square arrival"): on for a
-- person's Easy, Standard and Hard meters and the club and pro computers, off for the
-- Kid meter and the kid and beginner computers. Its baton leaves the hand leaning
-- (plan.launch's L.tip, an action's tip) and the plan turns it so it arrives level;
-- launched upright, it would arrive mid-turn.
import "device/enginetune"
import "device/batonhand"
import "core/world"
import "core/throwplan"
import "core/autothrow"
import "core/bench"
local world, body, collide, plan, autothrow, batonhand = tw.world, tw.body, tw.collide, tw.plan, tw.autothrow,
	tw.batonhand

local CLEAN = { back = 0, releaseAngle = 0, flickFrac = 1, smoothness = 1, shake = 0, pull = 1, how = "stopped" }

-- the plan scenes/throw makes for a person's baton at a kubb d m straight ahead on meter m
local function solveAt(d, m)
	return plan.solve({ projectile = "baton", px = 0, py = 0, tx = 0, ty = d,
		release = plan.arcFor("baton", d), meter = plan.meter(m), surface = "grass", spin = 0,
		aimZ = plan.aimZFor("kubb") }, {})
end

-- a clean throw on the plan, launched as fire does (or with the plan's own hand only,
-- as before 1.5): how far the baton is off level (|cos| of its axis from upright, 0
-- level) when its leading end reaches the kubb's near face
local function arrival(d, m, upright)
	local sol = solveAt(d, m)
	CLEAN.back, CLEAN.releaseAngle = sol.back, sol.release
	local L = plan.launch(sol, CLEAN, { projectile = "baton", tilt = 0, spin = 0 }, {})
	local h, fwd, tip = batonhand.of(sol, L)
	if upright then tip = sol.handTip end
	local w = world.new { surface = "grass", stakes = false, pieces = {} }
	local b = world.launchBaton(w, 0, 0, L.swivel, L.loft, L.speed, L.tumble, L.tilt, "baton", h, fwd, tip)
	local B, K = body.kinds.baton, body.kinds.kubb
	local lead = B.hl + B.r + K.hx
	for _ = 1, 4000 do
		world.step(w)
		if b.y >= d - lead then break end
	end
	return math.abs(b.r33), sol, L
end

test("square: on for a person's Easy, Standard and Hard meters, off for the Kid meter", function()
	for _, m in ipairs { "easy", "standard", "hard" } do
		expect.eq(plan.squareFor(plan.meter(m)), true, m)
	end
	expect.eq(plan.squareFor(plan.meter("kid")), false, "kid meter")
	expect.eq(plan.squareFor(plan.levels.club), true, "club computer")
	expect.eq(plan.squareFor(plan.levels.pro), true, "pro computer")
	expect.eq(plan.squareFor(plan.levels.beginner), false, "beginner computer")
	expect.eq(plan.squareFor(plan.levels.kid), false, "kid computer")
end)

test("square: the hand takes the launch's lean, else the plan's own", function()
	local sol = { handZ = 1.1, handFwd = 0, handTip = 0 }
	local h, fwd, tip = batonhand.of(sol, { tip = 0.6 })
	expect.eq(h, 1.1); expect.eq(fwd, 0); expect.eq(tip, 0.6)
	h, fwd, tip = batonhand.of(sol, {})
	expect.eq(tip, 0, "no lean: the plan's hand")
	h, fwd, tip = batonhand.of(nil, nil)
	expect.eq(h, nil); expect.eq(fwd, nil); expect.eq(tip, nil)
	h, fwd, tip = batonhand.of(nil, { tip = 0.3 })
	expect.eq(h, nil, "no plan: the feet"); expect.eq(tip, 0.3)
end)

test("square: a clean crank throw on the Standard meter arrives level (upright it would not)", function()
	for _, d in ipairs { 5, 6, 8 } do
		local off, sol, L = arrival(d, "standard")
		expect.eq(sol.square, true, "a square plan at " .. d)
		expect.near(L.tip, sol.squareTip, 1e-9, "the launch leans as planned at " .. d)
		expect.truthy(off < 0.1, string.format("level at %d m (%.2f)", d, off))
		local was = arrival(d, "standard", true)
		expect.truthy(was > 0.4, string.format("upright it arrives mid-turn at %d m (%.2f)", d, was))
	end
	for _, m in ipairs { "easy", "hard" } do
		local off = arrival(6, m)
		expect.truthy(off < 0.1, string.format("level at 6 m on %s (%.2f)", m, off))
	end
end)

test("square: the arc's range is the solved launch's carry, short of the target", function()
	-- scenes/throw's replan (s.arcR) and arcLaunch: a square plan at a piece keeps sol.dist
	-- the target's distance but solves its line to where the leading end meets the face;
	-- the solved launch's own carry to sol.aimZ lands there in sol.flightT
	local flight = tw.flight
	for _, d in ipairs { 3, 5, 8 } do
		local sol = solveAt(d, "standard")
		local r, T = flight.carry(sol.speed, math.rad(sol.loft), sol.handZ - sol.aimZ, flight.tune.dragK.baton)
		expect.near(T, sol.flightT, 1e-3, "the carry's time is the plan's at " .. d)
		local short = sol.dist - (sol.handFwd or 0) - r
		expect.truthy(short > 0.15 and short < 0.22, string.format("short of the target by %.3f at %d m", short, d))
	end
end)

test("square: the Kid meter's baton leaves as before 1.5", function()
	for _, d in ipairs { 3, 6 } do
		local _, sol, L = arrival(d, "kid")
		expect.eq(sol.square, nil, "no square plan at " .. d)
		expect.eq(L.tip, nil, "no lean at " .. d)
		local _, _, tip = batonhand.of(sol, L)
		expect.eq(tip, sol.handTip, "the plan's own hand at " .. d)
	end
end)

test("square: the club and pro computers' batons carry their lean; kid and beginner none", function()
	local st = tw.bench.matchSetup("baton")
	for _, lv in ipairs { "kid", "beginner", "club", "pro" } do
		local a = autothrow.choose(st, autothrow.rng(7), 1, lv)
		if a.plan and a.plan.square then
			expect.truthy(type(a.tip) == "number", lv .. ": a square plan's action has its tip")
			-- autoFire copies a.tip into the launch; fire's hand then is autothrow.launch's
			local _, _, tip = batonhand.of(a.plan, { tip = a.tip })
			expect.eq(tip, a.tip, lv)
		else
			expect.eq(a.tip, nil, lv .. ": no square plan, no tip")
		end
		if lv == "club" or lv == "pro" then
			expect.eq(a.plan.square, true, lv .. " plans square")
		else
			expect.eq(a.plan.square, nil, lv .. " plans as before")
		end
	end
end)
