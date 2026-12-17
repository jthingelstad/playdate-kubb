-- device/savetag: launch decisions, saved options and player data. The build 27
-- fixtures at the end cover a hand-off and a result waiting to be written.
-- Earlier saves made in the Simulator by the match scene of each build:
--   tests/fixtures/saves/match-engine-1.8.0-build-22.json: game 1.4.0 build 22 (core
--   1.8.0), a VS PLAYDATE match on sand with light wind at turn 4, with no engine tag;
--   tests/fixtures/saves/match-engine-1.11.0-build-23.json: game 1.5.0 build 23 (core
--   1.11.0, main at 618c693), a VS PLAYDATE match on grass at turn 3 (B's toss, a1 and
--   a2 down), tagged "1.11.0" (scene.persist under its own key, 2026-12-02).
-- Both must be set aside, never resumed; the same save tagged with this engine resumes.
-- A save tagged with an engine in `savetag.sameCore` resumes too, and each entry is held
-- to its proof here: that engine's own engine-core.json (tests/fixtures/engine-core/)
-- lists the same core/ files with the same sha256 as this build's.
-- The settings a player keeps beside it do not depend on the engine and read back.
import "savedmatch"
import "core/matchopts"
import "device/crank"
import "core/history"
import "core/roster"
local savetag, save, matchopts = tw.savetag, tw.save, tw.matchopts

local here = (arg and arg[0] and arg[0]:match("^(.*)/tests/lua/[^/]*$")) or "."

