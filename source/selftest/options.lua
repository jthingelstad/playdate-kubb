-- Scenario "options": the match options (scenes/options) for PASS + PLAY,
-- driven by the d-pad: right on OPENING (six), down and left on RAISING
-- (automatic), then A. Frames: 1 as it opens (the defaults), 2 OPENING on
-- SIX, 3 RAISING chosen. The check: there is no SURFACE row (game 1.5.0,
-- Kubb Engine 1.10: Black & White plays grass alone), the first row is
-- OPENING, and A gives grass, six and automatic, and THROW TO GO on (1.1.0:
-- its default). A kept choice of snow (an older build's) reads back as grass.
import "core/tw"
import "scenes/options"
import "input"

local scene = tw.scenes.options
local s

tw.selftest.scenarios.options = {
	step = function(ctx)
		if not s then
			s = scene.new(tw.input.scripted {
				{ n = 2 }, { press = { "right" } }, { n = 2 },
				{ press = { "down" } }, { n = 1 }, { press = { "left" } }, { n = 2 },
				{ press = { "a" } }, { n = 2 },
			}, "match", { scripted = true })
			scene.enter()
			for _, row in ipairs(s.rows) do
				if row.key == "surface" then error("a SURFACE row is shown") end
			end
			if #s.rows ~= 4 then error(#s.rows .. " rows in PASS + PLAY, want 4") end
			-- an older build's kept choice: surface 3 was Snow
			local kept = tw.matchopts.valid { surface = 3, opening = 2 }
			if tw.matchopts.value(kept, "surface") ~= "Grass" then error("a kept snow did not read back as grass") end
		end
		scene.update(s)
		scene.draw(s)
		local f = ctx.frame
		if f == 1 then
			if s.rows[s.row].key ~= "opening" then error("starts on " .. tostring(s.rows[s.row].key)) end
			ctx:capture()
		elseif f == 4 then
			if tw.matchopts.value(s.choice, "opening") ~= "six" then error("opening not six") end
			ctx:capture()
		elseif f == 8 then
			if s.rows[s.row].key ~= "raising" then error("row " .. tostring(s.rows[s.row].key)) end
			ctx:capture()
		end
		if s.done then
			local o = scene.apply(s, {})
			if o.togo ~= true then error("THROW TO GO is not on by default") end
			if o.surface ~= "Grass" or o.opening ~= "six" or not o.autoSettle then
				error(string.format("options %s %s %s", tostring(o.surface), tostring(o.opening), tostring(o.autoSettle)))
			end
			return true
		end
		if f > 40 then error("A did not start") end
		return false
	end,
}
