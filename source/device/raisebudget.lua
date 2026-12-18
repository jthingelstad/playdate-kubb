-- The engine calls raising.probe before trying a placement. A crowded
-- raise can need thousands in one update. Pause the existing search,
-- keeping its locals, trial order and tie breaks. No work on a clear end.
import "core/tw"

local budget = { paused = false, yields = 0 }
local started, count, clock, waiting, first
local sliceMs <const> = 16  -- leave time for collection at 50 Hz
local limit <const> = 128  -- bound allocations even with a coarse clock

function budget.beginFrame(now, showWaiting)
	clock, waiting, first = now, showWaiting, nil
	started, count = nil, 0
end

function budget.probe()
	local now = clock()
	if not started then started, first = now, now end
	if count >= limit or now - started >= sliceMs then
		-- Only a long search needs a cue. Draw once over the last frame.
		if waiting and now - first >= 250 then
			waiting()
			waiting = nil
		end
		budget.paused = true
		budget.yields = budget.yields + 1
		-- The SDK runs playdate.update as a coroutine. Return to the OS
		-- without advancing input, throwing again or restarting the search.
		coroutine.yield()
		budget.paused = false
		started, count = clock(), 0
	end
	count = count + 1
end

tw.raisebudget = budget
