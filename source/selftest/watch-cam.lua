-- Scenario "watch-cam" (engine 1.13.3): the TV camera on the Playdate's own throws
-- (throw.tune.watchCam, core/watch). VS PLAYDATE to turn 4 (the player's throws from
-- core/autothrow seed 5, shown at rest; the Playdate's cpuSeed 3, watched at 1X). The
-- checks: every Playdate throw in the air is seen through a camera of kind "watch",
-- never the end camera; each cuts at most once; the player's throws never use it; and
-- the camera's eye and look point stay finite.
-- Frames: 1 the Playdate's first baton early in its flight, 2 its next shot after the cut
-- (or later in the same shot), 3 that throw at rest, 4 a later throw's first shot.
import "core/tw"
import "input"
import "scenes/match"

local scene = tw.scenes.match
local st = tw.selftest

local OPTS = { vs = "B", seed = 5, cpuSeed = 3, maxTurns = 4, cpuThink = 0.12, skipHandoff = true, instantPlayer = true,
	noSave = true, noFile = true, computer = "club" }

st.scenarios["watch-cam"] = {
	step = function(ctx)
		if ctx.frame == 1 then
		playdate.display.setRefreshRate(0)
		local p = tw.input.scripted({})
		local ms = scene.new(p, OPTS)
		ms.watch.speed = 1
		scene.enter()
		ctx.r = { ms = ms, throws = 0, cuts = 0, flying = false, lastShot = nil, shots = {}, frames = 0 }
		end
		local r = ctx.r
		local ms = r.ms
		scene.update(ms)
		scene.draw(ms)
		local s, ts = ms.setup, ms.ts
		local cpuTurn = ms.phase == "play" and s and s.side == "B"
		local flying = ts.mode == "flight" and ts.pb ~= nil
		if flying and not cpuTurn and ms.phase == "play" and ts.viewCam and ts.viewCam.kind == "watch" then
			error("a player's throw through the watch camera")
		end
		if cpuTurn and flying then
			local c = ts.viewCam
			if not r.flying then
				r.flying, r.throws, r.lastShot, r.thisCuts = true, r.throws + 1, nil, 0
			end
			if ts.showTime > 0.05 then
				if not c or c.kind ~= "watch" then error("the Playdate's throw " .. r.throws .. " through " .. tostring(c and c.kind)) end
				for _, k in ipairs { "px", "py", "pz", "lx", "ly", "lz", "f" } do
					local v = c[k]
					if v ~= v or v == math.huge or v == -math.huge then error("camera " .. k .. " is " .. tostring(v)) end
				end
				if r.lastShot and c.shot ~= r.lastShot then
					r.thisCuts, r.cuts = r.thisCuts + 1, r.cuts + 1
					if r.thisCuts > 1 then error("throw " .. r.throws .. " cut twice") end
				end
				r.lastShot = c.shot
				r.shots[c.shot] = (r.shots[c.shot] or 0) + 1
				r.frames = r.frames + 1
				if r.throws == 1 and not r.f1 and ts.showTime > 0.2 then r.f1 = true; ctx:capture() end
				if r.throws == 1 and r.f1 and not r.f2 and (r.thisCuts > 0 or ts.showTime > 0.8) then
					r.f2Wait = (r.f2Wait or 0) + 1
					if r.f2Wait > 3 then r.f2 = true; ctx:capture() end
				end
				if r.throws == 3 and not r.f4 and ts.showTime > 0.3 then r.f4 = true; ctx:capture() end
			end
		elseif r.flying and not flying then
			r.flying = false
			if r.throws == 1 and not r.f3 then r.f3 = true; ctx:capture() end
		end
		if ms.phase == "over" or (ms.m.game.turn >= 4 and r.throws >= 4) then
			if r.throws < 3 then error("the Playdate threw " .. r.throws .. " times") end
			if not r.f4 then ctx:capture() end
			local names = {}
			for k, n in pairs(r.shots) do names[#names + 1] = k .. "=" .. n end
			table.sort(names)
			ctx.note = string.format("throws=%d cuts=%d shots=%s", r.throws, r.cuts, table.concat(names, ","))
			return true
		end
		return false
	end,
}
