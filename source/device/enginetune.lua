-- The Playdate's own settings of the Kubb Engine's tune tables: every play the
-- engine offers that this game switches off on the device because it stalls a
-- frame, each with the measurement that justified it (docs/notes/performance.md
-- "Engine 0.13 on the device"). The one place they are set; source/core is never
-- edited (it is the engine's tag, byte for byte). Imported once by main.lua, so
-- the game, its self-tests and the device checks all run with them. Pure: no
-- playdate.*; tests/lua/test_enginetune.lua holds them.
--
-- Measured on the device with the performance check (perfbench), engine 0.9.0
-- against 0.13.1, 2026-11-21, eight kubbs lying in a tight group:
--   one raise decision: apart 0.9 ms, par 33 ms (cpu.raise at pro the same);
--   the settle of the eight in one call (match.settle, the frame the match
--   scene makes it in at the end of a turn): 292 ms on 0.9 at every level,
--   on 0.13.1 290 / 297 ms with the Playdate at beginner / club, 490 ms at pro
--   and 482 ms for a person's kubbs (the engine's advice, par);
--   that transition frame through the match scene: 356 ms on 0.9, 550 ms with
--   the Playdate pro raising, 535 ms for a person's kubbs raised by RAISING:
--   AUTOMATIC.
-- The frame budget is 20 ms while aiming (50 fps) and 40 ms in flight
-- (throw.tune), and the soak counts frames over 100 and 200 ms as slow; the
-- transition was already over both on 0.9, and par adds about 200 ms to it, a
-- half-second freeze. The match scene has no way to spread it (match.setup
-- makes every raise in one call, with the screen still), so:
import "core/tw"
import "core/cpu"

local enginetune = {}

-- Reviewed for Kubb Engine 1.12.0 (game 1.6.0, 2026-12-02): 1.9 to 1.12 renamed or
-- removed none of the tune values below. 1.12 touched core/cpu (field.line's lane
-- estimate reads autothrow.batonHand) and core/autothrow (batonHand, for core/togo's
-- baton to go), not the code each switch stands in front of (cpu.raising, field.king's
-- step, raising.fairSpot, names.max, flight.speedForCarry), so each measurement still
-- holds. autothrow.choose with eight field kubbs in a group costs the same on 1.11 and
-- 1.12 in desktop Lua (beginner 0.047 to 0.048 ms, club 0.053 to 0.054, pro 0.091 to
-- 0.098; docs/notes/performance.md "Engine 1.12"). None was dropped. Kubb Engine 1.13.0
-- (game 1.6.1) changed no file under core/, so all of this holds as it stands.

-- Repeated low-drive carry requests cost a frame on the device. Keep one
-- exact answer. The original function is also the reference for drive-solves.
-- (Core 1.11 stops the drive floor's search at adjacent floats, kubb-engine edef72d, so
-- the drive's repeats are gone: in the Simulator the drive solves cost the same with the
-- cache and without it, 1.5 m 0.50 ms and 3 m 1.35, where core 1.8 took 1.19 and 3.58
-- without it. It stays for the plans that still ask the same carry again: a drilled
-- kubb's plan 0.054 ms with it against 0.104 without, a baton at 1.5 m 0.039 against
-- 0.049; at 1, 3 and 8 m the same. docs/notes/performance.md "Engine 1.11".)
import "core/flight"
import "device/carrycache"
enginetune.engineSpeedForCarry = tw.flight.speedForCarry
tw.flight.speedForCarry = tw.carrycache.wrap(tw.flight)

-- 1. The Playdate at pro raises `apart`, as on engine 0.11, not `par` (cpu.raising,
-- 0.12). Nothing is lost in strength: against 0.12's attacker `par` and `apart` are
-- level at pro (kubb-engine docs/VERSIONING.md 0.12.0: 50.3% and 51.8%).
enginetune.proRaising = "apart"
tw.cpu.raising.pro = enginetune.proRaising

