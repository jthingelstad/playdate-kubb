# Speed and measuring on the device

Subsystem notes moved out of `AGENTS.md` (2026-11-17). The hard rules are also in
`AGENTS.md`; this file keeps the detail and the history. Paths are from the repo root.

## Measuring on the device

The autobench measures a build on the Playdate with nobody pressing anything:

1. Build and install `build/ThrowingWood.pdx` (data disk mode, copy to `/Games`).
2. Create an empty file named `autobench` in the game's Data folder
   (`/Data/com.throwingwood.playdate/`), eject, and launch the game
   (`pdutil <port> run /Games/ThrowingWood.pdx`).
3. At launch the game deletes the flag, runs `source/autobench.lua` (about two minutes)
   and appends to `bench.txt` in the Data folder: the micro benchmarks, the `core/bench`
   physics line (also with the collector stopped, and with a full turn's debris asleep on
   the pitch) and its per-phase profile, the draw
   timings of the throw scene by frame type (aim with the camera still, moving the circle,
   walking, then the hit throw on the plan's swing split into wind-up, flight, impact and rest, with
   `render/world` and HUD part timings), a few drawing primitives, memory and
   `playdate.getStats`, then the match case: three scripted match throws (a hit, a miss and
   a drill) played through the throw scene exactly as in a match, each with its
   `frames.jsonl` line, release to rest in seconds, mean and spread of the frame time,
   frames held in the calm tail, the lowest pace and how frames were drawn (cached, from the
   layer, layer built, full). The match case runs with the defaults and with variants
   (`auto.matchCase(y, label, tune)` overrides `throw.tune`, `render.world.tune` and
   `paceTune` and restores them), then `bench.matchPhysics` with lone flight off and on.
   One run is profiled (`auto.matchCase(y, label, nil, true)`): for every flight frame the
   draw's mean and max split into `render/world` (by its own laps) and the HUD, the display
   time, and the scene's estimate of the two (what the physics loses each frame). The
   other variants switch one part of the look off, so each part's cost reads as shown
   speed. The last line is `autobench done`; then the game carries on. Auto-lock is off
   while the bench runs.
4. Mount the data disk again and read `bench.txt`. Copy it into the repository first,
   `telemetry/<day>/bench/` with a line in `telemetry/README.md` (the owner, 2026-11-27:
   "we should track these benchmarks someplace more durable than memory"), `perf.txt`
   the same; then delete it from the device. Never touch `traces.jsonl` (crank
   recordings), `frames.jsonl` or `games/`.

### The performance check

`source/perfbench.lua` (2026-11-20) measures what a player feels, the same fixed scenes
every run, each repeated, so two builds can be compared and the spread told from the
change. An empty file named `perfbench` in the game's Data folder runs it at launch (the
game deletes the flag first; several minutes; auto-lock off, recorder and frame log off,
so `traces.jsonl` and `frames.jsonl` are untouched). It appends to `perf.txt`: a new VS
PLAYDATE match and a resume (under its own key `perfbench-match`, deleted after),
`plan.solve` at 1, 1.5, 3 and 8 m and a drill, the computer's `autothrow.choose` per level
on a baseline, toss and field setup from a real match, the aim view with the circle moving
(the plan solved every frame) at a kubb 1 m and 6 m away, the same through the scene's own
update with a scripted d-pad (the plan every other frame, then every frame), and the throws through the throw
scene as in a match (into a close cluster of six field kubbs from 5 m and from 1 m, an 8 m
baton at a base kubb, a drilled kubb settling; from engine 0.16 also the drive at 1.5 m): release to rest, the live flight's frames
and their real frame time (mean, sd, max; the calm tail's frames counted apart, they are
held by design), update and draw per frame, starved frames, physics steps and ms per step,
memory. Each throw runs once uncounted, then five times: median [min-max]. Read `perf.txt`
and delete it when done. From game 1.3.0 a section that fails or runs past its cap says so
and the next one runs, and `perf-mark.txt` names the step last begun until the run ends
("Engine 1.7", "The performance check on 1.7").

