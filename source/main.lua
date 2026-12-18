-- Kubb: Throwing Wood. Playdate shell.
--
-- Launch arguments (Simulator only), read from playdate.argv:
--   selftest=<scenario> out=<absolute dir>   run a self-test scenario and quit
-- Without them the game opens the title: "PASS + PLAY" (two teams pass and
-- play, scenes/match) or "PRACTICE" (scenes/throw: endless practice from the
-- baseline).
--
-- System Menu (at most three items; the last is the scene's own). Crank
-- traces are not in it: each swing's crank samples are appended to
-- traces.jsonl in the Data folder (replay with kubb-engine
-- tools/replay_traces) only while the "debug" file is there (Jamie's
-- Settings sheet, 2026-11-20: "yes this is debug info, move it.");
-- self-tests leave it off.
--   Each person's throw level is set on TEAMS. COMPUTER sets the opponent's
--   level. Only the old computer fallback still reads the "level" datastore.
--   "Pitch"    practice only: play (nothing) / how to (HOW TO THROW over the
--              pitch, core/howto; chosen while it runs, it ends it) / crank
--              (see below) / reset (stand every piece back
--              up and clear the drilled kubbs) / readout (the debug line after
--              each throw, on or off: back, stop, flick, shake) / drill (drill
--              kubbs at the far half; they stay where they end) / batons
--              (back to throwing batons) / bench (the physics benchmark of core/bench plus the
--              scene's draw time; shows the figures and appends a line to
--              bench.txt) / title (back to the title)
--   "Match"    match only: play (nothing) / crank / sheet (the score sheet so far,
--              once nothing is in the air; B back) / resign (the team on turn gives
--              up, once nothing is in the air) / title (leave: the match is
--              dropped and no game file is written)
--   "Drill"    drills only: play (nothing) / crank / menu (leave the run
--              part way, unrecorded, for the drills menu) / title
--   "crank" (every scene with a throw; one short word, the System Menu's row
--              is narrow and "flip crank" was never seen to fit): the crank's direction turns over
--              for the device (device/crank, throw.flipCrank; Jamie, 2026-11-19:
--              a player found it backward). Kept in the datastore "crank"
--              ({ flipped = true }), as today's direction by default.

import "CoreLibs/graphics"

import "core/tw"
-- core/scenes (engine 0.14) stores itself as tw.scenes, the name this game's screens
-- register under (tw.scenes.title, tw.scenes.throw, ...). Imported before any of them,
-- so they add themselves to its table (`tw.scenes = tw.scenes or {}`) and none is lost
-- when core/matchopts imports it later. No name is shared (main checks below).
import "core/scenes"
-- first, so it can count the graphics calls of every module (selftest=drawcalls only)
import "selftest/_drawcount"
import "core/vec"
import "input"
import "recorder"
import "framelog"
import "players"
import "scenes/title"
import "scenes/throw"
import "scenes/match"
import "scenes/names"
import "scenes/options"
import "core/save"
import "savedmatch"
import "device/crank"
import "device/raisebudget"
import "device/enginetune"  -- the engine plays switched off on the device (before any match)
import "device/errlog"
import "scenes/games"
import "scenes/drills"
import "scenes/players"
import "scenes/teams"
import "scenes/howtoplay"
import "benchscreen"
import "autobench"
import "perfbench"
import "soak"
import "selftest/runner"
import "selftest/hello"
import "selftest/title"
import "selftest/settle"
import "selftest/crowded-raise"
import "selftest/auto-raise"
import "selftest/watch-skip"
import "selftest/watch-cam"
import "selftest/togo"
import "selftest/throw-level"
import "selftest/settle-resign"
import "selftest/settle-crank"
import "selftest/seat"
import "selftest/corepieces"
import "selftest/names"
import "selftest/names-fit"
import "selftest/options"
import "selftest/opponents"
import "selftest/set-save"
import "selftest/relay"
import "selftest/resume"
import "selftest/match-finish"
import "selftest/old-save"
import "selftest/soak"
import "selftest/games"
import "selftest/drills"
import "selftest/drills-blast"
import "selftest/aim-center"
import "selftest/windup"
import "selftest/aim-arc"
import "selftest/flight"
import "selftest/helicopter"
import "selftest/gauge"
import "selftest/gauge-ghost"
import "selftest/rearm"
import "selftest/hit"
import "selftest/knocks"
import "selftest/burst"
import "selftest/bursts"
import "selftest/burst-reset"
import "selftest/layer"
import "selftest/miss"
import "selftest/field"
import "selftest/low-hard"
import "selftest/short-throw"
import "selftest/short-over"
import "selftest/king"
import "selftest/skid"
import "selftest/autoreset"
import "selftest/bench"
import "selftest/match-opening"
import "selftest/match-toss"
import "selftest/match-group"
import "selftest/match-whole"
import "selftest/match-sheet"
import "selftest/match-wind"
import "selftest/match-vs"
import "selftest/match-debris"
import "selftest/cards"
import "selftest/cards-fit"
import "selftest/interface"
import "selftest/drawcalls"
import "selftest/clock-gauge"
import "selftest/clock-throw"
import "selftest/timed-throw"
import "selftest/timed-late"
import "selftest/timed-aim"
import "selftest/aim-halfrate"
import "selftest/aim-halfrate-odd"
import "selftest/clock-plan"
import "selftest/camera-swing"
import "selftest/plan-ticks"
import "selftest/drive"
import "selftest/drive-solves"
import "selftest/cpu-drive"
import "selftest/clock-drill"
import "selftest/clock-letdown"
import "selftest/drills-new"
import "selftest/players"
import "selftest/teams"
import "selftest/match-teams"
import "selftest/howto"
import "selftest/howto-play"
import "selftest/nerves"
import "selftest/crank-flip"
import "selftest/crank-flip-mid"
import "selftest/crank-flip-flight"
import "selftest/crank-nudge"

-- every screen and core/scenes' catalogue on one table (see the import of core/scenes)
assert(tw.scenes.throw and tw.scenes.title and tw.scenes.get, "tw.scenes lost a screen or the catalogue")

local function launchArgs()
	local args = {}
	for i, a in ipairs(playdate.argv or {}) do
		local k, v = a:match("^([%w_]+)=(.*)$")
		if k then args[k] = v end
	end
	return args
end

-- Install only inside the SDK update coroutine. The launch callbacks and
-- the timing benchmarks (which run their own coroutines) stay synchronous.
local budget = tw.raisebudget
local function beginFrame()
	budget.beginFrame(playdate.getCurrentTimeMilliseconds, tw.render.ui.checkingPlacement)
	tw.raising.probe = budget.probe
end

local args = launchArgs()

if args.selftest then
	tw.sound.on = false      -- no knocks from the Simulator during self-tests
	tw.selftestRun = true    -- saves go to their own key (scenes/match.saveKey)
	tw.selftest.start(args.selftest, args.out, args.film == "1")
	function playdate.update()
		beginFrame()
		tw.selftest.update()
	end
else
	local throw, match, title = tw.scenes.throw, tw.scenes.match, tw.scenes.title
	local games, drillsScene = tw.scenes.games, tw.scenes.drills
	local optionsScene = tw.scenes.options
	local nextMatch = nil            -- names and mode on their way through the options screen
	local lastMatch = nil            -- the options of the last match (a rematch plays them again)
	local device = tw.input.device()
	local current, kind = nil, nil   -- the scene and which: "title" | "practice" | "match"
	local showReadout = false        -- System Menu "Pitch: readout": off in normal play
	local benchRun = nil
	local pending = nil              -- a scene to open on the next frame (from a menu callback)
	local open, savedMatch

	-- An error the game catches, or one it is about to stop on: printed to the
	-- console and appended to errors.txt in the Data folder with the version,
	-- build and scene (device/errlog), so it can be read off the device later.
	local function logError(where, message)
		local entry = tw.errlog.write(playdate.file, where, message, playdate.getTime())
		print("ERROR " .. (entry or tostring(message)))
	end
	tw.logError = logError

	-- "debug" in the Data folder shows the developer's items (the practice
	-- pitch's "Pitch: readout" and "bench") and records the crank traces
	-- (recorder.lua) and the frame-time log (framelog.lua). Read once at
	-- launch. Without it nothing is written to traces.jsonl or frames.jsonl,
	-- and the lines already there are left as they are.
	tw.debug = playdate.file.exists("debug")
	tw.recorder.on = tw.debug
	tw.framelog.on = tw.debug
	local menu = playdate.getSystemMenu()

	-- The throw scene of the current scene (the match keeps one inside).
	local function throwScene()
		if kind == "practice" then return current end
		if kind == "match" then return current.ts end
		if kind == "drills" then return current.ts end
		return nil
	end

	-- The throw level an older build's System Menu "Level" kept in the datastore
	-- "level" (club unless one of tw.plan.LEVELS was chosen): read, never written
	-- now; only a match saved before engine 0.9 throws at it (the Playdate's)
	local function readLevel()
		local d = playdate.datastore.read("level")
		local v = d and d.level
		for _, l in ipairs(tw.plan.LEVELS) do
			if l == v then return v end
		end
		return tw.plan.tune.defaultLevel
	end
	throw.level = readLevel()
	-- The crank's direction (the scenes' "crank"): kept in the datastore
	-- "crank", today's direction unless it was flipped; applied to
	-- swing.tune.forwardSign now and whenever it is flipped (throw.flipCrank).
	-- Only here, never in a self-test run (that branch is above), so no
	-- scenario depends on a device's saved choice.
	tw.crank.apply(tw.crank.valid(playdate.datastore.read("crank")))
	throw.crankSaved = function(flipped)
		if not tw.selftestRun then playdate.datastore.write(tw.crank.save(flipped), "crank") end
	end
	-- HOW TO THROW ended (finished, skipped through or stopped from the menu):
	-- remembered, so the drills menu no longer starts on it (scenes/drills)
	throw.howtoDone = function()
		if not tw.selftestRun then playdate.datastore.write({ seen = 2 }, "howto") end
	end

	-- the match's "Auto raise" checkmark, kept in step with the match (gameWillPause)
	local raiseItem, pendingRaise
	function playdate.gameWillPause()
		if raiseItem and kind == "match" and current and current.autoRaise then
			raiseItem:setValue(current.autoRaise.on)
		end
	end

	-- The scene's own options item, whose choice acts when the menu closes and
	-- then reads "play" again. (Until engine 0.13 a "Level" item came first: a
	-- person's throw level, which no longer changes their throw.)
	local function sceneMenu()
		menu:removeAllMenuItems()
		raiseItem = nil
		local item
		if kind == "practice" then
			-- no surface items since 1.5.0: the Black & White scene (core/scenes, the
			-- Playdate's scene) plays grass alone from Kubb Engine 1.10
			local pitchItems = { "play", "how to", "crank", "reset", "drill", "batons", "title" }
			if tw.debug then
				table.insert(pitchItems, 4, "readout")
				table.insert(pitchItems, #pitchItems, "bench")
			end
			item = menu:addOptionsMenuItem("Pitch", pitchItems, "play", function(v)
				if v == "how to" then
					if current.howto then throw.stopHowTo(current) else throw.showHowTo(current) end
				elseif v == "crank" then
					throw.flipCrank(current)
				elseif v == "readout" then
					-- debug only: the line under the rail after each throw
					showReadout = not showReadout
					current.showReadout = showReadout
				elseif v == "reset" then
					throw.reset(current)
				elseif v == "drill" or v == "batons" then
					throw.setDrill(current, v == "drill")
				elseif v == "bench" then
					local scene = current
					benchRun = tw.benchscreen.start(function() throw.draw(scene) end)
				elseif v == "title" then
					pending = "title"
				end
				item:setValue("play")
			end)
		elseif kind == "title" then
			menu:addMenuItem("Games", function() pending = "games" end)
		elseif kind == "drills" then
			-- leave a run part way, unrecorded: for the drills menu or the title
			item = menu:addOptionsMenuItem("Drill", { "play", "crank", "menu", "title" }, "play", function(v)
				if v == "crank" then
					throw.flipCrank(current.ts)
				elseif v == "menu" then
					drillsScene.quit(current)
				elseif v == "title" then
					pending = "title"
				end
				item:setValue("play")
			end)
		elseif kind == "match" then
			item = menu:addOptionsMenuItem("Match", { "play", "crank", "sheet", "resign", "title" }, "play", function(v)
				if v == "crank" then
					throw.flipCrank(current.ts)
				elseif v == "sheet" then
					match.showSheet(current)
				elseif v == "resign" then
					match.resign(current)
				elseif v == "title" then
					pending = "title"
				end
				item:setValue("play")
			end)
			-- (1.1.0) raising for the rest of the game, both teams' (B REST OF GAME in
			-- the raise view before); only where raising is by hand
			if current and current.byHand then
				raiseItem = menu:addCheckmarkMenuItem("Auto raise", current.autoRaise.on, function(on)
					if budget.paused then pendingRaise = on
					else match.setAutoRaise(current, on) end
				end)
			end
		end
	end

	-- A match saved by a build before teams of several players (save
	-- version 1) is not resumed: it is deleted at launch (Jamie, 2026-11-15,
	-- docs/PLAYERS.md decision 9). One saved on another Kubb Engine major.minor
	-- (including build 27 on 1.13.3) is set aside as "match-old" and never
	-- resumed. A finished match whose commit
	-- was cut short is finished whatever engine wrote it (device/savetag).
	local interruptedFinish, saveAction
	pcall(function()
		interruptedFinish, saveAction = tw.savedmatch.atLaunch("match")
	end)

	-- A line about the match saved in progress ("ASH V BIRCH, TURN 7"), or
	-- nil when there is none (or it cannot be read back).
	-- A save that does not read back as expected (a damaged file) is no
	-- save: nothing here may stop the game launching.
	local function savedLine()
		local d = playdate.datastore.read("match")
		if not tw.savetag.fits(d) or not tw.save.unpack(d) then return nil end
		local t = d.game.teams
		return string.upper(t.A.name .. " V " .. t.B.name) .. ", TURN " .. d.game.turn
	end
	function savedMatch()
		local ok, line = pcall(savedLine)
		if ok and type(line) == "string" then return line end
		return nil
	end

	-- B RESUME (or a finish cut short at launch): the match saved in progress, as the
	-- match scene left it (open, through savedmatch.open)
	local function resumeMatch(saved)
		local opts
		opts, lastMatch = tw.savedmatch.resumeOptions(saved or playdate.datastore.read("match"))
		kind = "match"
		current = match.new(device, opts)
		match.enter()
	end

	function open(which, saved)
		if kind == "match" and current and not match.canLeave(current) then
			current.exit = nil
			return
		end
		kind = which
		-- a scene left during the king burst's flash must not leave the
		-- screen inverted (render/burst)
		playdate.display.setInverted(false)
		if which == "practice" then
			-- PRACTICE: the drills menu (scenes/drills); its OPEN PITCH is "pitch"
			kind = "drills"
			current = drillsScene.new(device)
			current.showReadout = showReadout
			drillsScene.enter()
		elseif which == "pitch" or which == "howto" then
			-- OPEN PITCH, or HOW TO THROW over it (HOW TO PLAY's last card)
			kind = "practice"
			current = throw.new(device)
			-- the practising player's throw level (scenes/drills), else the System Menu's
			current.level = drillsScene.practiceLevel()
			if which == "howto" then throw.showHowTo(current) end
			throw.enter()
		elseif which == "howtoplay" then
			-- HOW TO PLAY: the rules on six cards (the drills menu's last item);
			-- the last card leads into HOW TO THROW ("howto")
			kind = "howtoplay"
			current = tw.scenes.howtoplay.new(device)
			tw.scenes.howtoplay.enter()
		elseif which == "match" or which == "vs" then
			-- PASS + PLAY or VS PLAYDATE: the teams first (scenes/teams)
			kind = "teams"
			current = tw.scenes.teams.new(device, which)
			tw.scenes.teams.enter()
		elseif which == "players" then
			-- the saved players (scenes/players)
			kind = "players"
			current = tw.scenes.players.new(device)
			tw.scenes.players.enter()
		elseif which == "games" then
			-- the games list and score sheets (scenes/games)
			kind = "games"
			current = games.new(device)
			games.enter()
		elseif which == "options" then
			-- the match options after the names (scenes/options)
			kind = "options"
			current = optionsScene.new(device, nextMatch.vs and "vs" or "match")
			optionsScene.enter()
		elseif which == "play" or which == "rematch" then
			-- the match itself: the names just entered, or the last match's again
			kind = "match"
			current = match.new(device, lastMatch)
			match.enter()
		elseif which == "resume" and (saved or savedMatch()) then
			-- the match saved in progress (core/save), on from where it was left; a save
			-- that will not open is set aside and the title opens (savedmatch.open)
			local opened, err = tw.savedmatch.open("match", function() resumeMatch(saved) end)
			if not opened then
				logError("resume", "could not resume the saved match: " .. tostring(err))
				current, kind = nil, nil
				return open("title")
			end
		else
			kind = "title"
			current = title.new(device, savedMatch(), not drillsScene.howtoSeen(), saveAction == "aside")
			saveAction = nil
			title.enter()
		end
		local ts = throwScene()
		if ts then
			ts.showReadout = showReadout
			-- the nudge names the item the flip is in
			throw.setMenuName(ts, (kind == "practice" and "PITCH") or (kind == "match" and "MATCH") or "DRILL")
		end
		sceneMenu()
	end

	-- Damaged saves must still allow the title to open.
	if not interruptedFinish or not pcall(open, "resume", interruptedFinish) then
		current, kind = nil, nil
		open("title")
	end

	interruptedFinish = nil

	-- The system quits the game (the Home button, a crash report aside) or
	-- puts the device to sleep: a match in progress is saved once more, so
	-- nothing since the last throw's save is lost (Catalog guidelines).
	local function saveForSystem()
		-- Keep the last complete checkpoint if a rule is still resolving.
		if budget.paused then return end
		if kind == "match" and current then
			local ok, err = pcall(match.saveNow, current)
			if not ok then logError("save on exit", err) end
		end
	end
	function playdate.gameWillTerminate() saveForSystem() end
	function playdate.deviceWillSleep() saveForSystem() end

	-- Testing on the device over hours (a bench, installs): a file named
	-- "nolock" in the Data folder keeps the game from auto-locking. Read once
	-- at launch; delete the file when the testing is done.
	tw.noLock = playdate.file.exists("nolock")
	if tw.noLock then playdate.setAutoLockDisabled(true) end

	-- the device autobench (autobench.lua): a file named "autobench" in the
	-- Data folder at launch runs it once before the game
	local autoRun = playdate.file.exists(tw.autobench.flag) and tw.autobench.start() or nil
	-- the device soak (soak.lua): a file named "soak" runs whole matches
	-- unattended once, after any autobench
	local soakWanted = playdate.file.exists(tw.soak.flag)
	local soakRun = nil
	-- the device performance check (perfbench.lua): a file named "perfbench"
	-- runs its fixed scenes once, after any autobench, before any soak
	local perfWanted = playdate.file.exists(tw.perfbench.flag)
	local perfRun = nil

	local function frame()
		if autoRun then
			if tw.autobench.update(autoRun) then autoRun = nil end
			return
		end
		if perfWanted then
			perfWanted = false
			perfRun = tw.perfbench.start()
		end
		if perfRun then
			if tw.perfbench.update(perfRun) then perfRun = nil; open("title") end
			return
		end
		beginFrame()
		if soakWanted then
			soakWanted = false
			soakRun = tw.soak.start()
		end
		if soakRun then
			if tw.soak.update(soakRun) then soakRun = nil; open("title") end
			return
		end
		if benchRun then
			if tw.benchscreen.update(benchRun) then benchRun = nil end
			return
		end
		if pendingRaise ~= nil then
			if kind == "match" then match.setAutoRaise(current, pendingRaise) end
			pendingRaise = nil
		end
		if pending then
			local which = pending
			pending = nil
			open(which)
		end
		if kind == "practice" then
			throw.update(current)
			throw.draw(current)
		elseif kind == "match" then
			match.update(current)
			if current.exit then return open(current.exit) end
			match.draw(current)
		elseif kind == "drills" then
			drillsScene.update(current)
			if current.exit then return open(current.exit == "practice" and "pitch" or current.exit) end
			drillsScene.draw(current)
		elseif kind == "howtoplay" then
			tw.scenes.howtoplay.update(current)
			if current.exit then return open(current.exit) end
			tw.scenes.howtoplay.draw(current)
		elseif kind == "players" then
			tw.scenes.players.update(current)
			if current.exit then return open(current.exit) end
			tw.scenes.players.draw(current)
		elseif kind == "games" then
			games.update(current)
			if current.exit then return open(current.exit) end
			games.draw(current)
		elseif kind == "teams" then
			tw.scenes.teams.update(current)
			if current.done then
				-- then the match options
				nextMatch = { vs = (current.mode == "vs") and "B" or nil, teams = tw.scenes.teams.teams(current) }
				return open("options")
			end
			if current.exit then return open(current.exit) end
			tw.scenes.teams.draw(current)
		elseif kind == "options" then
			optionsScene.update(current)
			if current.done then
				lastMatch = optionsScene.apply(current, nextMatch)
				return open("play")
			end
			if current.back then return open(nextMatch.vs and "vs" or "match") end
			optionsScene.draw(current)
		else
			title.update(current)
			if current.exit then return open(current.exit) end
			title.draw(current)
		end
	end

	-- Every frame runs under xpcall so an error is logged with its traceback, the
	-- version and the scene, then raised again (with that traceback) for the
	-- system's crash screen. xpcall lets the raise budget yield to the SDK as
	-- before. A match keeps its last save (before each throw, after each raise),
	-- which B RESUME opens on the next launch.
	local function traced(message)
		return debug.traceback(tostring(message), 2)
	end
	function playdate.update()
		local ok, err = xpcall(frame, traced)
		if not ok then
			logError(kind or "launch", err)
			error(err, 0)
		end
	end
end
