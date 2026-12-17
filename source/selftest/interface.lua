-- Regression cases for the 400 px display. Resume through a plain save,
-- leaving the throw counts and the order in the match itself intact.
import "input"
import "core/names"
import "core/match"
import "core/save"
import "scenes/match"
import "scenes/options"

local scene, hud, ui = tw.scenes.match, tw.render.hud, tw.render.ui
local function teams()
	return tw.names.teams { A = "Crowned Mahogany", B = "Playdate" }
end

local function resume(m, vs)
	local saved = tw.save.pack(m, { vs = vs })
	local ms = scene.new(tw.input.scripted({}), {
		vs = vs, resume = tw.save.unpack(saved), noSave = true, autoSettle = true,
	})
	ms.input:advance()
	return ms
end

local function turnThree(t, hits)
	local m = tw.match.new { teams = t }
	local g = m.game
	g:throwBaton({})
	g:throwBaton({})
	for i = 1, 4 do g:throwBaton(i <= hits and { toppled = { "a" .. i } } or {}) end
	assert(g.turn == 3)
	m.turn = g.turn
	return m
end

local function cueFits(text)
	local flag = hud.tune.flag
	assert(ui.label():getTextWidth(text) + 10 <= flag.x + flag.w - 58, text)
end

tw.selftest.scenarios.interface = {
	step = function(ctx)
		local f = ctx.frame
		local ms
		if f == 1 then
			scene.enter()
			cueFits(scene.togoWords.cue)
			cueFits(scene.togoWords.again)
			assert(hud.short("missed; base kubb early: raised", { parts = { { code = "miss" }, { code = "baseEarly" } } }) == "FIELD FIRST")
			assert(hud.short("missed; pushed out: put back", { parts = { { code = "miss" }, { code = "pushedOut" } } }) == "PUSHED OUT. PUT BACK")
			assert(hud.short("own half hit; kubb out: rethrown", { parts = { { code = "ownHalf" }, { code = "rethrow", n = 1 } } }) == "OUT. THROW AGAIN")
		end
		if f <= 5 then
			local again = f == 4 or f == 5
			local m = turnThree(teams(), (again or f == 1) and 1 or 2)
			if f > 1 then
				m.game:toss({ rest = { x = again and 3.5 or 0.5, y = 6, standing = false, angle = 0.4 }, moved = {} })
				m.tossed = 1
			end
			ms = resume(m, (f == 1 or f == 2 or f == 4) and "B" or nil)
			assert(ms.ts.railOf - ms.ts.railN == 0)
			if again then assert(ms.ts.railOf == 1 and ms.setup.rethrow) end
			if ms.cpu then
				assert(ms.ts.cueText == (again and "RETHROW 1 KUBB" or "THROW 1 KUBB IN"))
			else
				assert(ms.handoff.kubbs == 1 and ms.handoff.batons == 6 and ms.handoff.rethrow == again)
			end
		elseif f == 6 then
			local m = tw.match.new { teams = teams() }
			m.game:throwBaton({})
			ms = resume(m)
			assert(ms.handoff.batons == 1 and scene.cueFor(ms.setup) == "1 BATON LEFT")
		elseif f <= 8 then
			local t = teams()
			t.A.players = {}
			for i, name in ipairs { "Crowned Mahogany", "Agreeable Ginkgo", "Brave Birch", "Lucky Larch", "Mighty Maple", "Zealous Tamarack" } do
				t.A.players[i] = { name = name }
			end
			local m = turnThree(t, 0)
			if f > 7 then m.game:throwBaton({}) end
			ms = resume(m)
			local c = ms.handoff
			assert(#c.order == c.batons and c.batons == m.game.batonsLeft and c.order[1].name == c.thrower)
			local words = tw.render.cards.orderWords(c)
			assert(words[1] == "NEXT " .. c.order[2].name and words[2] == "1 baton")
			local label = ui.label()
			assert(label:getTextWidth(words[1]:upper()) + 10 + label:getTextWidth(words[2]:upper()) <= 258)
		elseif f <= 13 then
			ms = scene.new(tw.input.scripted({}), { teams = teams(), vs = f >= 11 and "B" or nil, togo = true, noSave = true })
			ms.input:advance()
			if f ~= 13 then
				ms.tg.e = { A = { gap = f == 12 and 0.824 or 0.621, toppled = f == 9 }, B = { gap = 0.623, toppled = f == 9 } }
				scene.togoVerdict(ms)
				if f == 9 then assert(ms.tg.card.head == "BOTH TOPPLED THE KING. THROW AGAIN")
				elseif f == 10 then assert(ms.tg.card.line == "0.621 M AGAINST 0.623 M")
				else
					scene.update(ms)
					assert(ms.ts.cueText == (f == 11 and "YOU THROW FIRST" or "PLAYDATE GOES FIRST"))
					assert(ms.setup.of == 2 and ms.setup.side == (f == 11 and "A" or "B"))
					cueFits(ms.ts.cueText)
				end
			end
		elseif f <= 15 then
			local options = tw.scenes.options
			local o = options.new(tw.input.scripted({}), "match", { scripted = true })
			o.row, o.togo = 4, f == 14
			assert(o.rows[o.row].key == "togo")
			for _, row in ipairs(o.rows) do
				assert(ui.label():getTextWidth(options.labels[row.key] or row.label) < options.tune.valueX - options.tune.labelX)
			end
			options.draw(o)
			ctx:capture()
			return false
		else
			ms = resume(tw.match.new { teams = teams() }, "B")
			ms.ts.gesture = f == 16 and "timed" or "clock"
		end
		scene.draw(ms)
		if f >= 16 then
			local right = hud.verdicts(0, 0, true, 1)
			assert(right < (f == 16 and 380 or 320), "verdict ends at " .. right)
		end
		ctx:capture()
		return f == 17
	end,
}