Engine 0.5.1 to 0.8.1 on the device (2026-11-20, game 0.9.7 build 8 then 0.9.8 build 9):
the same within the spread everywhere but the short throw's plan. Throws: cluster 5m 61.3
ms a frame both, 8 m base 53.3 and 53.2, drill 43.7 and 43.8; cluster 1m 50.5 to 55.2 ms
(the baton now gets there: toppled 0 then 1, 82 live frames, not 151). Computer choice 14
to 24 ms a throw both, new match 80 ms both, resume 138 and 137 ms, memory after a full
collection 1338 and 1351 KB. The one regression: `plan.solve` at 1.0 m 2.28 to 24.7 ms
(1.5 m 2.4 to 2.7, 3 m and over unchanged), so the aim view moving the circle onto a kubb
1 m away updates in 30.1 ms, not 3.6 (draw 13 ms; about 23 frames a second while the
circle moves at a kubb about 0.4 to 1.4 m away). The cost is the core's: `plan.solve`'s
aim-height bisection calls `speedForCarry` (itself iterative) 20 times, and
`flight.handAt` bisects 30 times. Neither can be cut without changing the hand or the aim
by a few bits, which a patch release may not (fewer `handAt` steps move the hand by 8
micrometres; a regula falsi shortcut held on doubles but not on the Playdate's 32-bit
floats; kubb-engine's docs/notes/throw.md). Engine 0.8.2 drops only the carries whose
answers it already has (the same bits): on the device `plan.solve` at 1 m 25.8 to 22.6 ms,
everything else the same within the spread (vendored 2026-11-20; measured on a build whose
core was byte for byte the v0.8.2 tag's).

The rest is the scene's (`throw.tune.halfRateM`, docs/notes/throw.md "The aim at a short
throw"): while the d-pad moves the circle within 2 m of the stance, the plan is solved every
other frame. The check's "aim d-pad" row drives the scene's own update with a scripted
d-pad at both rates. On the device at a kubb 1 m away, update per frame (draw about 28 ms
either way): 0.8.1 solving every frame 24.6 ms (max 37.0), every other 14.1; 0.8.2 every
frame 20.8 (max 31.4), every other 12.4 (max 31.2), about what the aim at 6 m costs (8 ms).
A frame that solves is still about 31 ms of update; at 6 m the plan solves every frame.

The result of record, 0.9.8 build 9 (ms; the first column has no "aim d-pad" row):

| Row | 0.8.1 | 0.8.1 + every other frame | 0.8.2 + every other frame |
|---|---|---|---|
| plan.solve 1 / 1.5 / 3 / 8 m / drill | 24.7 / 2.70 / 3.01 / 4.40 / 6.82 | 25.8 / 2.75 / 3.06 / 4.45 / 6.85 | 22.6 / 2.61 / 2.84 / 4.05 / 6.23 |
| aim, replan every frame, 1 m / 6 m | 30.1 / 5.12 | 31.6 / 5.06 | 27.9 / 4.89 |
| aim d-pad 1 m, every frame / every other | | 24.6 / 14.1 | 20.8 / 12.4 |
| aim d-pad 6 m (solves every frame) | | 8.5 | 8.1 |
| computer choice, club: base / toss / field | 16.5 / 22.6 / 14.1 | 16.8 / 23.8 / 14.2 | 15.3 / 22.4 / 13.3 |
| new match / save / resume | 80 / 72 / 137 | 81 / 73 / 139 | 80 / 72 / 137 |
| throw frame mean: cluster 5m / 1m / 8 m base / drill | 61.3 / 55.2 / 53.2 / 43.8 | 61.7 / 55.8 / 53.2 / 44.3 | 61.3 / 55.9 / 53.4 / 43.5 |
| toppled: cluster 5m / 1m / 8 m base / drill | 2 / 1 / 1 / 0 | the same | the same |
| memory after a full collection (KB) | 1351 | 1354 | 1354 |

### Engine 0.13 on the device

Kubb Engine 0.9.0 to 0.13.1 (2026-11-21, game 0.10.0 build 10 against 0.11.0 build 11).
The core thinks harder: the pro computer plays `field.line` and `inkast.depth`, and raising
goes by side (0.12: pro `par`, and a person's kubbs by the engine's advice, `par`, a plan
over the kubbs still lying). The check gained two sections for it: **computer decisions**
(one raise decision with eight kubbs lying in a tight group, the whole settle of those
eight in one call, and `autothrow.choose` with eight field kubbs standing in a tight group
and for a toss onto four lying) and **computer turn** (the same through the match scene:
the transition frame where the settle runs, and every frame of the Playdate pro's first
baton at the eight). The 0.9 column is main's build with the same `perfbench.lua` (its
rows that call 0.13's names skip themselves). The frame budget: 20 ms while aiming (50
fps), 40 ms a flight frame (`throw.tune.framePeriod`), and the soak counts frames over 100
and 200 ms.

| Row (device, ms; median) | 0.9.0 | 0.13.1 | 0.13.1 + `device/enginetune` |
|---|---|---|---|
| one raise, 8 lying: apart / par / cpu.raise pro | 0.91 / - / - | 0.85 / 33.6 / 33.2 | 0.93 / 32.6 / 1.34 (apart) |
| settle of the 8: Playdate beginner / club / pro / a person's (advice) | 292 / 293 / 292 / 294 | 290 / 297 / 490 / 482 | 292 / 300 / 298 / 487 (the scene names apart for it: next row) |
| choose, 8 field kubbs standing: beginner / club / pro | 15.1 / 15.4 / 15.0 | 17.2 / 17.3 / 50.2 | 17.1 / 17.4 / 52.2 |
| choose, a toss onto 4 lying: beginner / club / pro | 28.0 / 27.9 / 28.1 | 15.8 / 17.8 / 16.9 | 15.9 / 17.8 / 16.9 |
| choose, the old setups (base / toss / field), pro | 15.0 / 21.7 / 12.6 | 16.5 / 16.3 / 16.6 | 16.9 / 16.6 / 17.1 |
| transition frame: Playdate club / pro raising 8; a person's 8 by RAISING: AUTOMATIC | 315 / 356; 333 | 358 / 550; 535 | 359 / 360; 338 |
| the Playdate pro's first baton at 8 field kubbs: slowest frame / choose frame / flight frame mean | 139 / 55 / 56.6 | 170 / 89 / 54.7 | 121 / 89 / 56.0 |
| plan.solve 1 / 1.5 / 3 / 8 m / drill (0.13: a person's, on the meter at the default arc) | 21.8 / 2.59 / 2.48 / 3.98 / 6.11 | 22.2 / 2.90 / 2.77 / 4.24 / 5.62 | 22.5 / 2.88 / 2.75 / 4.21 / 5.67 |
| aim, replan every frame, 1 m / 6 m | 27.8 / 4.59 | 28.8 / 5.20 | 29.3 / 5.21 |
| aim d-pad 1 m every other / every frame; 6 m | 16.7 / 30.1; 7.8 | 17.0 / 30.3; 8.5 | 17.8 / 31.6; 8.8 |
| new match / save / resume | 79 / 73 / 135 | 79 / 76 / 132 | 80 / 74 / 133 |
| throw frame mean: cluster 5m / 1m / 8 m base / drill | 61.8 / 55.1 / 52.7 / 43.8 | 62.4 / 58.3 / 53.2 / 43.1 | 62.4 / 58.2 / 53.5 / 43.5 |
| memory at launch / after a full collection (KB) | 1336 / 1393 | 1617 / 1449 | 1619 / 1450 |

The throws are not the same throws on the two engines (a baton's default arc goes by the
distance since 0.10, so the plan's clean throw at the cluster from 5 m is lower: it took 2
kubbs, not 1, and played 201 live frames, not 143); their frame time is the same within
the spread. What stalls is the settle: a `par` decision costs 33 ms on the device (about
370 times desktop Lua's 0.06 ms, as `plan.solve` does), and `match.setup` makes every
raise in one call at the end of a turn, with the screen still: eight kubbs went from 292
to 490 ms, and the transition frame from 356 to 550 ms, a half-second freeze. The scene
has no way to spread it, and spreading a still screen over frames would not hide it, so
two plays are switched off on the device, in one place, `source/device/enginetune.lua`
(each with this measurement): the Playdate at pro raises `apart` (`tw.cpu.raising.pro`;
0.12's Gym has `par` and `apart` level at pro against its attacker), and a person's kubbs
raised by RAISING: AUTOMATIC go up `apart` (`scenes/match` names it in core/match's
`raising` for a person's sides when the engine raises them). The advice stays where the
scene spreads it, one kubb a view: the end the raise view offers first and REST OF GAME
(33 ms once a kubb). `field.line` and `inkast.depth` stay on: the pro's choose with eight
field kubbs standing is 50 ms (15 on 0.9), the choose frame 89 ms once while its aim
shows still for `cpuThink`, under the soak's 100 ms. What the engine could offer for the
Playdate: a `par` that costs what `apart` does (an incremental plan over the kubbs still
lying, kept between the raises of one settle, or a cap on the pairs it weighs) or a budget
per decision, and a `match.settle` that can stop after one raise so a client can spread a
settle over frames behind an animation.

### Engine 0.15 on the device

Kubb Engine 0.13.1 to 0.15.0 (2026-11-22, game 0.11.0 build 11 against 0.12.0 build 12,
the same device, one run each of the performance check; 0.12.0's check has a **kid match**
section and Kid in the per-level rows, which 0.11.0 skips). Nothing a player feels moved:
every row common to both is the same within its spread. The one new cost is the Kid rules'
fair spot (`raising.fairSpot`, where a kubb out twice is stood instead of a punishment
kubb): it scans the whole half on the engine's 0.1 m grid with no early exit, 125 ms a spot
with eight kubbs lying in the half, made inside the settle at the end of a turn (a frame
already about 340 ms). `device/enginetune` searches it on a 0.2 m grid (4.: still a valid
spot, within about 0.15 m of the engine's; `test_enginetune`): 42.5 ms.

| Row (device, ms; median) | 0.11.0 (engine 0.13.1) | 0.12.0 (engine 0.15.0, tuned) |
|---|---|---|
| plan.solve 1 / 1.5 / 3 / 8 m / drill | 22.46 / 2.99 / 2.89 / 4.46 / 5.70 | 22.47 / 2.82 / 2.71 / 4.16 / 5.74 |
| one raise, 8 lying: apart / par / cpu pro | 0.89 / 31.75 / 1.26 | 0.91 / 33.81 / 1.31 |
| settle of the 8: Playdate beginner / club / pro / a person's (advice) | 289 / 298 / 298 / 486 | 292 / 299 / 299 / 490 (kid 290) |
| choose, 8 field kubbs: beginner / club / pro | 17.3 / 17.1 / 52.1 | 17.2 / 17.2 / 52.8 (kid 17.5) |
| transition frame: Playdate club / pro raising 8; a person's 8 automatic | 358 / 320; 338 | 358 / 358; 337 |
| the Playdate pro's first baton at 8 field kubbs: slowest / choose / flight mean | 108 / 86 / 56.6 | 117 / 86 / 56.4 |
| aim, replan every frame, 1 m / 6 m | 27.4 / 5.44 | 28.1 / 5.34 |
| aim d-pad 1 m every other / every frame; 6 m | 16.5 / 29.4; 8.4 | 17.0 / 30.2; 8.4 |
| new match / save / resume | 80 / 75 / 133 | 81 / 98 / 132 |
| throw frame mean: cluster 5m / 1m / 8 m base / drill | 62.4 / 58.3 / 53.1 / 43.2 | 62.4 / 58.3 / 53.4 / 43.4 |
| memory at launch / after a full collection (KB) | 1619 / 1450 | 1680 / 1500 |
| Kid: plan.solve on the Kid meter 2 / 3 / 6 m / drill | - | 2.43 / 2.75 / 3.35 / 6.31 |
| Kid: the Kid computer's choose, base / toss / field | - | 15.1 / 14.2 / 14.1 |
| Kid: fair spot, 8 lying in the half (engine grid / 0.2 m) | - | 125.3 / 42.5 |

`par` still costs 33 ms a decision, so enginetune's 1. and 2. stay. Save's 98 ms is one run
(73 to 105; the untuned 0.12.0 run had 75). The soak on 0.12.0 (match 3 a Kid match against
the Kid computer, `soak.tune.kid`): 3 matches, no error, 42 save checks, none failed, 59426
frames, 258 over 200 ms in 41 minutes; the slowest frame 393 ms (a flight ending, as on
earlier builds). An earlier, untuned run's first match had one 987 ms frame where a turn
ended (rest to aim: a settle); the tuned run's three matches had none over 393, and no
standard match's settle path changed between the engines.

### Engine 0.16: the drive

Kubb Engine 0.15.1 to 0.16.0 (2026-11-22, game 0.12.1 build 14 against 0.13.0 build 15).
The check gained a **drive** section (a drive's `plan.solve` at the floor and
`plan.arcFloor` at 1.5 and 3 m, then the aim at a kubb 1.5 m from an advantage line
through the scene's update: nothing pressed, B held, B held with down tapped to the floor
and back, with the `plan.solve` calls each part made) and a **drive 1.5m** throw (the
default at a cluster 1.5 m from an advantage line). In the Simulator (the Mac, not the
device; for the shape only): nothing pressed makes no solve; B held makes none (the floor is
not worked out until B + down); down to the floor and back makes one floor solve and one
plan solve a step. The floor at 1.5 m costs 0.60 ms there and at 3 m 4.8 ms (the bisection:
every step a `speedForCarry`), against 0.17 for a default plan; in desktop Lua 0.06 and
0.52 ms against 0.02. By the ratio of `plan.solve` at 1 m (22.5 ms on the device, 0.08 in
desktop Lua) the floor from 2 m out is about 150 ms on the device: once when B + down first
steps ARC at a throw (a still frame with the camera out), and the scene never pays it per
frame (docs/notes/throw.md "The drive": the floor is kept, and a kept drive raised to a new
floor waits while the circle moves).

What the engine could offer for the Playdate: a floor that does not cost 24 carries (the
floor is where the planned speed reaches `speedFor(driveBackMaxDeg)` or the line stops
being one the hand can make: a closed form for the drag-free carry, then a few secant
steps, or a regula falsi from the knee), so that `plan.arcFloor` and a plan raised to the
floor cost what a default plan does.

### Engine 0.18

Kubb Engine 0.16.0 to 0.18.0 (2026-11-22, game 0.13.0 build 15 against 0.14.0 build 16),
desktop Lua 5.4 on a loaded Mac, the scene's question (the person's meter, a kubb's aim
height), each the mean of 60 to 400 solves. The device factor this file used: `plan.solve`
at 1 m, 22.5 ms on the device for 0.08 in desktop Lua, about 280 times (a `par` decision,
370; `autothrow.choose`, 360 to 460). The device run below gives a second one.

| ms a solve, desktop | 1.5 m | 2 m | 3 m | 4 m |
|---|---|---|---|---|
| a default plan, the circle moving | 0.02 | 0.02 | 0.02 | 0.02 |
| `plan.arcFloor`, stance and circle still: 0.16 / 0.18 | 0.064 / 0.029 | 0.54 / 0.016 | 0.55 / 0.017 | 0.56 / 0.017 |
| a kept drive raised to a new floor, the stance walking back: 0.16 / 0.18 | 0.43 / 0.42 | 0.08 / 0.52 | 0.10 / 0.52 | 0.12 / 0.48 |
| the same, the circle moving away: 0.16 / 0.18 | 0.43 / 0.42 | 0.08 / 0.52 | 0.10 / 0.53 | 0.12 / 0.48 |

So 0.18's floor is cheap when its geometry repeats (the engine keeps the last floor) and
no cheaper for a new one; from 2 to 4 m a kept drive raised to a new floor costs about five
times 0.16's. The scene keeps its guard (no solve of a kept drive while the circle or the
stance moves, one when it stops) and its floor cache (docs/notes/throw.md "The floor on
0.18"). With the guard, the frames while moving cost what they did (the half-rate skip of
"The aim at a short throw"). The `drive-solves` self-test still passes unchanged (no solve
while walking, moving the circle or cranking; one when each stops).

**On the device** (measured 2026-11-22, 0.14.0 build 16 on core 0.18.0, the performance
check, ms; it replaces the estimates this section made from desktop Lua):

| Row (device, ms) | 0.14.0 build 16 (core 0.18.0) |
|---|---|
| `plan.solve` 1.0 / 1.5 / 3.0 / 8.0 m (a person's default line) | 22.06 / 7.25 / 7.29 / 4.21 |
| drive at 1.5 m: solve at the floor (0.3) / `plan.arcFloor` | 12.23 / 11.54 |
| drive at 3 m: solve at the floor (9.3) / `plan.arcFloor` | 16.15 / 6.69 |
| aim at 1.5 m, B held with down and up, 30 frames: update mean (max), solves | 9.28 (43.80), 8 (one floor) |
| the Playdate pro's first baton at 8 field kubbs: slowest frame / choose frame | 124.4 / 89.8 |
| throws, frame mean: cluster 5m / 1m / drive 1.5m / 8 m base / drill | 60.8 / 58.3 / 60.1 / 53.7 / 43.0 |

Two device factors follow. `plan.solve` at 1 m is 22.06 ms for 0.08 in desktop Lua, about
280 times, as before; at 1.5 m, where 0.18's default is a drive, 7.25 for 0.017, about 430
times (and `plan.arcFloor` at 1.5 m 11.54 for 0.029, about 400). The floor was never the
150 ms this section estimated from 0.16's bisection: a repeat floor and `arcFloor` cost 7
to 16 ms, and the aim's worst frame with a floor in it was 43.8 ms. The case the guard
holds back, a kept drive raised to a new floor (0.42 to 0.52 ms desktop), was not in the
check: by the two factors 120 to 220 ms a solve on 0.18, still several frames, so the
guard was right to stay. The pro's choose frame at eight field kubbs is 89.8 ms, as on
0.13 (89), and its slowest frame 124.4 (121 on 0.13 tuned); a close pro drive's choose is
not in the check (estimated above at about 105 ms a frame). Throws are 54 to 61 ms a frame,
as before; the drive at 1.5 m 60.1.

Why (`flight.speedForCarry` timed call by call): the floor's search tries the release
floor (6 o'clock) first, and at 2 to 5 m that line runs straight at the aim to within
rounding (its clearance over the aim about 4e-5 m), so the guard `R * tan(e) + hz <= 0`
passes it and its carry runs 3000 steps to answer that no speed reaches it (0.45 ms of the
0.5); then the search's "just over the line" start (1e-6 m of clearance) does the same.
What the engine could do for the Playdate: before any carry, test the drag-free speed
`sqrt(g R^2 / (2 cos^2 e (R tan e + hz)))`, a lower bound on the carry speed (drag only
asks more): past `speedFor(driveBackMaxDeg)` the line is unfit with no carry. Tried in a
scratch copy of the core only (never in `source/core`), in `driveFloor` and in
`plan.solve`'s own fit test: the same floors to two decimals at 1.5 to 5 m, no carry over
0.1 ms left, and a kept drive raised to a new floor 0.08 to 0.15 ms a solve (worst 0.3) at
1.5 to 5 m. That is still 20 to 40 ms on the device, so a solve per frame of a moving drive
would not fit 30 fps even then; the guard is what keeps the frames even.

The computer's turn on 0.18 (it plans every club and pro baton but the king shot on the
person's line, so close in it drives): `autothrow.choose` in desktop Lua, median of 200 at
the perf check's eight field kubbs (no drive) 0.048 / 0.116 ms at club / pro on 0.18
(0.048 / 0.113 on 0.16); the same eight from an advantage line 1.7 to 2.8 m away, where
0.18 drives, 0.057 to 0.080 / 0.137 to 0.150 (0.035 to 0.041 / 0.114 to 0.116 on 0.16). By
the choose ratio, a close pro drive's choose is about 65 ms on the device (about 53 on
0.16) and its choose frame near 105 ms (89 on 0.13): one still frame while the aim shows
for `cpuThink` (0.9 s), at the soak's 100 ms line. In six headless matches a side at
each level (`physmatch` on the Playdate's core), every choose: club worst 0.12 ms desktop
(0.10 on 0.16), pro worst 0.20 (0.16), so about 90 ms on the device at pro at worst. None
of it is per frame. The Simulator's `cpu-drive` self-test times the scene's choose for a
drive at 1.7 m: 0.34 ms (the Mac's, for the shape only).

The soak (`source/soak.lua`) is QA, not a benchmark: an empty file named `soak` in the same
Data folder runs `soak.tune.matches` (3) whole scripted matches once at launch (after any
autobench; since 0.12.0 the third, `soak.tune.kid`, a Kid match against the Kid computer), at a player's real pace through `scenes/match` (playback, slow motion, camera,
bursts, raising and punishment by the engine's policies), bounded at `maxTurns` (24). It
saves the match before every throw under its own key (`soak-match`, match option `saveKey`)
and every `saveCheck` throws reads it back and unpacks it against the live engine; it
writes no game file (option `noFile`) and turns the recorder and frame log off, so
`games/`, `traces.jsonl` and `frames.jsonl` are untouched. Each frame runs under `xpcall`:
an error ends that match with its traceback. `soak.txt` gets per match the turns, throws
and ending, frames over 100 and 200 ms, the slowest frames with the phase and throw mode,
memory after a full collection before and after and the most seen, and the save checks;
then a summary and `soak done` (about 10 minutes a match). Each slow frame listed says
where its time went: the update (of it the physics and its steps), the draw, the bodies
awake and how much the heap grew that frame (`mem`, net of anything the collector freed;
the `gc` figures in `telemetry/2026-11-14/soak/run2` and `run3` are the same number). Self-test `soak` (one short
match).

For hours of testing over USB (benches and installs with nobody at the device), put an
empty file named `nolock` in the same Data folder: while it is there the game never
auto-locks (`main.lua` reads it once at launch). Delete it when the testing is done.

An empty file named `debug` in the same Data folder shows the developer's items on the
practice pitch's System Menu "Pitch": "readout" and "bench", and records the crank traces
("Crank traces" below) (`tw.debug`, read once at launch). Without it a player sees only play, how to, crank, reset, drill, batons and
title (RC review, 2026-11-15: a stranger could start the bench, which cannot be stopped).

### Engine 1.0

Kubb Engine 0.18.0 to 1.0.0 (2026-11-22, game 0.14.0 build 16 against 1.0.0 build 17).
Core 1.0 checks a line's drag-free speed before any carry (kubb-engine docs/notes/throw.md
"The floor"), so a line no speed reaches costs no 3000-step carry, and a plan under the
knee spends no solve on the top speed. Desktop Lua 5.4 on this Mac, the scene's question
(the person's meter, a kubb's aim height, the grass), each the best of five batches of 100
to 200 solves, both cores measured in the same session (ms a solve):

| ms a solve, desktop | 1.5 m | 2 m | 3 m | 4 m | 5 m |
|---|---|---|---|---|---|
| a default plan, the circle moving: 0.18 / 1.0 | 0.018 / 0.006 | 0.018 / 0.005 | 0.019 / 0.006 | 0.021 / 0.007 | 0.008 / 0.008 |
| `plan.arcFloor`, stance and circle still: 0.18 / 1.0 | 0.028 / 0.006 | 0.016 / 0.005 | 0.016 / 0.006 | 0.017 / 0.007 | 0.018 / 0.008 |
| a kept drive raised to a new floor, the stance walking back: 0.18 / 1.0 | 0.24 / 0.040 | 0.49 / 0.059 | 0.49 / 0.071 | 0.52 / 0.098 | 0.10 / 0.023 |
| the same, the circle moving away: 0.18 / 1.0 | 0.24 / 0.039 | 0.49 / 0.057 | 0.49 / 0.071 | 0.52 / 0.098 | 0.10 / 0.023 |

The slowest single new-floor solve on 1.0 was 0.13 to 0.15 ms (one in a hundred; on 0.18
0.53 to 0.59). On the device, by the two factors (about 280 and about 430 times):

| on the device (estimated) | at 280x | at 430x |
|---|---|---|
| a default plan or `plan.arcFloor` (1.5 to 5 m) | 1.5 to 2.2 ms | 2.2 to 3.4 ms |
| a kept drive raised to a new floor, 1.5 to 4 m (mean) | 11 to 27 ms | 17 to 42 ms |
| the same, the slowest solve | about 42 ms | about 65 ms |

**Decided: the guard stays, the floor cache stays.** The guard (no solve of a kept drive
while the circle or the stance moves, one when the movement stops, the arc greyed
meanwhile) holds back a solve that would now cost 11 to 42 ms a frame and up to about 65,
against the aim's 20 ms frame (50 fps) and the 33 ms of 30 fps: the worst case does not fit
a frame with room, so solving per frame would make the aim stutter at 3 to 4 m. The floor
cache (`s.floorKey`) now saves only a default plan's cost (2 to 3 ms) where it saved 7 to
12; it stays because it costs nothing and keeps a held slide down to one floor. The
`drive-solves` self-test passes unchanged. The one solve the guard makes when the movement
stops is now one ordinary frame (11 to 42 ms) where it was 120 to 220.

The check measures the new-floor case from build 17: the drive section's new row, "a kept
drive raised to a new floor" (release 0 at 1.5 and 3 m, the stance walking back 4 mm a
solve, then the circle moving away, mean and max). If the device's figure is under about
10 ms at 3 m with its max under 20, the guard can go (`aimInput` in `scenes/throw.lua`),
leaving the half-rate skip of "The aim at a short throw". By the same factors the default
plan at 1.5 m should fall from 7.25 to about 2.5 ms, and the aim with B held down and up
from 9.28 ms an update.

**Measured on the device** (2026-11-22, 1.0.0 build 17, the performance check; build 16 on
core 0.18 beside it, ms):

| | 0.18 (build 16) | 1.0 (build 17) |
|---|---|---|
| `plan.solve` 1.0 / 1.5 / 3.0 / 8.0 m | 22.06 / 7.25 / 7.29 / 4.21 | 22.27 / 3.21 / 2.87 / 4.28 |
| solve at the floor, 1.5 m / 3 m | 12.23 / 16.15 | 4.37 / 6.92 |
| `plan.arcFloor`, 1.5 m / 3 m | 11.54 / 6.69 | 3.53 / 3.15 |
| a kept drive raised to a new floor, 1.5 m (walking and the circle moving alike) | not in the check | 34.27 (max 61.9) |
| the same, 3 m | not in the check | 77.1 (max 88.4) |
| aim at 1.5 m, B held down and up: update | 9.28 (max 43.80) | 7.84 (max 35.34) |
| Playdate pro's first baton at 8 field kubbs: slowest frame / choose frame | 124.4 / 89.8 | 108.7 / 88.1 |
| a throw's frame: cluster 5 m / drive 1.5 m / 8 m base | 60.8 / 60.1 / 53.7 | 62.0 / 58.2 / 53.6 |

The repeat cases came in at or under the estimates (a default plan at 1.5 m 3.21 ms, the
floor 3 to 7). The new-floor case did not: 34 ms at 1.5 m and 77 ms at 3 m, two to three
times the estimate at the higher factor (the device runs it at about 850 to 1100 times
desktop Lua, not 280 to 430: this solve is carry steps, which the device runs slower than
the rest of a plan). **The guard stays, and it was the right call**: per frame that solve
would be two to four dropped frames at 3 m. What the player gets from 1.0 is the one solve
when a walk or the circle stops, 34 to 77 ms where 0.18's was estimated at 120 to 220. A
cheaper carry is the engine's to find.

Engine 1.4.1 on the device (2026-11-27, game 1.1.0 build 18, with the cameras from the
player's end; `telemetry/2026-11-27/bench/`): the same as 1.0 within the spread. A throw's
frame: cluster 5 m 62.1 ms, cluster 1 m 58.5, drive 1.5 m 58.0, 8 m base 53.6, drill 44.5,
and the same kubbs toppled (2 / 1 / 2 / 1 / 0). `plan.solve` 1.0 / 1.5 / 3.0 / 8.0 m 23.01 /
3.30 / 4.94 / 4.46 ms. Playdate pro's first baton at 8 field kubbs: slowest frame 111.8 ms,
choose frame 90.3. New match 99 ms, save 75, resume 160; memory after a full collection
1687 KB.

### Engine 1.5

Kubb Engine 1.4.1 to 1.5.0 (game 1.1.1 build 19 against 1.2.0 build 20, 2026-11-28). An
estimate, not yet measured on the device: desktop Lua 5.4, both cores in the same session,
the perfbench's own scenes run without the screen (each the best or the median of many
repeats), and each device figure of 2026-11-27 above scaled by its own desktop ratio, new
over old. What 1.5 changes for the cost: a person's square plan from 2 m out solves its line
once more (docs/notes/throw.md "The square arrival"), field.king checks the computer's
line at every level and searches the throwing line for a stance when it is not clear, and
the square baton strikes a group differently. The real pieces are in the core switched off
(below).

| | 1.4.1 on the device | desktop, 1.4.1 / 1.5.0 | 1.5.0 on the device (estimated) |
|---|---|---|---|
| physics step, the same launch on both cores | | +1 to 2% | the same |
| throw: cluster 5 m, ms a step and steps | 8.09, 383 | 0.0140, 383 / 0.0205, 344 | about 11.8, 344: 4.1 s of physics against 3.1 |
| throw: cluster 1 m / drive 1.5 m (under 2 m: no square plan) | 15.55 / 15.41 | the same | the same |
| throw: 8 m base | 4.16, 467 | 0.0067, 466 / 0.0065, 423 | about 4.1, 423 |
| `plan.solve` 1.0 / 1.5 / 3.0 m, drill | 23.01 / 3.30 / 4.94, 5.74 | the same within 3% | the same |
| `plan.solve` 8.0 m (5 m: no device row) | 4.46 | 0.0153 / 0.0267 (5 m 0.0109 / 0.0183) | about 7.8 |
| drive: solve at the floor, a kept drive at a new floor (1.5, 3 m) | 4.4 / 155, 33 / 150 | the same | the same |
| aim, the circle moving every frame: 1 m / 6 m, update | 27.6 / 5.4 | 1 m the same; 6 m 0.0121 / 0.0207 | 27.6 / about 9.3 |
| aim d-pad 6 m, update (draw 31.9) | 8.6 | as the row above | about 12.5 |
| choose, base / toss / field baton, kid and beginner | 15.7 to 17.6 | within 5% | the same |
| choose, base / field baton, club and pro | 16.1 to 17.7 | about 1.1 to 1.25 times | about 18 to 22 |
| choose, eight field kubbs: kid / beginner / club | 17.5 / 17.4 / 18.0 | 0.049 / 0.183, about 3.7 times | about 65 / 65 / 68 |
| choose, eight field kubbs: pro | 52.1 | 0.117 / 0.124 | about 55 |
| pro's first baton at 8 field kubbs: choose frame | 90.3 | | about 93 (club, not in the check: about 105) |

What gets worse, and the two Playdate-only settings 1.2.0 takes for it (the owner's rule:
the Playdate may run cheaper settings, kept on the Playdate):

- **The computer's choose at a group** (kid, beginner and club: field.king's stance search;
  pro already read its lines). Once a turn, while its aim is shown still for `cpuThink`
  (0.9 s): a club frame of about 105 ms would pass the 100 ms the soak counts as slow. The
  engine's own worst case (ten kubbs huddled behind the king, about 1 ms a decision on the
  desktop, docs/notes/computer-player.md in kubb-engine) would be some 350 ms on the device
  by choose's ratio (about 370 times desktop); the game's own setups did not reach it.
  **Taken:** `cpu.tune.king.step` 0.3 m in `device/enginetune` (the stances tried along the
  throwing line; the engine's 0.15): desktop 0.185 -> 0.12 ms at eight field kubbs, about
  45 ms on the device, a club choose frame about 83 ms. The engine's king probe (a field kubb
  straight behind the king, from the baseline, 100 seeds; king toppled with the play off /
  at 0.15 / at 0.3): club gap 0.3 m 83 / 10 / 10, 0.6 m 76 / 0 / 0, 1.0 m 52 / 5 / 2; pro
  98 / 2 / 2, 93 / 0 / 0, 62 / 0 / 0. `test_enginetune.lua` pins the step and runs the probe
  (30 seeds).
- **The aim at 4 m and out with the circle moving**: about 4 ms more an update. With the
  plan solved every frame the 6 m aim frame went from about 18.6 to 22.5 ms against the 20 ms
  of 50 fps. **Taken:** `throw.tune.halfRateM` 9 (was 2): while the d-pad moves the circle the
  plan is solved every other frame anywhere on the pitch, as it was under 2 m. The 6 m update
  averages about 4.7 ms (9.3 on a solving frame, next to none on a skipped one): frames of
  about 13.5 and 22.5 ms in turn, 18 on average, inside 20 on average but a solving frame
  still a little over it (the draw's 13.2 ms is the rest). The arc
  trails the circle by at most a frame; a throw solves a dirty plan before it launches, so
  the plan thrown is always the circle's own (the `aim-halfrate` and `aim-halfrate-odd`
  self-tests release on a skipped frame and on a solved one and compare the thrown plan
  with a fresh solve).
- **A square baton into the cluster from 5 m**: no code is slower (the same launch costs the
  same), but the level baton sets more of the cluster moving at once, so a step costs more
  (about 11.8 ms on the device) over fewer steps. The flight frame's update was 31.8 ms of
  62; expect it near 40 to 45, and starved frames and a longer rest, as the 1 m cluster's
  15.5 ms steps show today (39 starved, 11.1 s to rest). Nothing to fix on the Playdate short
  of a cheaper physics model; measure it.

Unchanged: everything under 2 m (the short throw, the drive and its floor, the 1 m aim's
27.6 ms replan), the drill, the inkast, raising and the settle, and a lone flight's step.

**The real pieces stay off on the Playdate.** The 1.5.0 core carries the weighed weights
(`body.tune.realWeights`), the baton's flat end (`body.tune.batonEnd`) and the moment of
touch (`world.tune.atTouch`), each switched off by default (bevels and the seated base are
not built). Switched on they would change every throw and add narrow-phase work at every
baton contact (four rim points an end, a second pose a fast step). The game shares no
match with the web or the iPhone and may run the cheaper model: its compromises stay here.
`tests/lua/test_square.lua` pinned them off as the game runs (the switches, the bodies' 1.4
masses and capsule ends, and no file of the game outside the vendored core naming a
switch), so a later core that turns one on by default fails until the Playdate decides on
it with a device measurement. From 1.7.0 that check is `tests/lua/test_corepieces.lua`
("Engine 1.7").

### Engine 1.7

Kubb Engine 1.5.0 to 1.7.0 (game 1.2.0 build 20 against 1.3.0 build 21, 2026-11-28). A
desktop estimate, not yet measured on the device. 1.7.0 brings the Playdate one change of
play, the computer's rare-helicopter hand (`autothrow.tune.tiltApart` 1, the core's
default), and carries the faithful pieces for the web and the iPhone in the core switched
off. Desktop Lua 5.4, both cores the same afternoon:

| | desktop, 1.5.0 / 1.7.0 |
|---|---|
| `make bench`, a throw into the pieces (best of 5, twice) | 0.030 / 0.031 ms a step (about +3%) |
| the same with a turn's debris lying asleep | 0.033 / 0.033 ms a step |
| `autothrow.choose`, the bench's match setup, per level (best of 5 x 200) | 0.036 to 0.043 ms on both, within 2% |

The switched-off faithful code adds a few tests of the switches per step (the +3%); the
computer's new draw costs nothing to see. Expect the device the same within its spread.

**The performance check on 1.7 (game 1.3.0 build 21, 2026-11-29).** The first two device
runs wrote the header, "match start" and "plan.solve" and then nothing for 25 minutes, with
no error logged. Off the device the same build's check runs to "perfbench done" in the
Simulator, whose Lua is the device's (32-bit floats and integers), with `autothrow.choose`
at 0.25 to 0.39 ms per level and setup (about 12 to 19 ms on the device by plan.solve's ratio
of about 48); desktop Lua built with 32-bit numbers, with and without flush-to-zero, takes
8,000 chooses over 500 seeds per level and setup with none above 26,000 instructions. So the
stall did not reproduce and is not a slow choose. Whatever it is, the check now says where:
each section runs as a coroutine of its own (an error writes `<name>: error ...` and the
next section starts; one still yielding after `perf.tune.sectionCapS`, 300 s, writes
`<name>: stopped ...`); the computer section writes each line as it is measured, its
setups first; and `perf-mark.txt` holds the step last begun (the section, matchSetups'
step, the level, setup and rep of each choose, each decision row's rep), deleted when the
run ends. The Playdate's Lua has no `debug.sethook` (checked in the Simulator), so a call
that never returns cannot be stopped from Lua: a `perf-mark.txt` left with no "perfbench
done" names it.

The plan at 8 m, 4.44 ms on core 1.4.1 to 7.16 on 1.7.0 (device): 1.5.0's square arrival.
From 2 m out a person's plan on the Standard meter is square (plan.squareFor) and solves its
line once more, to where the leading end meets the kubb's face (docs/notes/throw.md "The
square arrival"); on the desktop 0.0153 to 0.0267 ms ("Engine 1.5" above estimated about 7.8
on the device). 1.7.0 adds nothing to it (desktop, 1.5.0 and 1.7.0: 0.0183 and 0.0185 ms).

**The faithful pieces stay off on the Playdate.** The 1.7.0 core carries them all switched
off: the weighed weights (`body.tune.realWeights`), the baton's flat end (`batonEnd`,
`rimExact`), the bevels (`body.tune.bevel`), the bevelled sweep (`collide.tune.prismSweep`),
the seated base (`world.tune.seatHold`), the islands (`world.tune.islands`, `islandSub`) and
the moment of touch (`world.tune.atTouch`). Only the engine's `tune/pointer.lua` switches
them on, for the web and the iPhone, and the Playdate vendors `core/` and `version.lua`
alone. On the web they cost two to five times the old pieces' where pieces touch, which the
Playdate's step budget cannot carry. `device/corepieces` lists them and checks them off
with the 1.5 masses, the capsule's ends, the core's drag and the core's hand;
`tests/lua/test_corepieces.lua` runs it on the desktop (and fails if any file of the game
outside the vendored core names a switch or imports an engine tune) and the `corepieces`
self-test in the game as built. A later core that switches one on by default fails both
until the Playdate decides on it with a device measurement.

### Engine 1.8 low-drive aim

In the 32-bit Playdate Simulator, the drive floor asks for the same inverse
carry repeatedly while finding the lowest legal release. `device/carrycache`
keeps the last speed and flight time. The key is the exact range, loft, hand
height above the target, drag, gravity and integration step. Other scene laws
go straight to the engine. The input guard still solves once when movement
stops, and the launch uses the same plan in that frame.

The table uses the fixed `perfbench` drive case on SDK 3.1.2 (2026-11-29).
Each cell is the median of five batch means. A batch solves 20 changing
geometries in 4 mm increments. Stock and cached runs alternated order.

| Simulator solve time (ms) | Engine | Last carry cached |
|---|---:|---:|
| 1.5 m, stance walking | 0.55 | 0.32 |
| 1.5 m, circle moving | 0.55 | 0.32 |
| 3 m, stance walking | 3.00 | 1.47 |
| 3 m, circle moving | 3.00 | 1.47 |

Every field matched across 400 timed comparisons and 144 additional launch
geometries. The `drive-solves` Simulator regression compares the 80 fixed
aims and checks which frames solve. Build 22 measured 156.91 ms walking and
156.98 ms moving the circle at 3 m on hardware. Physical timing of the cache
is pending.

### Engine 1.11

Kubb Engine 1.8.0 to 1.11.0 (game 1.4.0 build 22 against 1.5.0 build 23, 2026-12-02).
Not yet measured on the device. 1.9 to 1.11 took the changing ground (1.10) and the
height field (1.11) out of the engine, but the Playdate never ran them: it keeps
`world.tune.ground` 0, the plane with its surface's texture (`device/corepieces`), and the
engine's own check says the plane is unchanged (kubb-engine `tools/physdump.lua`
bit-identical). The one change in the Playdate's path is the drive floor's search
stopping at adjacent floats (core/throwplan `driveFloor`, kubb-engine edef72d).

