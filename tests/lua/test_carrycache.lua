import "device/carrycache"
import "device/enginetune"

test("inverse carry reuses both results only for the last complete default-law question", function()
	local calls = 0
	local flight = { tune = { g = 9.81, carryStep = 0.01 } }
	function flight.speedForCarry()
		calls = calls + 1
		return calls, -calls
	end
	local carry = tw.carrycache.wrap(flight)
	local function check(n, R, angle, height, drag, law)
		local speed, time = carry(R, angle, height, drag, law)
		expect.eq(speed, n)
		expect.eq(time, -n)
	end
	check(1, 3, 0.15, 0.5, 0.03)
	check(1, 3, 0.15, 0.5, 0.03)
	check(2, 4, 0.15, 0.5, 0.03)
	check(3, 4, 0.16, 0.5, 0.03)
	check(4, 4, 0.16, 0.6, 0.03)
	check(5, 4, 0.16, 0.6, 0.04)
	flight.tune.g = 8
	check(6, 4, 0.16, 0.6, 0.04)
	flight.tune = { g = 8, carryStep = 0.02 }
	check(7, 4, 0.16, 0.6, 0.04)
	local law = { g = 3.71, drag = 0.01 }
	check(8, 4, 0.16, 0.6, 0.04, law)
	law.drag = 0
	check(9, 4, 0.16, 0.6, 0.04, law)
	check(7, 4, 0.16, 0.6, 0.04)
	check(10, 3, 0.15, 0.5, 0.03)
end)

test("Playdate inverse carry matches the engine's speed and time exactly", function()
	local stock, cached = tw.enginetune.engineSpeedForCarry, tw.flight.speedForCarry
	for _, R in ipairs { 1, 1.5, 3, 5, 8 } do
		for _, angle in ipairs { -0.02, 0, 0.1, 0.6 } do
			for _, drag in ipairs { 0, 0.03, 0.1 } do
				local speed, time = stock(R, angle, 0.6, drag)
				for _ = 1, 2 do
					local v, t = cached(R, angle, 0.6, drag)
					expect.eq(v, speed)
					expect.eq(t, time)
				end
			end
		end
	end
end)
