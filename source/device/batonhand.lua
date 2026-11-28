-- The hand a baton leaves on the Playdate (scenes/throw's fire): where it is let go
-- and how far it leans as it goes. Pure: no playdate.*; tests/lua/test_square.lua
-- holds it.
--
-- The height and how far ahead of the feet are the plan's (plan.solve's handZ and
-- handFwd: flight.handAt of the planned distance, lower and ahead under
-- flight.tune.nearM, the feet at handHeight from there out). The lean is the
-- launch's when it has one: from engine 1.5.0 a thrower with the square arrival on
-- (plan.squareFor: a person's Easy, Standard and Hard meters, the club and pro
-- computers) lets the baton go leaning with the release (plan.launch's L.tip, the
-- action's tip: autothrow.choose's a.tip), and the plan turns it so it arrives level.
-- Without one (the Kid meter, the kid and beginner computers, a hand-made throw) it
-- is the plan's own hand (sol.handTip: a short throw's bowl, else upright), as
-- before 1.5. The engine's session (throw.fire) and autothrow.launch choose the same
-- way; a baton launched upright on a square plan arrives mid-turn, as the plan did
-- not mean (kubb-engine docs/CLIENTS.md "1.5 on top").
import "core/tw"

local batonhand = {}

-- sol: the plan the throw was made on (or nil); L: the launch (plan.launch's, or the
-- Playdate's action copied into one; or nil). Returns h, fwd, tip for
-- world.launchBaton and flight.launch (each nil: the engine's default).
function batonhand.of(sol, L)
	local h, fwd, tip = nil, nil, nil
	if sol and sol.handZ then h, fwd, tip = sol.handZ, sol.handFwd, sol.handTip end
	if L and L.tip ~= nil then tip = L.tip end
	return h, fwd, tip
end

tw.batonhand = batonhand