-- 2. A person's kubbs raised by the match option RAISING: AUTOMATIC (match.setup, in
-- one call) go up `apart`, not by the engine's advice (cpu.advice, par): scenes/match
-- names this for a person's sides in core/match's `raising` when the match raises
-- automatically. The advice stays everywhere it is spread over frames: the end the
-- raise view offers first and REST OF GAME (one kubb a view, 33 ms each).
enginetune.autoRaising = "apart"

-- 3. Names up to namegen.max letters (16), not core/names' 10. Every name is generated
-- since the game's 0.12.0 (kubb-engine docs/NAMES.md 10.2), and core/names.finish, which
-- the roster, the lineup and the saved players' load all clean a name through, would cut
-- "Mighty Maple" to "Mighty Map". Fitted on the screens that show a name (the
-- names-fit self-test measures the widest generated names there).
import "core/names"
import "core/namegen"
enginetune.nameMax = tw.namegen.max.player
tw.names.max = enginetune.nameMax

-- 4. The Kid rules' fair spot (raising.fairSpot, engine 0.15: where a kubb out twice
-- is stood instead of a punishment kubb) is searched on a 0.2 m grid, not the
-- engine's 0.1 m (raising.tune.punishGrid, which every other placement keeps). It
-- scans the whole half with no early exit: measured on the device (perfbench,
-- 2026-11-22, eight kubbs lying in the half) 125 ms a spot, made inside the settle at
-- the end of a turn, a frame already about 340 ms. On the coarser grid the spot is
-- still a valid one (in the half, a baton length from the king and the stakes, on no
-- kubb) and within about 0.15 m of the engine's; the Playdate shares no match with
-- another client, so nothing else needs the same spot.
import "core/raising"
enginetune.fairGrid = 0.2
local engineFairSpot = tw.raising.fairSpot
enginetune.engineFairSpot = engineFairSpot
function tw.raising.fairSpot(ctx)
	local t = tw.raising.tune
	local g = t.punishGrid
	t.punishGrid = enginetune.fairGrid
	local ok, spot = pcall(engineFairSpot, ctx)
	t.punishGrid = g
	if not ok then error(spot, 0) end
	return spot
end

-- 5. field.king's stance search (engine 1.5.0, on at every level: cpu.tune.king) tries the
-- throwing line every 0.3 m, not the engine's 0.15. When a baton's line passes the king,
-- the computer walks the line for a stance that clears it; at eight field kubbs that
-- search took autothrow.choose from 0.049 to 0.185 ms on the desktop at kid, beginner and
-- club (about 18 -> 65 to 68 ms on the device by choose's ratio, a choose frame over the
-- soak's 100 ms); at 0.3 m it is 0.12 ms (about 45 ms). The play still does its job: the
-- engine's probe (a field kubb straight behind the king, thrown at from the baseline,
-- 100 seeds; king toppled, off / 0.15 / 0.3) club gap 0.3 m 83 / 10 / 10, 0.6 m 76 / 0 / 0,
-- 1.0 m 52 / 5 / 2; pro 98 / 2 / 2, 93 / 0 / 0, 62 / 0 / 0 (2026-11-28). The Playdate
-- shares no match with another client, so its computer may search more coarsely.
enginetune.kingStep = 0.3
tw.cpu.tune.king.step = enginetune.kingStep

-- Kept off, as the engine ships them (not set here): the faithful pieces of engine 1.7.0
-- (the weighed weights, the baton's flat end, bevels, the seated base, islands, the moment
-- of touch), which only the engine's tune/pointer.lua switches on for the web and the
-- iPhone; the Playdate vendors core/ alone. It may run the cheaper physics model and shares
-- no match with another client; switching one on is a device measurement and a decision
-- first (device/corepieces lists them and checks them off; docs/notes/performance.md
-- "Engine 1.7"). The computer's hand is the core's (1.7.0: its tilt apart from its shake).
--
-- Kept on (measured, no stall): field.line and inkast.depth at pro (cpu.tune.line,
-- cpu.tune.depth). autothrow.choose with eight field kubbs standing in a tight group:
-- 15 ms on 0.9, 50 ms at pro on 0.13.1 (17 at club); the Playdate's choose frame 55
-- to 89 ms, once, while its aim is shown still for cpuThink (0.9 s): under the 100 ms
-- the soak counts.

tw.enginetune = enginetune
