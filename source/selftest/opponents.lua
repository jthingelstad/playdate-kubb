-- A fourth computer choice from 1.7.1 opens on Club. All three opponents
-- play standard rules. PASS + PLAY never inherits the computer.
import "scenes/options"
import "input"

local scene = tw.scenes.options
local s
tw.selftest.scenarios.opponents = {
	step = function(ctx)
		if not s then
			s = scene.new(tw.input.scripted {
				{ press = { "up" } }, { press = { "left" } }, { press = { "left" } },
				{ press = { "right" } }, { press = { "a" } },
			}, "vs", { scripted = true })
			s.choice = tw.matchopts.valid { computer = 4 }
			scene.enter()
		end
		scene.update(s)
		scene.draw(s)
		local v = tw.matchopts.value(s.choice, "computer")
		assert(s.rows[s.row].key == "computer")
		assert(v == ({ "club", "beginner", "pro", "beginner", "beginner" })[ctx.frame], v)
		if ctx.frame <= 3 then ctx:capture() end
		if ctx.frame == 5 then
			local o = scene.apply(s, { vs = "B" })
			assert(s.done and o.togo and not o.rules and o.computer == "beginner" and o.scene == "bw")
			s.mode = "match"
			assert(not scene.apply(s, {}).computer)
			assert(tw.render.hud.short("king down early") == "KING TOO EARLY: GAME OVER")
			assert(tw.render.hud.short("helicopter") == "HELICOPTER: DOESN'T COUNT")
			assert(tw.render.hud.short("out twice") == "OUT TWICE: PUNISHMENT")
			return true
		end
	end,
}
