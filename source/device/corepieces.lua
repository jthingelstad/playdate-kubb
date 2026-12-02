-- The Playdate runs the Kubb Engine core's own pieces and the core's own hand, not the
-- faithful pieces the web and the iPhone take from engine 1.7.0 (kubb-engine
-- docs/CLIENTS.md "1.7.0: the faithful pieces"). Those are switched on only by the
-- engine's tune/pointer.lua, which the Playdate does not vendor (it takes core/ and
-- version.lua alone), so every switch below is the core's default, off. The Playdate may
-- run the cheaper model and shares no match with another client; switching one on is a
-- device measurement and a decision first (docs/notes/performance.md "Engine 1.7").
--
-- corepieces.check() names the first setting that is not the Playdate's, or returns nil.
-- tests/lua/test_corepieces.lua runs it on the desktop and the "corepieces" self-test in
-- the game as built, in the Simulator. Pure: no playdate.*.
import "core/tw"
import "core/body"
import "core/world"
import "core/collide"
import "core/flight"
import "core/autothrow"

local corepieces = {}

-- every faithful switch, as { table name, field }: off (0) on the Playdate
corepieces.off = {
	{ "body", "realWeights" }, { "body", "batonEnd" }, { "body", "rimExact" }, { "body", "bevel" },
	{ "collide", "prismSweep" },
	{ "world", "seatHold" }, { "world", "islands" }, { "world", "islandSub" }, { "world", "atTouch" },
	{ "world", "ground" },
}
-- (engine 1.10.0 removed world.tune.grassStiffness with the grass's lasting dents, so it is
-- no longer checked; 1.11.0's pitch, world.tune.ground, is flat and stays off: the Playdate
-- plays the plane with its surface's texture, as on 1.8.0)

local function tunes()
	return { body = tw.body.tune, collide = tw.collide.tune, world = tw.world.tune }
end

local function want(got, value, what)
	if got ~= value then return string.format("%s is %s, the Playdate's is %s", what, tostring(got), tostring(value)) end
end

function corepieces.check()
	local t = tunes()
	for _, s in ipairs(corepieces.off) do
		local why = want(t[s[1]][s[2]], 0, s[1] .. ".tune." .. s[2])
		if why then return why end
	end
	-- the core's pieces and drag as the 1.5 core had them (the bodies' masses, the
	-- capsule's domed ends) and the computer's hand: the core's 1.7 default, the tilt
	-- apart from the shake on (kubb-engine docs/notes/computer-player.md "Rare helicopters")
	local B = tw.body
	local b, k, kg = B.new("baton"), B.new("kubb"), B.new("king")
	return want(B.tune.rimPoints, 4, "body.tune.rimPoints")
		or want(tw.world.tune.deadLanding, 1, "world.tune.deadLanding")
		or want(tw.collide.tune.batonRound, 0.01, "collide.tune.batonRound")
		or want(b.m, 0.25, "the baton's mass") or want(k.m, 0.4, "a kubb's mass") or want(kg.m, 1.2, "the king's mass")
		or want(b.rim, 0, "the baton's rim (its ends the capsule's domes)")
		or want(k.bevel, 0, "a kubb's bevel")
		or want(tw.flight.tune.dragK.baton, 0.0118, "flight.tune.dragK.baton")
		or want(tw.flight.tune.dragK.kubb, 0.0194, "flight.tune.dragK.kubb")
		or want(tw.autothrow.tune.tiltApart, 1, "autothrow.tune.tiltApart")
		or want(tw.autothrow.tune.apart.swingScale.club, 1.6, "the club computer's swing scale")
		or want(tw.autothrow.tune.apart.kingScale.club, 1.15, "the club computer's king scale")
		or want(tw.autothrow.tune.apart.swingScale.beginner, 2.55, "the beginner computer's swing scale")
end

-- Is lv the computer's level table for name? From engine 1.7.0 (autothrow.tune.tiltApart)
-- autothrow.choose plans on a copy of it with the level's nerves times tune.apart.nerves,
-- so the copy is matched by its fields, not by identity (the match-kid and match-vs
-- self-tests).
function corepieces.isCpuLevel(lv, name)
	local want = tw.autothrow.cpuLevel(name)
	if lv == want then return true end
	local t = tw.autothrow.tune
	local k = (t.tiltApart == 1 and t.apart.nerves[name]) or 1
	return lv ~= nil and lv.drillScatter == want.drillScatter and lv.tumbleTurns == want.tumbleTurns
		and math.abs(lv.nervesDeg - want.nervesDeg * k) < 1e-9 and math.abs(lv.nervesLen - want.nervesLen * k) < 1e-9
end

tw.corepieces = corepieces
