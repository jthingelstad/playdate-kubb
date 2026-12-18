import "core/autothrow"
import "device/raisecache"
import "device/enginetune"

local raising, pitch, et = tw.raising, tw.pitch, tw.enginetune
local raw = et.engineObstruction

-- Ask the cached predicate and the engine about the identical candidate,
-- including the blocker id. Test at both sides of the contact tolerance.
local function compare(ctx, points)
	local check
	local decide
	decide, check = tw.raisecache.wrap(function(_, c)
		for i, p in ipairs(points) do
			expect.eq(check(p, c), raw(p, c), "candidate " .. i)
		end
	end, raw)
	decide(nil, ctx)
	return function(p) return check(p, ctx) end
end

test("cached raise checks keep contacts, stakes, king and blocker order", function()
	local side = pitch.kubbSide
	local pos = raising.pose
	local c = { king = pos(0, 4, true), others = {
		{ id = "a", pose = pos(0, 2, true) },
		{ id = "b", pose = pos(0, 2, true) },
		{ id = "c", pose = pos(-2.5, 4, true) },
	} }
	local points = { pos(0, 0, true), pos(1, 0, true), pos(0, 4, true), pos(0, 2, true), pos(-2.5, 4, true) }
	for i = -20, 20 do
		points[#points + 1] = pos(side + i * 1e-7, 2, true)
		points[#points + 1] = pos(-2.5 + pitch.stakeRadius + side / 2 + i * 1e-7, 4, true)
	end
	-- Also centre the cache on the kubbs and on the stake. With the
	-- king as origin those contacts take the far-candidate fallback.
	for _, centre in ipairs { points[4], points[5] } do
		local nearby = { centre, centre, centre }
		for _, q in ipairs(points) do nearby[#nearby + 1] = q end
		compare(c, nearby)
	end
	local after = compare(c, points)
	c.others[1].pose.x = 1
	expect.eq(after(pos(0, 2, true)), "b")
	c.obstacles = { { id = "post", x = 0, y = 2, hx = 0.04, hy = 0.04 } }
	compare(c, points)
end)

test("cached raise checks agree across rotated, leaning and lying neighbours", function()
	local random = tw.autothrow.rng(129).next
	for n = 1, 100 do
		local c = { king = raising.pose(0, 4, true, random()), others = {} }
		for i = 1, 7 do
			local q = raising.pose(random() - 0.5, 3.5 + random(), i % 2 == 1, 6 * random())
			if i == 2 then q.lean = -0.35 end
			c.others[i] = { id = i, pose = q }
		end
		local points = {}
		for i = 1, 100 do
			points[i] = raising.pose(random() - 0.5, 3.5 + random(), true, i <= 50 and n or -n)
		end
		compare(c, points)
	end
end)
