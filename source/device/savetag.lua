-- The Kubb Engine a resume save was written on (game 1.5.0, Kubb Engine 1.11.0), and
-- what the game does with the save it finds at launch. Pure: no playdate.*;
-- tests/lua/test_savetag.lua holds it, with a real save from game 1.4.0 build 22
-- (core 1.8.0) in tests/fixtures/saves/.
--
-- From 1.10.0 the engine shares a match only with its own major.minor (kubb-engine
-- CHANGELOG 1.10.0 and 1.11.0: "neither loads, migrates nor replays" an older one),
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

-- "1.11" for "1.11.0", nil for anything else
function savetag.line(v)
	if type(v) ~= "string" then return nil end
	return v:match("^(%d+%.%d+)%.%d+")
end

-- the save table d, tagged with this build's engine
function savetag.tag(d)
	d.engine = tw.engine.version
	return d
end

-- Was d written on this build's engine line?
function savetag.fits(d)
	local mine = savetag.line(tw.engine.version)
	return type(d) == "table" and mine ~= nil and savetag.line(d.engine) == mine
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
