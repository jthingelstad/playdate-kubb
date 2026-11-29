-- device/enginetune: the engine plays the Playdate switches off (docs/notes/performance.md
-- "Engine 0.13 on the device"), and what they do to core/match's raising by side.
import "device/enginetune"
import "core/match"
local cpu, cmatch, et = tw.cpu, tw.match, tw.enginetune

test("enginetune: the Playdate at pro raises apart; club and beginner as the engine has them", function()
	expect.eq(cpu.raising.pro, "apart")
	expect.eq(cpu.raising.club, "apart")
	expect.eq(cpu.raising.beginner, "first")
	expect.eq(cpu.raisePolicy("pro"), "apart")
	-- kept: the advice for a person, and the pro's attacking plays
	expect.eq(cpu.advice, "par")
	expect.eq(cpu.tune.line.pro, 1)
	expect.eq(cpu.tune.depth.pro, 1)
end)

test("enginetune: a person's sides named in raising win over the advice", function()
	local m = cmatch.new { start = { year = 2026, month = 11, day = 21, hour = 12, min = 0 }, mode = "Vs Playdate",
		cpu = { "B" }, raising = { A = et.autoRaising } }
	expect.eq(cmatch.raisePolicy(m, "A"), "apart")
	expect.eq(type(cmatch.raisePolicy(m, "B")), "function")
	m.raising = nil
	expect.eq(cmatch.raisePolicy(m, "A"), "par")
end)

test("enginetune: names reach the generator's 16 letters", function()
	expect.eq(tw.names.max, 16)
	expect.eq(tw.names.finish("Mighty Maple"), "Mighty Maple")
	expect.eq(tw.names.finish("Wonderful Walnut"), "Wonderful Walnut")
end)

test("enginetune: the fair spot on the coarse grid is valid and near the engine's", function()
	import "core/raising"
	local raising, m = tw.raising, nil
	-- a Kid match: B's half with kubbs lying in it after A's batons and B's tosses
	m = cmatch.new { start = { year = 2026, month = 11, day = 22, hour = 12, min = 0 }, mode = "Vs Playdate",
		cpu = { "B" }, rules = "kid" }
	local g = m.game
	g:throwBaton({}); g:throwBaton({ toppled = { "b1", "b2" } })
	local xs = { -0.5, 0.4 }
	local i = 0
	while g.phase == "toss" do
		i = i + 1
		g:toss({ rest = { x = xs[(i - 1) % 2 + 1], y = 5.0 + 0.3 * i, standing = false, angle = 0.4 }, moved = {} })
	end
	local n = g:need()
	local ctx = g:context(n.side or "B", n.kubb)
	ctx.half = ctx.half or "B"
	local coarse = raising.fairSpot(ctx)
	local fine = et.engineFairSpot(ctx)
	expect.truthy(coarse and fine, "both find a spot")
	expect.truthy(raising.punishmentCheck(coarse, ctx), "the coarse spot is valid")
	expect.truthy(math.abs(coarse.x - fine.x) + math.abs(coarse.y - fine.y) <= 0.3, "near the engine's")
	expect.eq(raising.tune.punishGrid, 0.1, "the grid put back")
end)

-- 5. field.king's stance search at 0.3 m on the Playdate (engine 1.5.0). The Playdate's
-- alone: it shares no match with another client, and the engine's finer step made the
-- computer's choose at a group cost about 65 ms on the device against about 45 at 0.3.
-- The probe holds that the coarser step still keeps the king up (kubb-engine
-- tests/lua/test_cpu_king.lua's shape: a field kubb straight behind the king).
test("enginetune: field.king searches the throwing line every 0.3 m and still keeps the king up", function()
	import "core/autothrow"
	import "core/world"
	local autothrow, world = tw.autothrow, tw.world
	expect.eq(cpu.tune.king.step, 0.3)
	expect.eq(et.kingStep, 0.3)
	for _, lv in ipairs { "club", "pro" } do
		expect.eq(cpu.tune.king[lv], 1, lv .. " knows field.king")
		for _, gap in ipairs { 0.3, 0.6, 1.0 } do
			local down = 0
			for seed = 1, 30 do
				local fy = 4 + gap
				local s = { kind = "baton", side = "A", lineY = 0, forwardY = 0, batonId = "baton1", surface = "grass",
					pieces = { { id = "f1", kind = "kubb", role = "field", half = "B", x = 0, y = fy, toppled = false },
						{ id = "king", kind = "king", role = "king", x = 0, y = 4, toppled = false } }, targets = { "f1" } }
				local a = autothrow.choose(s, autothrow.rng(seed), 1, lv)
				local w = world.new { surface = "grass", stakes = false,
					pieces = { { id = "f1", kind = "kubb", x = 0, y = fy }, { id = "king", kind = "king", x = 0, y = 4 } } }
				autothrow.launch(w, s, a)
				world.run(w, 4)
				if w.byId.king.toppled then down = down + 1 end
			end
			-- (the engine's own bounds, per 60: 15 at 0.3 m, 6 beyond; here per 30)
			local most = gap == 0.3 and 7 or 3
			expect.truthy(down <= most, string.format("%s, gap %.1f m: the king down %d of 30", lv, gap, down))
		end
	end
end)