The performance check in the Simulator (SDK 3.1.2, the sandboxed launch `make selftest`
uses, each build once; the Simulator's Lua is the device's, its clock is the Mac's), the
throws, median of five:

| Throw | steps to rest, 1.8 / 1.11 | kubbs toppled | ms a step in the Simulator, 1.8 / 1.11 |
|---|---:|---:|---:|
| cluster 5 m | 345 / 345 | 2 / 2 | 0.13 / 0.20 |
| cluster 1 m | 308 / 308 | 1 / 1 | 0.19 / 0.26 |
| drive 1.5 m | 230 / 230 | 2 / 2 | 0.18 / 0.25 |
| 8 m base | 423 / 423 | 1 / 1 | 0.05 / 0.04 |
| drill | 544 / 544 | 0 / 0 | 0.05 / 0.04 |

Every throw takes the same steps to the same rest. The Simulator's ms are the Mac's and
moved between the two runs on rows no code changed (`plan.solve` at 1 m 0.46 then 0.81),
so they are not a comparison. Desktop Lua 5.4, `tools/bench.lua 5` three times on each
core, alternated: 0.031 to 0.032 ms a step on both, with debris 0.034 to 0.035, the match
physics 0.008 / 0.006 ms a step (lone flight off / on) on both, 1137 steps. So expect the
device as build 22 (`telemetry/README.md`, 2026-11-29): a flight frame near 57.6 ms in
the 5 m cluster and 43.2 in the drill, against the 40 ms budget, and the drill's 544 steps
to rest. Core 1.11 brings the Playdate no speed in flight; its savings in the CHANGELOG
are the pitch's (the web and the iPhone).

The carry cache (`device/carrycache`, "Engine 1.8 low-drive aim") on 1.11, the Simulator,
median of five batch means of 20 solves, engine and cache alternated (ms a solve):

| | core 1.8: engine / cache | core 1.11: engine / cache |
|---|---:|---:|
| a kept drive raised to a new floor, 1.5 m walking / circle | 1.19 / 0.60, 2.32 / 1.16 | 0.51 / 0.50, 1.01 / 1.01 |
| the same, 3 m walking / circle | 3.58 / 1.55, 3.68 / 1.61 | 1.35 / 1.35, 1.41 / 1.40 |
| `plan.solve` 1 / 1.5 / 3 / 8 m | | 0.459 / 0.468, 0.049 / 0.039, 0.098 / 0.099, 0.147 / 0.147 |
| `plan.solve`, a drilled kubb at 6 m | | 0.104 / 0.054 |

1.11's floor search no longer asks the repeats the cache caught (the drive costs the same
either way, and less than 1.8 with the cache), but a drilled kubb's plan still asks the
same carry again and the cache halves it, so the switch stays (`device/enginetune`). The
`drive-solves` self-test still compares its 80 aims with the engine's.

