-- Six per side. Pass the first baton twice, then play both teams through
-- with a mix of meters. No substitution should count as a throw.
import "selftest/_match"
import "core/order"

local function team(name, names)
	local players = {}
	for i, n in ipairs(names) do
		players[i] = { name = n, throw = ({ "easy", "hard" })[(i - 1) % 3 + 1] }
	end
	return { name = name, players = players }
end

local teams = {
	A = team("Wobbly Towers", { "Crowned Mahogany", "Brave Birch", "Lucky Larch", "Ash", "Oak", "Pine" }),
	B = team("Birch Batons", { "Agreeable Ginkgo", "Mighty Maple", "Beech", "Fir", "Cedar", "Elm" }),
}
local changed, seen, rematch = 0, {}, false

tw.selftest.scenarios.relay = tw.selftest.matchScenario {
	opts = { seed = 7, instant = true, maxTurns = 30, teams = teams, noSave = true },
	refreshRate = 0,
	maxFrames = 8000,
	step = function(ms, ctx, h)
		if not h.idle() then return false end
		local g, s = ms.m.game, ms.setup
		if ms.phase == "handoff" or ms.phase == "pass" then
			local level = s.thrower.throw
			assert(ms.ts.throwLevel == level and ms.ts.planQ.meter == tw.plan.meter(level))
			seen[level or "standard"], seen[s.kind] = true, true
			if changed <= 2 then
				assert(g.turn == 1 and ms.throws == 0 and #g.sheet.turns[1].batons == 0)
				assert(level == (changed == 1 and "hard" or "easy"))
				if changed == 0 then ctx:capture() end
				changed = changed + 1
				if changed <= 2 then
					h.feed { { press = { "b" } }, { press = { changed == 1 and "down" or "up" } }, { press = { "a" } } }
					return false
				end
			end
			h.pressA()
		elseif ms.phase == "over" then
			if rematch then
				assert(ms.exit == "rematch")
				ctx.note = ctx.note .. " six per side, two changes, all levels, inkasts and rematch file=" .. ms.file
				return true
			end
			assert(changed == 3 and seen.easy and seen.hard and seen.standard and seen.toss)
			assert(#tw.order.checkSheet(g) == 0)
			ctx:capture()
			h.pressA()
			rematch = true
		end
		return false
	end,
}
