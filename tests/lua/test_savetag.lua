-- device/savetag (game 1.5.0, Kubb Engine 1.11): what the game does at launch with the
-- match saved in progress. The fixture tests/fixtures/saves/match-engine-1.8.0-build-22.json
-- is a real save: game 1.4.0 build 22 (core 1.8.0) wrote it in the Simulator, a VS
-- PLAYDATE match on sand with light wind, saved by the match scene at turn 4. It must be
-- set aside, never resumed; the same save tagged with this engine resumes. The settings
-- a player keeps beside it do not depend on the engine and read back.
import "device/savetag"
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

local function fixture()
	local f = assert(io.open(here .. "/tests/fixtures/saves/match-engine-1.8.0-build-22.json"))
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

test("savetag: the same save on this engine resumes; another line does not", function()
	local d = fixture()
	savetag.tag(d)
	expect.eq(d.engine, tw.engine.version)
	expect.eq(savetag.launch(d), "resume")
	-- this engine's patch releases share a match (1.11.x)
	local line = savetag.line(tw.engine.version)
	d.engine = line .. ".9"
	expect.eq(savetag.launch(d), "resume", "a later patch")
	for _, v in ipairs { "1.10.0", "1.8.0", "0.18.0", "2.11.0", "", "1.11", 1.11 } do
		d.engine = v
		expect.eq(savetag.launch(d), "aside", tostring(v))
	end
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

test("savetag: what a player keeps beside the save reads back on engine 1.11", function()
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