### Flight frame pacing, 2026-12-02

Off-device figures only (a desktop model and the Simulator); **the hardware run is still
owed**. Build 22 on the device (2026-11-29) ran 57.6 ms a flight frame in the 5 m cluster,
51.6 in the 8 m base and 43.2 in the drill against the 40 ms target. The QA pass of
2026-12-02 traced it to the throw scene's pacing: every throw that topples something
turns the camera's half circle at `swingPeriod` (60 ms), and the physics fills what the
draw (25 to 28 ms) leaves of it. Two scene-side changes, in `device/flightpace`
(docs/notes/throw.md "Playback"):

1. A turning frame gets `swingPeriod` only while the physics is behind: under 0.5 s computed
   ahead of the picture, until it is over 0.7 s again; else `framePeriod`.
2. The physics' budget also takes off the update's own work after the physics (poses,
   bursts, knocks, camera: `afterEst`, estimated like the draw), which nothing counted.

The half-step overrun of `playback.advance`'s stop rule is left alone: the rule centres the
frame's end on the budget (a step ends anywhere from half a step short to half a step
over), so taking half a step off as well would cost the clusters 5 to 8 ms of physics a
frame for no gain on the mean.

Neither touches the physics: a budget decides only where `playback.advance` stops stepping
this frame. `tests/lua/test_flightpace.lua` steps core/bench's three match throws to rest
in frames of varying budgets and look-ahead caps and gets the same steps, the same
recorded frames and the same state at rest, bit for bit (`%a`), as `playback.finish`.
The performance check now prints each run's state at rest as a hash, the draw of the
half circle's frames apart from the others, and how many turning frames got 40 and 60 ms.

