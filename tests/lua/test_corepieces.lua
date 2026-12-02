-- Engine 1.7.0 on the Playdate: the core's own pieces and the core's own hand
-- (device/corepieces). The faithful pieces the web and the iPhone take in 1.7.0 are put in
-- by the engine's tune/pointer.lua alone, which the Playdate does not vendor; the core
-- ships every switch off. A later core that switches one on by default fails here until
-- the Playdate decides, with a device measurement, whether to take it.
import "device/enginetune"
import "device/corepieces"
import "core/bench"
local corepieces = tw.corepieces

local here = (arg and arg[0] and arg[0]:match("^(.*)/tests/lua/[^/]*$")) or "."

test("core pieces: every faithful switch is off and the computer's hand is the core's", function()
	expect.eq(corepieces.check(), nil)
	expect.eq(#corepieces.off, 10, "the switches checked")
	-- (engine 1.10.0) the grass keeps no dents: the switch is gone from the core
	expect.eq(tw.world.tune.grassStiffness, nil, "world.tune.grassStiffness")
end)

test("core pieces: the Playdate's own tune is as it was", function()
	expect.eq(tw.cpu.tune.king.step, 0.3, "cpu.tune.king.step")
	-- scenes/throw draws (playdate.*), so its tune is read from the source
	local f = assert(io.open(here .. "/source/scenes/throw.lua"))
	local src = f:read("a")
	f:close()
	expect.eq(tonumber(src:match("\n%s*halfRateM = ([%d%.]+),")), 9, "throw.tune.halfRateM")
end)

test("core pieces: nothing outside the vendored core sets a switch or applies a tune", function()
	local p = io.popen('find "' .. here .. '/source" -name "*.lua" -not -path "*/source/core/*" -not -path "*/source/engine/*"')
	local n = 0
	for path in p:lines() do
		local f = assert(io.open(path))
		-- the code only: a comment may name a switch (device/corepieces says why they stay off)
		local src = f:read("a"):gsub("%-%-[^\n]*", "")
		f:close()
		n = n + 1
		if not path:find("/source/device/corepieces%.lua$") then
			for _, name in ipairs { "realWeights", "batonEnd", "batonRim", "rimExact", "rimPoints", "bevel",
				"prismSweep", "seatHold", "islands", "islandSub", "atTouch", "batonRound", "tiltApart" } do
				-- the switch as a field (t.name, t["name"], or name = in a table), not a longer word
				expect.eq(src:find("%f[%w_]" .. name .. "%f[^%w_]"), nil, path .. " names " .. name)
			end
		end
		expect.eq(src:find('import%s*"tune/'), nil, path .. " imports an engine tune")
	end
	p:close()
	expect.truthy(n > 20, "scanned the game's sources (" .. n .. ")")
	local d = io.open(here .. "/source/tune/pointer.lua")
	expect.eq(d, nil, "no engine tune vendored")
	if d then d:close() end
end)

test("core pieces: the computer's plan is at its level, through autothrow.choose", function()
	local st = tw.bench.matchSetup("baton")
	for _, lv in ipairs { "kid", "beginner", "club", "pro" } do
		local a = tw.autothrow.choose(st, tw.autothrow.rng(5), 1, lv)
		expect.eq(corepieces.isCpuLevel(a.plan.level, lv), true, lv)
		for _, other in ipairs { "kid", "beginner", "club", "pro" } do
			if other ~= lv then expect.eq(corepieces.isCpuLevel(a.plan.level, other), false, lv .. " is not " .. other) end
		end
	end
end)
