-- Scenario "old-save" (game 1.5.0, Kubb Engine 1.11): a match saved in progress by
-- an older build is set aside at launch, never resumed, and the game starts.
-- savedmatch.atLaunch (what main.lua runs on "match") is run on the self-test key:
--   1. a save as game 1.4.0 build 22 wrote it (core/save, which is unchanged, with
--      no engine tag; tests/lua/test_savetag.lua reads a real one from that build):
--      "aside": the key reads back as nothing and selftest-match-old holds its bytes,
--      and an old build's side file (<key>-raise) goes with it;
--   2. the same save tagged with this build's engine: "resume", left where it is;
--   3. a save tagged 1.10.0: "aside";
--   4. an untagged finished match whose commit was cut short: "finish", handed back.
-- Frame 1: the title as it opens after 1, with no B RESUME line.
-- Self-test keys only (selftest-match, selftest-match-old), deleted afterwards.
import "core/tw"
import "core/save"
import "core/match"
import "core/names"
import "scenes/title"
import "savedmatch"
import "input"

local cmatch, save, savedmatch, savetag = tw.match, tw.save, tw.savedmatch, tw.savetag
local KEY, OLD = "selftest-match", "selftest-match-old"
local MISS = {}

local function aMatch()
	local m = cmatch.new { start = { year = 2026, month = 11, day = 29, hour = 20, min = 5 },
		teams = tw.names.teams { A = "Ash", B = "Birch" } }
	m.game:throwBaton(MISS); m.game:throwBaton(MISS)
	return m
end

-- as build 22's scenes/match wrote it: core/save's table and the Playdate's own fields
local function write(engine, over)
	local m = aMatch()
	if over then cmatch.resign(m) end
	save.write(m, { names = { A = "Ash", B = "Birch" } }, function(d)
		d.togoOff = true
		if over then d.completion = { time = { year = 2026, month = 11, day = 29, hour = 20, min = 9 } } end
		d.engine = engine
		playdate.datastore.write(d, KEY)
	end)
end

tw.selftest.scenarios["old-save"] = {
	step = function(ctx)
		local notes = {}
		-- 1: untagged, as build 22 left it, with an old build's side file beside it
		playdate.datastore.write({ start = "2026-11-29 20:5", raise = "auto" }, KEY .. "-raise")
		write(nil)
		local fin, what = savedmatch.atLaunch(KEY)
		if what ~= "aside" or fin ~= nil then error("an untagged save: " .. tostring(what)) end
		if playdate.datastore.read(KEY) ~= nil then error("the untagged save is still there") end
		local old = playdate.datastore.read(OLD)
		if type(old) ~= "table" or old.v ~= save.version or not save.unpack(old) then error("the save set aside is not its bytes") end
		if playdate.file.exists(KEY .. "-raise.json") then error("the side file stayed") end
		notes[#notes + 1] = "untagged aside"
		-- the title as it opens now: no B RESUME line
		local title = tw.scenes.title
		title.draw(title.new(tw.input.scripted({}), nil, false))
		ctx:capture()
		-- 2: this engine's
		write(tw.engine.version)
		fin, what = savedmatch.atLaunch(KEY)
		if what ~= "resume" or fin ~= nil then error("this engine's save: " .. tostring(what)) end
		local d = playdate.datastore.read(KEY)
		if not (savetag.fits(d) and save.unpack(d)) then error("this engine's save did not stay") end
		notes[#notes + 1] = "1.11 kept"
		-- 3: the engine before (a second set-aside replaces the first)
		write("1.10.0")
		fin, what = savedmatch.atLaunch(KEY)
		if what ~= "aside" or playdate.datastore.read(KEY) ~= nil then error("a 1.10 save: " .. tostring(what)) end
		if (playdate.datastore.read(OLD) or {}).engine ~= "1.10.0" then error("the second set-aside did not replace the first") end
		notes[#notes + 1] = "1.10 aside"
		-- 4: a finished match from build 22 whose commit was cut short
		write(nil, true)
		fin, what = savedmatch.atLaunch(KEY)
		if what ~= "finish" or type(fin) ~= "table" or fin.game.phase ~= "over" then error("an interrupted finish: " .. tostring(what)) end
		notes[#notes + 1] = "untagged finish kept"
		playdate.datastore.delete(KEY)
		playdate.datastore.delete(OLD)
		ctx.note = table.concat(notes, ", ")
		return true
	end,
}