`tools/pacebench.lua` (`lua5.4 tools/pacebench.lua [--draw MS] [--after MS]`) plays the
same three throws through a copy of the flight loop on a virtual clock that charges each
physics step its device cost by kind (the autobench of 2026-11-27: lone 0.785, air 2.864,
ground 6.502, multi 10.941 ms) and each frame build 22's draw (28 ms while the half
circle turns or before a hit, 19 from the layer), with 1 ms of update before the physics,
2 after (a guess) and 2 ms of display. A model, not a measurement: it ranks the pacings and
checks the physics. Every run ends on `playback.finish`'s steps and hash. Defaults:

| Throw | pacing | live frames | frame ms mean / max | release to rest s | turning frames at 40 / 60 ms |
|---|---|---:|---:|---:|---:|
| hit | main | 53 | 50.4 / 65.8 | 3.04 | (all at 60) |
| hit | change 1 alone | 53 | 50.4 / 65.8 | 3.04 | 0 / 18 |
| hit | change 2 alone | 65 | 46.6 / 65.8 | 3.41 | (all at 60) |
| hit | both (this branch) | 65 | 46.6 / 65.8 | 3.41 | 0 / 23 |
| miss | main | 52 | 41.2 / 51.8 | 2.60 | |
| miss | both | 58 | 40.4 / 51.8 | 2.80 | |
| drill | main | 189 | 40.6 / 51.8 | 8.15 | |
| drill | both | 220 | 39.5 / 51.8 | 9.17 | |

