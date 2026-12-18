-- Five lying field kubbs from telemetry/2026-12-17/bench/run2-build-29-soak-match.json.
-- The defender has to displace b1 and b2. Check the exact answer against
-- the same engine search in one call (safe only in the Simulator).
import "core/tw"
import "core/match"
import "soak"

local function position()
	local m = tw.match.new { first = "B" }
	local g = m.game
	g.phase, g.current, g.turn, m.turn = "raise", "a2", 20, 20
	g.batonsTotal, g.batonsLeft = 6, 6
	local function field(id, x, y, angle)
		local k = g.kubbs[id]
		k.kind, k.half = "field", "A"
		k.pose = { x = x, y = y, angle = angle, standing = id == "a1" }
	end
	field("a1", -1.8244016170502, 2.9924974441528, 1.4537189006805)
	field("a2", -1.8848848342896, 3.5789833068848, -1.7073168754578)
	field("b1", -1.8184869289398, 3.5407986640930, -1.6973462104797)
	field("b2", -1.7875453233719, 3.3884625434875, -0.29230928421021)
	field("b3", -1.6439195871353, 3.3206906318665, -2.3932723999023)
	field("b4", -1.5781873464584, 3.5161004066467, -1.1006107330322)
	return m
end

tw.selftest.scenarios["crowded-raise"] = {
	step = function(ctx)
		local m, ref = position(), position()
		local probe, decide = tw.raising.probe, tw.raising.options
		tw.raising.probe, tw.raising.options = nil, tw.enginetune.engineRaiseOptions
		tw.soak.replay(ref)
		tw.raising.probe, tw.raising.options = probe, decide
		local ok, ms, yields = xpcall(tw.soak.replay, debug.traceback, m)
		assert(ok, ms)
		assert(yields > 0 and not tw.raisebudget.paused, "the search never resumed")
		assert(m.settled.raised == 5 and m.game.batonsLeft == 6)
		for id, k in pairs(m.game.kubbs) do
			local p, q = k.pose, ref.game.kubbs[id].pose
			assert(p.x == q.x and p.y == q.y and p.angle == q.angle and p.standing == q.standing, id)
		end
		tw.scenes.match.enter()
		tw.scenes.match.update(ms)
		tw.scenes.match.draw(ms)
		ctx:capture()
		-- Resume the same position by hand. Framing the group searches for
		-- legal ends before anyone chooses one. The pass card must wait.
		local before = tw.raisebudget.yields
		local scene = tw.scenes.match
		-- Resign can arrive from the System Menu before settle.new returns.
		-- Even with a previous turn's card, the new defender has no handoff yet.
		local loading = { m = position(), phase = "settle", settleCarded = true }
		scene.resign(loading)
		assert(loading.resignWanted and loading.resignSide == "B")
		local hand = scene.new(tw.input.scripted({ { press = { "a" } } }),
			{ resume = position(), noSave = true, noFile = true })
		assert(hand.phase == "settle" and hand.settleCard and scene.holder(hand) == "A")
		assert(hand.settle.raised == 0 and tw.raisebudget.yields > before)
		scene.enter()
		scene.draw(hand)
		ctx:capture()
		scene.update(hand)
		assert(not hand.settleCard and hand.settle.raised == 0)
		scene.draw(hand)
		ctx:capture()
		tw.render.ui.checkingPlacement()
		ctx:capture()
		ctx.note = string.format("5 raised, %d yields, same poses, six batons, manual handoff", yields)
		return true
	end,
}
