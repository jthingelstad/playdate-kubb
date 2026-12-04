-- The Kubb Engine a resume save was written on (since game 1.5.0), and what the game
-- does with the save it finds at launch. Pure: no playdate.*; tests/lua/test_savetag.lua
-- holds it, with real saves from game 1.4.0 build 22 (core 1.8.0, untagged) and game
-- 1.5.0 build 23 (core 1.11.0, tagged "1.11.0") in tests/fixtures/saves/. Game 1.6.1
-- (core 1.13.0) sets both aside and resumes game 1.6.0 build 24's ("1.12.0"): see
-- `savetag.sameCore`.
--
-- From 1.10.0 the engine shares a match only with its own major.minor (kubb-engine
-- CHANGELOG 1.10.0 to 1.13.0: "neither loads, migrates nor replays" an older one),
-- and the owner suspended backward compatibility (2026-12-01: "drop backward
-- compatibility and playing saved games as a requirement until we get further along").
-- So the match scene writes the engine's version into its save (`engine`), and a save
-- with none (every build to 1.4.0 build 22) or another major.minor is not resumed: the
-- game starts, and main.lua sets it aside as `<key>-old` (docs/notes/match.md "Saves
-- from another engine"). core/save is the engine's and unchanged: the tag rides beside
-- its fields, as the Playdate's own `togo` and `completion` do.
--
-- A save whose match is over and whose finish was cut short (`completion`, the game
-- file's bytes and name) is still finished whatever engine wrote it: finishing replays
-- no throw, it writes the game file and the players' histories.
import "core/tw"
import "core/save"
import "engine/version"

local savetag = {}

-- "1.13" for "1.13.0", nil for anything else
function savetag.line(v)
	if type(v) ~= "string" then return nil end
	return v:match("^(%d+%.%d+)%.%d+")
end

-- the save table d, tagged with this build's engine
function savetag.tag(d)
	d.engine = tw.engine.version
	return d
end

-- Engine versions whose vendored core/ is byte for byte this build's, so a match saved
-- on one plays on this build exactly as it would have there: same rules, same physics,
-- same save format. Only an exact version is listed, never a line. Kubb Engine 1.13.0
-- changed no file under core/ from 1.12.0, so build 24's saves resumed on build 25; 1.13.3
-- changed core/howto and added core/watch, so 1.12.0 left the list with game 1.7.0 (build
-- 24 was never released, and the device has build 23). Empty today.
-- tests/lua/test_savetag.lua holds each entry to its proof: the version's own
-- engine-core.json, kept in tests/fixtures/engine-core/<version>.json, must list the
-- same core/ files with the same sha256 as this build's engine-core.json, which
-- `make vendor-check` holds to source/core. The next sync that changes the core fails
-- that test until the entry is removed.
savetag.sameCore = {}

local function sameCore(v)
	for _, s in ipairs(savetag.sameCore) do
		if v == s then return true end
	end
	return false
end

-- Was d written on this build's engine line, or on an engine with this build's core?
function savetag.fits(d)
	local mine = savetag.line(tw.engine.version)
	if type(d) ~= "table" or mine == nil then return false end
	return savetag.line(d.engine) == mine or sameCore(d.engine)
end

-- What to do with the datastore's save d at launch:
--   "none"    nothing there
--   "drop"    not a save of this save version (core/save: version 1, or not a table
--             of the shape): deleted, as since 2026-11-15
--   "finish"  a finished match whose commit was cut short: finished (matchfinish)
--   "resume"  this engine's: offered on the title (B RESUME)
--   "aside"   another engine's, or untagged: set aside, never resumed
function savetag.launch(d)
	if d == nil then return "none" end
	if type(d) ~= "table" or d.v ~= tw.save.version or type(d.game) ~= "table" then return "drop" end
	if type(d.completion) == "table" and d.game.phase == "over" then return "finish" end
	if savetag.fits(d) then return "resume" end
	return "aside"
end

tw.savetag = savetag
