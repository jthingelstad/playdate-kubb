-- Commit a finished Playdate match. Its resume save holds the final position
-- and chosen filename before any archive or player file changes. Every install
-- is a whole-file replacement, so an interrupted commit can run again.
import "core/tw"
import "core/history"
import "players"

local finish = {}
local file = playdate.file

local function readBytes(path, length)
	local f = assert(file.open(path, file.kFileRead))
	local bytes = f:read(length)
	f:close()
	return bytes
end

local function install(path, bytes)
	local tmp = path .. ".tmp"
	local f = assert(file.open(tmp, file.kFileWrite))
	local wrote, count, err = pcall(f.write, f, bytes)
	local closed, result, closeErr = pcall(f.close, f)
	-- SDK 3.1.2 returns no values for a successful close. Verify the
	-- closed file too, before publishing anything to the Games list.
	assert(wrote and count == #bytes, err or "incomplete write: " .. tmp)
	assert(closed and (result == nil or result == true or result == 0) and not closeErr, closeErr or "close failed: " .. tmp)
	assert(file.getSize(tmp) == #bytes and readBytes(tmp, #bytes) == bytes, "incomplete file: " .. tmp)
	assert(file.rename(tmp, path), "could not install " .. path)
end

local function remove(path)
	if file.exists(path) then assert(file.delete(path), "could not remove " .. path) end
end

-- The same teams can start two matches in a minute. Pick their suffix once,
-- then carry it in the checkpoint even if the device restarts.
function finish.plan(m, time, version, noFile)
	local plan = { time = time }
	if noFile then return plan end
	local bytes, name = tw.match.file(m, time, version)
	local stem = name:gsub("%.txt$", "")
	local n, path = 1, "games/" .. name
	while file.exists(path) do
		n = n + 1
		path = "games/" .. stem .. "-" .. n .. ".txt"
	end
	plan.path, plan.bytes = path, bytes
	return plan
end

function finish.checkpoint(key, d)
	install(key .. ".json", assert(json.encode(d)))
end

-- A missing player history starts empty. A file we cannot read must remain
-- available for a retry, including when it is the roster itself.
local function readStore(key)
	local d = playdate.datastore.read(key)
	assert(type(d) == "table" or not file.exists(key .. ".json"), "could not read " .. key)
	return d
end

local function foldPlayers(m, plan)
	local keys, levels = {}, {}
	for _, side in ipairs { "A", "B" } do
		for _, e in ipairs(m.lineup and m.lineup[side] or {}) do
			if e.key then keys[e.id], levels[e.id] = e.key, e.level end
		end
	end
	if not next(keys) then return end
	local rosterKey = tw.players.fileKey("players")
	local raw = readStore(rosterKey)
	local r, histories, recorded = tw.roster.valid(raw), {}, {}
	local name = plan.path:match("[^/]+$")
	for _, key in pairs(keys) do
		local h = tw.history.valid(readStore(tw.players.fileKey("player-" .. key)))
		histories[key] = h
		for _, row in ipairs(h.games) do
			if row.f == name then recorded[key] = true end
		end
	end
	local t = plan.time
	local date = string.format("%04d-%02d-%02d %02d:%02d", t.year, t.month, t.day, t.hour, t.min)
	local done = tw.history.foldGame(r, histories, m.game, { keys = keys, levels = levels, file = name, date = date })
	for _, key in ipairs(done) do
		if not recorded[key] then
			install(tw.players.fileKey("player-" .. key) .. ".json", assert(json.encode(histories[key])))
		end
	end
	if #done > 0 and raw.lastGameFile ~= name then
		-- Totals and their receipt reach disk together. The next ordinary roster
		-- edit may drop the receipt: the checkpoint is cleared before leaving.
		r.lastGameFile = name
		install(rosterKey .. ".json", assert(json.encode(r)))
	end
end

function finish.commit(m, plan, key, countPlayers)
	if plan.path then
		assert(plan.path:match("^games/[a-z0-9%-]+%.txt$") and type(plan.bytes) == "string", "invalid game file")
		file.mkdir("games")
		if file.exists(plan.path) then
			assert(file.getSize(plan.path) == #plan.bytes and readBytes(plan.path, #plan.bytes) == plan.bytes,
				"another game already uses " .. plan.path)
		else
			install(plan.path, plan.bytes)
		end
		if countPlayers then foldPlayers(m, plan) end
	end
	if key then
		remove(key .. "-raise.json")
		remove(key .. ".json")
	end
end

tw.matchfinish = finish
