-- The drive floor can test the same representable loft many times in
-- the Playdate's 32-bit Lua. Keep the last inverse carry, including time.
import "core/tw"

local carrycache = {}

function carrycache.wrap(flight)
	local solve = flight.speedForCarry
	local lastR, lastAngle, lastHeight, lastDrag, lastGravity, lastStep
	local lastSpeed, lastTime
	return function(R, angle, height, drag, law)
		if law or R <= 0 or height <= 0 or drag <= 0 then
			return solve(R, angle, height, drag, law)
		end
		local tune = flight.tune
		if R == lastR and angle == lastAngle and height == lastHeight and drag == lastDrag
			and tune.g == lastGravity and tune.carryStep == lastStep then
			return lastSpeed, lastTime
		end
		lastSpeed, lastTime = solve(R, angle, height, drag)
		lastR, lastAngle, lastHeight, lastDrag = R, angle, height, drag
		lastGravity, lastStep = tune.g, tune.carryStep
		return lastSpeed, lastTime
	end
end

tw.carrycache = carrycache
