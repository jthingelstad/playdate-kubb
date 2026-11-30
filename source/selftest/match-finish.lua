-- Exercise the match scene's winning rest hold with real datastore files.
-- Each injected interruption happens at a different durable boundary.
import "scenes/match"
import "core/lineup"

local scene, file, store = tw.scenes.match, playdate.file, playdate.datastore
local key = "selftest-finish-match"

local function withFault(method, replacement, run)
	local original = file[method]
	file[method] = function(...) return replacement(original, ...) end
	local ok, err = pcall(run)
	file[method] = original
	assert(ok, err)
end

local function archiveFault(failure, run)
	withFault("open", function(open, path, mode)
		local f, err = open(path, mode)
		if f and mode == file.kFileWrite and path:match("^games/.*%.txt%.tmp$") then
			return {
				write = function(_, bytes)
					return f:write(failure == "short" and bytes:sub(2) or bytes)
				end,
				close = function()
					f:close()
					if failure == "close" then return nil, "simulated close error" end
				end,
			}
		end
		return f, err
	end, run)
end

local function newMatch(teams)
	return scene.new(tw.input.scripted({}), { teams = teams, skipHandoff = true, saveKey = key })
end

-- A first baton topples the king early. The engine decides the winner
-- during this frame, before the winner card or any subsequent scene.
local function win(s)
	s.ts.mode, s.ts.restTime, s.ts.last = "rest", 0, { legal = true }
	s.ts.result = { bodies = {}, toppled = { "king" }, touched = { "king" }, kingToppled = true }
	scene.update(s)
	assert(s.phase == "play" and s.ts.mode == "rest" and s.m.game.winner == "B")
end

local function restart()
	local d = assert(store.read(key))
	local m, opts = tw.save.unpack(d)
	opts.resume, opts.completion, opts.saveKey = m, d.completion, key
	return scene.new(tw.input.scripted({}), opts)
end

local function checkGames(n, path)
	local r = tw.players.load()
	for _, p in ipairs(r.players) do
		local h = tw.players.history(p.key)
		assert(p.totals.games == n and #h.games == n, "wrong number of games for " .. p.key)
		assert(h.games[n].f == path:match("[^/]+$") and file.exists(path))
	end
	assert(r.players[2].totals.wins == n)
end

tw.selftest.scenarios["match-finish"] = {
	step = function(ctx)
		local r, lineup = tw.roster.new(), tw.lineup.new(false)
		for _, side in ipairs { "A", "B" } do
			local rec = tw.roster.add(r, side == "A" and "Cedar" or "Pine", "club", tw.players.today())
			tw.lineup.add(lineup, side, tw.lineup.entry(rec))
			store.delete(tw.players.fileKey("player-" .. rec.key))
		end
		tw.players.save(r)
		local teams = tw.lineup.teams(lineup)
		local first = newMatch(teams)
		win(first)
		assert(scene.canLeave(first) and first.finalized and not store.read(key))
		checkGames(1, first.file)

		local s = newMatch(teams)
		s.m.start = first.m.start -- identical filename base
		withFault("rename", function(rename, from, to)
			if to == key .. ".json" then return false end
			return rename(from, to)
		end, function() win(s) end)
		assert(not store.read(key).completion and not file.exists(s.completion.path))
		checkGames(1, first.file)
		archiveFault("short", function() assert(not scene.canLeave(s)) end)
		assert(not s.finalized and s.fileError)
		local plan = assert(store.read(key).completion)
		assert(plan.path ~= first.file and not file.exists(plan.path))
		archiveFault("close", function() assert(not scene.canLeave(s)) end)
		assert(not file.exists(plan.path) and store.read(key).completion.path == plan.path)

		-- Sleep retries. Lose power after the first player's history is in
		-- place, then again after the roster is in place but before cleanup.
		withFault("rename", function(rename, from, to)
			if to == tw.players.fileKey("player-p2") .. ".json" then return false end
			return rename(from, to)
		end, function() assert(not scene.saveNow(s)) end)
		assert(file.exists(plan.path) and #tw.players.history("p1").games == 2 and #tw.players.history("p2").games == 1)
		withFault("delete", function(delete, path)
			if path == key .. ".json" then return false end
			return delete(path)
		end, function() s = restart() end)
		assert(s.phase == "over" and not s.finalized and store.read(key))
		checkGames(2, plan.path)
		s = restart()
		assert(s.finalized and scene.canLeave(s) and not store.read(key))
		checkGames(2, plan.path)
		scene.draw(s)
		ctx:capture()
		ctx.note = "winning rest hold; short write, close, partial histories, checkpoint cleanup; file=" .. s.file
		for _, k in ipairs { "players", "player-p1", "player-p2" } do store.delete(tw.players.fileKey(k)) end
		return true
	end,
}