-- A small JSON reader for the fixture (the Playdate's datastore writes JSON).
local function decode(s)
	local i = 1
	local function ws() i = s:find("[^ \t\r\n]", i) or #s + 1 end
	local value
	local function str()
		local out, j = {}, i + 1
		while true do
			local c = s:sub(j, j)
			if c == '"' then i = j + 1; return table.concat(out) end
			if c == "\\" then
				local e = s:sub(j + 1, j + 1)
				local map = { b = "\b", f = "\f", n = "\n", r = "\r", t = "\t" }
				if e == "u" then
					out[#out + 1] = utf8.char(tonumber(s:sub(j + 2, j + 5), 16)); j = j + 6
				else
					out[#out + 1] = map[e] or e; j = j + 2
				end
			else
				out[#out + 1] = c; j = j + 1
			end
		end
	end
	function value()
		ws()
		local c = s:sub(i, i)
		if c == "{" then
			local t = {}
			i = i + 1; ws()
			if s:sub(i, i) == "}" then i = i + 1; return t end
			while true do
				ws()
				local k = str()
				ws(); assert(s:sub(i, i) == ":", "json: ':' at " .. i); i = i + 1
				t[k] = value()
				ws()
				local d = s:sub(i, i); i = i + 1
				if d == "}" then return t end
				assert(d == ",", "json: ',' at " .. i)
			end
		elseif c == "[" then
			local t = {}
			i = i + 1; ws()
			if s:sub(i, i) == "]" then i = i + 1; return t end
			while true do
				t[#t + 1] = value()
				ws()
				local d = s:sub(i, i); i = i + 1
				if d == "]" then return t end
				assert(d == ",", "json: ',' at " .. i)
			end
		elseif c == '"' then return str()
		elseif s:sub(i, i + 3) == "true" then i = i + 4; return true
		elseif s:sub(i, i + 4) == "false" then i = i + 5; return false
		elseif s:sub(i, i + 3) == "null" then i = i + 4; return nil
		else
			local n = s:match("^-?%d+%.?%d*[eE]?[-+]?%d*", i)
			assert(n and #n > 0, "json: a value at " .. i)
			i = i + #n
			return tonumber(n)
		end
	end
	local v = value()
	return v
end

local function fixture(name)
	local f = assert(io.open(here .. "/tests/fixtures/saves/" .. (name or "match-engine-1.8.0-build-22.json")))
	local s = f:read("a")
	f:close()
	return decode(s)
end

test("savetag: the fixture is build 22's save of a match in progress", function()
	local d = fixture()
	expect.eq(d.v, save.version, "save version")
	expect.eq(d.engine, nil, "no engine tag before game 1.5.0")
	expect.eq(d.game.surface, "Sand")
	expect.eq(d.game.turn, 4)
	expect.eq(d.opts.vs, "B")
	expect.truthy(d.game.phase ~= "over", "in progress")
end)

test("savetag: build 22's save is set aside, never resumed", function()
	local d = fixture()
	expect.eq(savetag.fits(d), false, "fits")
	expect.eq(savetag.launch(d), "aside")
end)

local BUILD23 = "match-engine-1.11.0-build-23.json"

test("savedmatch: a rematch keeps the opening, throw to go and computer from the saved game", function()
	local d = fixture(BUILD23)
	d.togoOff, d.lineup.B[1].level = true, "beginner"
	local resume, rematch = tw.savedmatch.resumeOptions(d)
	expect.eq(resume.resume.game.turn, d.game.turn)
	expect.eq(resume.autoSettle, true)
	expect.eq(rematch.names.B, "Birch")
	expect.eq(rematch.vs, "B")
	expect.eq(rematch.autoSettle, true)
	expect.eq(rematch.surface, "Grass")
	expect.eq(rematch.opening, "2-4-6")
	expect.eq(rematch.computer, "beginner")
	expect.eq(rematch.rules, nil)
	expect.eq(rematch.togo, false)
	local _, legacy = tw.savedmatch.resumeOptions(fixture(BUILD23))
	expect.eq(legacy.computer, nil, "a lineup without a level")
	expect.eq(legacy.togo, true, "a standard match with no THROW TO GO preference")
end)

test("savetag: the second fixture is build 23's tagged save of a match in progress", function()
	local d = fixture(BUILD23)
	expect.eq(d.v, save.version, "save version")
	expect.eq(d.engine, "1.11.0", "build 23's engine tag")
	expect.eq(d.game.surface, "Grass")
	expect.eq(d.game.turn, 3)
	expect.eq(d.game.phase, "toss")
	expect.eq(d.opts.vs, "B")
	expect.truthy(d.completion == nil, "no finish cut short")
	expect.truthy(save.unpack(d), "core/save still unpacks it")
end)

test("savetag: build 23's save (core 1.11) is set aside on this engine, never resumed", function()
	expect.truthy(savetag.line(tw.engine.version) ~= "1.11", "this build is past the 1.11 line")
	local d = fixture(BUILD23)
	expect.eq(savetag.fits(d), false, "fits")
	expect.eq(savetag.launch(d), "aside")
	-- re-tagged with this engine, the same bytes resume
	savetag.tag(d)
	expect.eq(savetag.launch(d), "resume", "the same save on this engine")
	-- and finished with its commit cut short, it is still finished
	local e = fixture(BUILD23)
	e.game.phase = "over"
	e.completion = { time = { year = 2026, month = 12, day = 2, hour = 7, min = 38 } }
	expect.eq(savetag.launch(e), "finish", "a 1.11 finish cut short")
end)

test("savetag: the same save on this engine resumes; another line does not", function()
	local d = fixture()
	savetag.tag(d)
	expect.eq(d.engine, tw.engine.version)
	expect.eq(savetag.launch(d), "resume")
	-- this engine's patch releases share a match (3.2.x)
	local line = savetag.line(tw.engine.version)
	d.engine = line .. ".9"
	expect.eq(savetag.launch(d), "resume", "a later patch")
	-- (1.12.0 shared the core until game 1.7.0's engine 1.13.3 changed it)
	for _, v in ipairs { "1.12.0", "1.12.1", "1.12.9", "1.11.0", "1.11.9", "1.10.0", "1.8.0", "0.18.0", "2.13.0", "", "1.13", 1.13, "1.12", 1.12 } do
		d.engine = v
		expect.eq(savetag.launch(d), "aside", tostring(v))
	end
end)

local function readJSON(path)
	local f = assert(io.open(here .. "/" .. path), path)
	local s = f:read("a")
	f:close()
	return decode(s)
end

test("savetag: every engine in sameCore has this build's core, file for file", function()
	local mine = readJSON("engine-core.json")
	expect.eq(mine.version, tw.engine.version, "engine-core.json names this build's engine")
	for _, v in ipairs(savetag.sameCore) do
		expect.truthy(savetag.line(v) ~= savetag.line(tw.engine.version), v .. " is another line")
		local theirs = readJSON("tests/fixtures/engine-core/" .. v .. ".json")
		expect.eq(theirs.version, v, v .. "'s manifest")
		expect.eq(theirs.tag, "v" .. v, v .. "'s tag")
		local n = 0
		for file, sha in pairs(mine.files) do
			if file:match("^core/") then
				n = n + 1
				expect.eq(theirs.files[file], sha, v .. " " .. file)
			end
		end
		for file in pairs(theirs.files) do
			if file:match("^core/") then
				expect.truthy(mine.files[file] ~= nil, v .. " has " .. file .. ", this build does not")
			end
		end
		expect.truthy(n > 40, "the core's files are listed (" .. n .. ")")
	end
end)

test("savetag: build 24's save (core 1.12.0) is set aside since engine 1.13.3", function()
	-- build 24 wrote build 23's save shape (core/save is unchanged since 1.11) tagged
	-- "1.12.0": build 23's real save with that tag. Engine 1.13.3 changed core/howto and
	-- added core/watch, so 1.12.0's core is no longer this build's (savetag.sameCore)
	local d = fixture(BUILD23)
	d.engine = "1.12.0"
	expect.eq(savetag.fits(d), false, "fits")
	expect.eq(savetag.launch(d), "aside")
	expect.truthy(save.unpack(d), "core/save still unpacks it")
end)

test("savetag: a finished match cut short is finished, whatever engine; other saves", function()
	local d = fixture()
	d.game.phase = "over"
	d.completion = { time = { year = 2026, month = 12, day = 2, hour = 1, min = 0 } }
	expect.eq(savetag.launch(d), "finish", "untagged finish")
	expect.eq(savetag.launch(nil), "none")
	expect.eq(savetag.launch("junk"), "drop")
	expect.eq(savetag.launch({ v = 1, game = {} }), "drop", "save version 1")
	expect.eq(savetag.launch({ v = save.version }), "drop", "no game")
end)

test("savetag: what a player keeps beside the save reads back on this engine", function()
	-- the match options build 22 kept with SAND (2) and snow (3): grass, the rest kept
	for _, surf in ipairs { 2, 3 } do
		local c = matchopts.valid { surface = surf, opening = 2, raising = 2, wind = 3, computer = 3 }
		expect.eq(matchopts.value(c, "surface"), "Grass", "kept surface " .. surf)
		expect.eq(matchopts.value(c, "opening"), "six")
		expect.eq(matchopts.value(c, "raising"), "auto")
		expect.eq(matchopts.value(c, "wind"), "strong")
		expect.eq(matchopts.value(c, "computer"), "pro")
	end
	-- the crank's direction
	expect.eq(tw.crank.valid { flipped = true }, true, "crank flipped")
	-- the roster and a player's history (core/roster, core/history) clean what they are given
	local r = tw.roster.valid { next = 3, players = { { key = "p1", name = "Mighty Maple" }, { key = "p2", name = "Ash" } } }
	expect.eq(#r.players, 2, "roster players")
	local h = tw.history.valid { games = { { d = "2026-11-29 23:01", f = "2026-11-29-2301-jamie-v-backyard.txt" } } }
	expect.eq(#h.games, 1, "history games")
end)

-- Written with save.write and savetag.tag by the build 27 Simulator after two misses.
test("savetag: 1.7.1 passes the device to Birch but cannot resume on 3.2", function()
	local d = fixture("match-engine-1.13.3-build-27.json")
	expect.eq(d.engine, "1.13.3")
	expect.eq(d.game.turn, 2)
	expect.eq(d.game.teams.B.name, "Birch")
	expect.eq(savetag.launch(d), "aside")
end)

-- A resignation saved with the 1.7.1 core and its own match.file output.
test("savedmatch: an interrupted Kid result keeps its original sheet and rematches against Club", function()
	import "core/gamefile"
	local d = fixture("finish-kid-build-27.json")
	expect.eq(savetag.launch(d), "finish")
	local resume, rematch = tw.savedmatch.resumeOptions(d)
	expect.eq(resume.resume.game.phase, "over")
	expect.eq(resume.resume.lineup.B[1].level, "kid")
	local bytes = resume.completion.bytes
	expect.truthy(bytes:find('[Base kubbs "3"]', 1, true))
	expect.eq(tw.gamefile.parse(bytes).winner, "B")
	expect.eq(rematch.rules, nil)
	expect.eq(rematch.computer, "club")
end)

test("practice: all seven drills keep earlier records after another run", function()
	import "core/drills"
	expect.eq(#tw.drills.list, 7)
	local records = {}
	for _, d in ipairs(tw.drills.list) do
		records[d.id] = { best = 1, last = { 1 }, possible = d.of, points = 1, runs = 1 }
		local run = tw.drills.newRun(d)
		for i = 1, d.throws do
			expect.truthy(tw.drills.setup(d, run))
			expect.eq(tw.drills.tally(d, run, {}), i == d.throws)
		end
		local r = tw.drills.record(records, d, run)
		expect.eq(r.best, 1)
		expect.eq(r.runs, 2)
		expect.eq(r.last[1], 1)
		expect.eq(r.last[2], 0)
	end
end)