What the model says, to be checked on the device:

- Change 1 changes nothing in the model: the physics is behind (under 0.5 s ahead) through
  every turning frame of the hit, so every one still gets 60 ms. The QA estimate (8 m base
  51.6 to about 40 ms) assumed the physics had time to spare because no frame starved; but
  the pace (`playback.pace`) slows the picture long before a frame starves, so "not starved"
  does not mean "ahead". If the device's turning frames print "at 40 ms 0", change 1 buys
  nothing there and can go.
- Change 2 brings the frames down by about what the after-physics work costs, and costs
  time to rest in proportion: wherever the physics is the bottleneck (every throw here),
  each millisecond taken from it a frame is shown later. The drill's frame 40.6 to 39.5
  ms, its rest 8.15 to 9.17 s (+12%); the hit's 50.4 to 46.6, its rest +12%. With 1 ms of
  after-physics work the drill was already under 40 and change 2 changed nothing.
- So neither change reaches 40 ms in the clusters, and both trade frame time against time
  to rest when the physics is short of time. Only a cheaper draw ("Drawing speed",
  lever 2 below) gives both.

The performance check in the Simulator (SDK 3.1.2, sandboxed as `make selftest`; main's
code with this branch's `perfbench.lua` against this branch, five runs a throw each): every
throw the same steps to the same state, all five runs alike, on both:

| Throw | steps | state hash | toppled | turning frames at 40 / 60 ms (branch) |
|---|---:|---|---:|---:|
| cluster 5 m | 345 / 345 | 1c63b249 / 1c63b249 | 2 / 2 | 48 / 0 |
| cluster 1 m | 308 / 308 | 05a6a88b / 05a6a88b | 1 / 1 | 54 / 0 |
| drive 1.5 m | 230 / 230 | 0f36f24a / 0f36f24a | 2 / 2 | 41 / 0 |
| 8 m base | 423 / 423 | 5e850a78 / 5e850a78 | 1 / 1 | 47 / 0 |
| drill | 544 / 544 | 26a7418c / 26a7418c | 0 / 0 | (no half circle) |

The Simulator's physics is the Mac's (0.05 to 0.2 ms a step), so it is always ahead and
every turning frame takes the 40 ms branch: that exercises change 1's other path, and says
nothing about the device's timing. Its frame times sit at the Simulator's own 21 to 22 ms
on both builds. `make selftest` on the branch: 82 of 82 DONE, 566 frames, 560 byte for byte
the same as main's; the other six (`bench-01`, `match-sheet-02`, `match-whole-03`, each at
both sizes) differ in wall-clock text only (the bench's Mac timings, a game file's time
stamp, a match length in real minutes), as they do between two runs of main.

