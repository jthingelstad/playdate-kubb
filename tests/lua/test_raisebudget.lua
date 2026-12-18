import "device/raisebudget"

local b = tw.raisebudget

test("a placement search continues in order across the time and allocation limits", function()
	local now, tried, yields = 50, 0, b.yields
	b.beginFrame(function() return now end)
	local co = coroutine.create(function()
		for i = 1, 131 do
			if i == 3 then now = 70 end
			b.probe()
			expect.eq(i, tried + 1)
			tried = i
		end
	end)
	for _, n in ipairs { 2, 130, 131 } do
		assert(coroutine.resume(co))
		expect.eq(tried, n)
		expect.eq(b.paused, n < 131)
		now = now + 100
	end
	expect.eq(b.yields - yields, 2)
	expect.eq(coroutine.status(co), "dead")
end)

test("short searches in distinct updates never accumulate", function()
	local before = b.yields
	for i = 1, 4 do
		b.beginFrame(function() return i * 100 end)
		for _ = 1, 80 do b.probe() end
	end
	expect.eq(b.yields, before)
end)
