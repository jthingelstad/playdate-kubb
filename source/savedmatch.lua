-- The match saved in progress, as the game finds it at launch and as B RESUME opens
-- it (main.lua; the "old-save" self-test runs both on its own key). device/savetag decides; this does
-- the files. Nothing here may stop the game launching: main.lua calls it in a pcall.
import "core/tw"
import "device/savetag"

local savedmatch = {}

-- Resume restores the scene and its pending work. A rematch uses the saved settings
-- with a fresh engine, including the computer's level when its lineup records one.
function savedmatch.resumeOptions(d)
	local m, opts = tw.save.unpack(d)
	local togoOn = not d.togoOff
	local cpu = opts.vs and m.lineup and m.lineup[opts.vs] and m.lineup[opts.vs][1]
	local resume = { vs = opts.vs, names = opts.names, teams = opts.teams, autoSettle = opts.autoSettle,
		set = opts.set, wind = opts.wind, autoRaise = opts.autoRaise, resume = m, togo = togoOn,
		togoPending = d.togo == true, completion = d.completion }
	-- An interrupted result can still name the former Kid computer.
	-- Change only the next game. The checkpoint keeps its original bytes.
	local computer = cpu and cpu.level
	if computer == "kid" then computer = "club" end
	local rematch = { vs = opts.vs, names = opts.names, teams = opts.teams, autoSettle = opts.autoSettle,
		set = opts.set, wind = opts.wind, surface = m.game.surface, opening = m.game.opening,
		computer = computer, togo = togoOn }
	return resume, rematch
end

-- The save at key moved out of the way, to <key>-old (replacing an older one), so it
-- is never resumed and its bytes are still there to read off the Data folder. The
-- old builds' side file (<key>-raise, scenes/match) goes with it. If the move fails
-- keep the original for the next launch. savetag.fits still refuses it.
function savedmatch.setAside(key)
	local file = playdate.file
	local from, to = key .. ".json", key .. "-old.json"
	if file.exists(from) and not file.rename(from, to) then return end
	if file.exists(key .. "-raise.json") then file.delete(key .. "-raise.json") end
end

-- Reads the save at key and does what device/savetag says: a save of another save
-- version is deleted, one from another engine (or untagged, game 1.4.0 and before)
-- set aside. Returns the save when it is a finished match whose commit was cut short
-- (to finish now), else nil; and savetag.launch's word.
function savedmatch.atLaunch(key)
	local d = playdate.datastore.read(key)
	local what = tw.savetag.launch(d)
	if what == "drop" then
		playdate.datastore.delete(key)
	elseif what == "aside" then
		savedmatch.setAside(key)
	end
	return (what == "finish") and d or nil, what
end

-- Opens the save at key with open(), and a save that fails to open (core/save hands
-- back a table the match scene cannot play: a field of the wrong type, a missing
-- piece list) is set aside like another engine's, so the title stops offering it and
-- B RESUME cannot stop the game again on the next launch. Returns true when it opened,
-- else false and the error.
function savedmatch.open(key, open)
	local ok, err = pcall(open)
	if ok then return true end
	pcall(savedmatch.setAside, key)
	return false, err
end

tw.savedmatch = savedmatch