The aim's allocation (about 1.2 KB a frame in the QA pass's measure): a Simulator probe
that wrapped every function of `camera`, `crank`, `swing`, `plan`, `flight`, `recorder`,
`sound`, `render/hud` and `render/world` found none that makes a table or string per aim
frame; the frame's growth was charged to `camera.lookAt`, which allocates nothing when
called alone on the same camera. So the source is not found. One possibility, unproven,
is the Lua stack being grown again each frame after the collector shrinks it (no garbage
the game makes); the QA measure also ran its own input driver inside the update. Nothing
simple to remove, so nothing changed.

The draw of a flight frame (lever 2, no device run yet; nothing changed). In the half
circle's frames the camera moves every frame, so the frame cache and the layer cannot
help: the pitch, every piece and its shadow are projected and drawn again. The HUD is
already plates and layers (one image each when unchanged), and the minimap and clock are
layers. What could be cut there changes pixels, so it is a design call: 1 px outlines on
faces under some size (a 30 px 2 px outline 145 us against 100 at 1 px), no shadow for a
piece that has not moved since the release, or the half circle's frames drawn without
the dashed lines. Caching the pitch lines needs a still camera, which the half circle is
not. The performance check's new line (turning frames' draw against the others) and the
autobench's profiled match case (`render/world` laps, HUD, display) give the split.

To measure on the device (the owner): build, mount the data disk (`pdutil <port>
datadisk`), back up the Data folder and hash every file but `frames.jsonl` and
`soak.txt`, copy the build to `/Games/ThrowingWood.pdx`, create empty `perfbench` and
`nolock` files in `/Data/com.throwingwood.playdate/`, remove AppleDouble `._*` files,
eject, run (`pdutil <port> run /Games/ThrowingWood.pdx`), wait about nine minutes
without mounting, then mount, `grep -q "perfbench done" perf.txt`, copy `perf.txt` into
`telemetry/<day>/bench/`, delete `perf.txt` and `nolock`, remove `._*` files and check
the saves' hashes against the backup. Compare with build 22's file
(`telemetry/2026-11-29/bench/run2-engine-1.8.0-perfbench.txt`): each throw's steps and
toppled must be the same (345, 308, 230, 423 and 544 steps); the state hashes are new, so
they compare runs of this check with each other (the five runs of a throw agree). The frame
means and release-to-rest times say what the two changes bought and cost: change 1 helped
where a throw's "turning at 40 ms" is above 0 and its frame mean fell; change 2 helped
where the drill's frame mean is at or under 40 ms; either one cost too much if a throw's
rest grew by more than the frame time fell.

## Drawing speed

On the device a graphics call costs 20 to 50 us (a small `fillPolygon` 41 us,
`drawPolygon` 50 us, `drawLine` 46 us, `setPattern` 33 us), `drawText` about 0.6 ms
and copying a full-screen image about 0.7 ms. So:

- `render/world` keeps the last frame as an image and copies it when a frame shows
  exactly what the last one did. The key is the camera, the item list and its length,
  the pose version, the baton and `render.world.advantageY` (the match's advantage line).
- Each item keeps what depends only on its pose (world corners, the shadow outline, face
  normals and shades). Change a pose only through `render.world.setPose`: it marks the item
  stale and bumps `render.world.poseVersion()`, which is what invalidates the caches. A lying
  baton is an item too (`baton = true`, its axis from the pose): drawn from the cached pose
  each frame like the flying baton, with nothing prepared. After
  changing `render.world.tune` or anything else the caches cannot see, call
  `render.world.invalidate()`: it drops the frame image and every item's prepared shadow
  and shading.
- The layer (`tune.layer`): while the camera holds (it holds after the impact camera has
  settled, and in the calm tail) and some pieces move, the pitch and the pieces that did not
  move in the previous frame are drawn once into a background image; each frame is that
  image, then the moving pieces (and the baton) and any still piece whose screen box
  overlaps them, closed over overlaps, redrawn in the same depth order as a full draw. It
  is dropped when the camera, the item list or a background piece changes. `setPose` with an
  unchanged pose changes nothing. The `layer` self-test draws every layered frame of the hit
  throw a second time from scratch (`render.world.verify`) and needs at least 50 of them
  with no pixel different (66, 0 on the Simulator since the shorter slow motion; 112
  before).
- The device autobench turns the crank recorder and the frame-time log off while it runs
  and restores them after, so its scripted throws never reach `traces.jsonl` or
  `frames.jsonl`.
- `render/hud` draws the minimap and the clock as layers: to the screen while their
  inputs change, into an image (on the 8 px grid, through `gfx.setDrawOffset`) once a
  frame repeats the last frame's inputs, then copied until an input changes. The minimap
  layer keys on the pose version and the advantage line; the aim line, player, landing mark
  and baton dot are drawn on top every frame. The other parts (rail, prompt, plan chip,
  rest flag, result flag, slow motion flag, verdicts, readout) are plates: one image each,
  redrawn only when their own key changes, so a frame that changes nothing costs one image
  draw per part. The title (one image per highlighted choice) and the
  match's hand-off and winner cards (`render/cards`, built once per card and kept in
  `s.card`) are each one cached 400 x 240 image, copied every frame: no text is drawn
  while they wait.
- The throw as a clock (DESIGN 4; "The throw"; it replaced `hud.gauge`, the loft plaque,
  the power chip and the drill callout, 2026-11-15): `hud.clock(st)` takes a table the scene owns and
  reuses (`phase`, `arm`, `crank`, `back`, `powerLo/Hi`, `releaseLo/Hi`, `deadDeg`,
  `overDeg`, `lastBack`, `lastStop`, `prompt`; angles are arm degrees, 0 = 6 o'clock,
  backswing negative, drawn on the left). The face (frame, ticks, the dotted dead slice,
  the hatched overpowered slice, the targets as grey slices with a black rim segment, the
  last throw's hollow dots) is one image keyed on those values rounded to whole degrees;
  the hand (thick with a white edge while throwing, thin at the idle crank) and the live
  peak dot go over it, and the whole dial is a layer like the minimap. `hud.tune.clock`
  places it at 351 207, r 30, under the prompt flag. Its calls (the `clock-gauge`
  self-test counts them): 13 a frame while the hand moves with a peak, 6 for an idle
  crank, 1 for a frame that repeats the last, about 66 once when the targets change.
  `hud.verdicts(powerV, releaseV, steady)` (one plate, 73 222 180 15, misses white on
  black) and `hud.planChip(kind, value)` (250 182, `TILT R 5°`, `SPIN L 2`, nothing at 0)
  are plates keyed on their arguments; `hud.cutFlag(text)` in the same place gives a
  drilled kubb's rest distance (never at the same time as the plan chip). The result flag
  (`hud.flag`, right edge 316, y 199) and the slow motion flag (y 182) sit left of the
  clock, widening to the left.
- The ground (`render/world`): the rough is a `setPattern` fill whose 8 x 8 phase follows
  the projected middle of the far baseline (64 shifted patterns made once), so it travels
  with the pitch rather than sliding under a screen-fixed pattern. It is drawn as two fills
  that stay on the screen: everything below the projected far edge (`roughFar`), then the
  pitch's footprint white. The far edge is `roughFar` out along the camera's own heading,
  so the two fills hold whichever way it looks (the half circle looks back down the
  pitch). The rough is the grass's short dashes; until game 1.5.0 each surface had its
  own (`roughBySurface`: sand a denser stipple, snow a sparse sprinkle on white, swapped by
  `render.world.setSurface`), gone with the sand and snow (Kubb Engine 1.10). The three ground quads 120 m wide it replaced cost 2.8 ms a
  flight frame on the device, the two fills about 1.3. All of it is inside the frame cache
  and the layer. There are no grass tufts (about 2 ms a flight frame) and no speed lines
  (both dropped 2026-11-13, speed over niceties).
- The `drawcalls` self-test counts graphics calls per frame by kind (aim, flight, impact,
  rest). Before the Woodcut look: 45/126/99/16 mean; with it: 41/150/110/17; after the
  speed fix (no tufts, no speed lines): 39/134/111/17; with the camera's half circle
  (2026-11-14): 39/134/160/20, the impact frames full draws while the camera turns (paid
  for by `swingPeriod`, measured on the device); the same throw before the clock
  (2026-11-15, gauge and plaque, its old swing): 61/132/158/20; with the clock, the circle
  and the plan's clean throw onto b3: 55/128/140/21 (the clock and the plates are layers
  and images; the circle is two polygons and four lines a pass). Keep flight and impact
  within about 30 of those.
- The dashed lines share one ground row. Reject a row or dash outside the display
  before calling the SDK, with room for the pen and pixel rounding. A stake sets its
  pen only when it can be seen. Against the previous renderer, 300 Simulator views
  of the same pitch (both ends, varying zoom, horizon and pen width) matched at every
  pixel. The world used 7,530 line calls instead of 14,182 and 4,704 pen changes
  instead of 5,756. The normal `drawcalls` scenario measured 115 calls per flight
  frame and 135 per impact frame. Hardware frame time still needs a device run.
- A new part of the HUD that depends on something must put it in its layer's key, or the
  layer will show a stale image. `make selftest` frames compared pixel for pixel before
  and after (`cache = false` against `true`) catch this.

## Frame-time log

To tell the deliberate slow motion from dropped frames, every throw (practice and match)
appends one JSON line to `frames.jsonl` in the Data folder (`source/framelog.lua`, on only while the `debug` file
is in the Data folder since 1.1.1, no menu item; the line is `device/frametel.encode`, written once in the throw
scene's `landed`, never during the flight; not in instant mode). Past
`logcap.maxBytes` (1 MB) the file becomes `frames-1.jsonl` (replacing an older one) and a
new one starts (`source/logcap.lua`; checked before each line). Collected with a dozen
number fields on one table per throw scene (`s.ft`, reset at launch) and two maxima on the
playback table; nothing is allocated per frame. `traces.jsonl` is separate and unchanged.

```
{"v":1,"time":"2026-11-20 19:42:07","scene":"match","proj":"baton",
 "pre":[41,0.82,20.0,24.1],"slow":[52,1.07,20.6,38.2],"post":[30,0.61,20.3,22.0],
 "starved":3,"stall":44.0,"awake":6,"contacts":27,"bodies":28,"steps":712,"phys":512.3}
```

- `scene` `practice` | `match`; `proj` `baton` | `kubb` (lobbed) | `drill`.
- `pre`, `slow`, `post`: the flight's shown frames before the slow motion, in it
  (`playback.speed` below 1, the ease back included) and after it, each `[frames, real
  seconds, mean frame dt ms, max frame dt ms]`. Frame dt is the device's measured frame time
  without the input's 0.1 s cap (`p.raw`). A throw that hits nothing is all `pre`.
- `starved`: shown frames whose show time was clamped because the physics had not computed
  that far (playback waited; frames in the calm tail are not counted); `stall`: the longest
  run of them, ms of real time. Lines written before 2026-11-13 count the tail too.
- `awake`, `contacts`: the most bodies awake and contacts in any physics step; `bodies`:
  bodies in the world (six stakes included); `steps`: physics steps; `phys`: ms the physics
  took (`playback` busy time). About 200 to 250 bytes a line.

Slow frames inside `slow` with `starved` 0 are the slow motion doing its job. In flight a
frame takes `throw.tune.framePeriod` (40 ms) by design; a mean dt well above that means the
draw or the physics overran its share, and `starved` means the pace could not keep the
picture behind the physics. The `flight` self-test reads its line back.

## Crank traces

Traces are recorded only while the `debug` file is in the game's Data folder at launch
(above; Jamie's Settings sheet, 2026-11-20: "yes this is debug info, move it."). Until
then the System Menu had a "Record" item, on by default; it is gone, and a player's
System Menu has no recording switch. Self-tests leave it off. To collect traces: put an
empty file named `debug` in the Data folder (on the device: `pdutil <port> datadisk`,
then `Data/com.throwingwood.playdate/` on the PLAYDATE disk; Simulator:
`~/Developer/PlaydateSDK/Disk/Data/com.throwingwood.playdate/`), relaunch the game, throw,
and copy `traces.jsonl` (and `traces-1.jsonl`) off. Every swing is appended as one JSON
line to `traces.jsonl`. Without the file nothing is written, and traces already on a
device stay where they are, never deleted (a device that recorded before this keeps its
files). The file is capped: past `logcap.maxBytes` (1 MB, about 750 swings) it becomes
`traces-1.jsonl`, replacing an older one, and a new one starts (`source/logcap.lua`;
checked before each line; at most about 4 MB of logs in all). Read both when collecting.
The format is documented at the top of `source/core/trace.lua` (samples are
`[dt, raw crank degrees]` per frame from the first wind-up frame to release or let-down,
not the cooldown after a release, plus the result: what the swing measured, then the
plan and the launch, "The throw"). kubb-engine's `lua5.4 tools/replay_traces.lua <file>` replays each
line through the current `core/swing.lua` and prints recorded vs replayed results;
`--current-sign` replays with today's `forwardSign` instead of the recorded one. The test
fixture is kubb-engine's `tests/fixtures/traces/sample.jsonl`. Drill lines add the fields in "Drilling"
above; `replay_traces` reads them like any other line (the swing is the same).
