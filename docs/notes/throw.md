# The throw, aim, input, tunables and playback

Subsystem notes moved out of `AGENTS.md` (2026-11-17). The hard rules are also in
`AGENTS.md`; this file keeps the detail and the history. Paths are from the repo root.

Kept here for the Playdate's throw scene, screens, input provider and playback. The core
modules it describes (`core/swing`, `core/throwplan`, `core/camera`, `core/wind`, the
`tune` tables) are kubb-engine's since v0.2.0, and the engine's copy of this note
(`docs/notes/throw.md` there) is the one to update for a change to them.

## The throw

DESIGN 4 is the rule book (Jamie and Tyler, 2026-11-15, after play-testing the stop on the
notch: "one way to throw, modelled on how a real player throws"). The pure parts are
`core/swing` (the crank only: the clock), `core/throwplan` (`tw.plan`: target, stance and
plan to the clock's targets, and a measured swing to a launch) and `render/hud`'s clock,
verdicts and plan chip; `scenes/throw.lua` puts them together, the same for batons and
drilled kubbs. It replaced the stop on the notch, the A/B + crank swivel and loft, the
double taps, `flight.loftBoost` in the player's throw, the loft plaque, the power chip,
the stop and cut flags, the drill callout and the first HOW TO THROW (written again for
this throw: "HOW TO THROW" below).

- **Controls** (aim mode). The d-pad alone moves the target circle (`s.markerX`,
  `s.markerY`, view frame; 0.5 m across, `throw.tune.markerRadius`), faster the longer it
  is held (`drill.tune.markerSpeed` .. `markerSpeedMax`), kept in `drill.clampMarker`'s
  area (3 m either side, 3.5 to 8.6 m out). It stays where the d-pad leaves it: no
  snapping (Tyler's play test, 2026-11-15: the circle locking onto the kubb made 8 m too
  easy and left no way to aim off it for the wind). A circle moved with the d-pad
  (`s.markerSet`) stays put for the team's next throw while a live target stands within
  `keepNear` (1 m) of it, its default arc read again for its distance (`retarget`;
  Codex on #98); one never moved starts
  each throw on a live target (`s.markerOn`, kept while that target stands).
  `throw.aimAt` (self-tests, callers aiming at a piece) still snaps onto a standing target
  within `snapRadius` (0.25 m; `plan.snap` over `s.snaps`). A + d-pad walks (`walkSpeed`,
  along the line, back to `backMax`, up to
  the advantage line for a baton, the baseline for a kubb) and sets `s.stanceSet`; until
  then the stance is `plan.stance`, straight behind the circle as far forward as allowed.
  B + up/down move the planned release (`throw.stepArc`) from the release as planned down
  to the throw's floor and up to `releaseMaxDeg` and set `s.arcSet` ("The drive" below);
  until then the release is `throw.defaultArc(s)`: a drill's half past 1, a
  baton's by the distance from the stance to the circle (`plan.arcFor("baton", d)`: since
  engine 0.16 the lowered line, 15 at 1 m and under, 6 at 1.5 m, 13.6 at 4 m, 37.5 at 6 m,
  60 at 8 m; engine 0.10 to 0.15 half past 5 at 2 m and under, 4 o'clock at 8 m, a line
  between; until 0.10 it went by the target's kind, base 3 o'clock, king half past 3, field
  4), read again on every solve, so it follows the circle and the stance until B sets the
  arc. B + left/right:
  a baton's tilt (`s.tilt`, to `tiltMaxDeg`), a kubb's spin (`s.spin`, to `spinSteps`
  taps, fractions too). Any value in range since engine 0.9 (`planTicks`): a tap moves one
  tick (`plan.tune.arcTickDeg` 5, `tiltTickDeg` 1, `spinTick` 0.25), held past
  `throw.tune.tickHold` (0.3 s) a tick a frame, clamped by `plan.clampRelease`,
  `clampTilt` and `clampSpin`. The plan chip shows a fraction of spin (SPIN R 1.25). While A or
  B is held the crank does not throw. The swivel is always the plan's (`s.sol.swivel`).
- **The plan.** `replan(s)` (`throw.replan`) runs `plan.solve` into `s.sol` (reused, no
  tables) only when an input changed (`s.planDirty`: the circle, the stance, the arc, the
  projectile) or what it is solved on did (`s.planLevel`: the meter or the level,
  `throw.planBy`). A new throw's circle starts on the live target nearest the
  thrower (`retarget`; it stays on its target while that stands: practice after a throw,
  a team's later batons); the arc and tilt start afresh each match throw, and so does the
  spin, but for a kubb's: it is kept for the side's next kubb in the same inkast turn
  (`setup.turn`, set by `scenes/match`; as the engine's session does since 0.9) and goes
  when the turn ends or the side changes. Stay put: a
  team's later batons of a turn keep a stance walked with A. AROUND THE PITCH gives its
  own stance (`setup.playerX`). For self-tests and callers: `throw.aimAt(s, x, y)` (the
  circle, snapping onto a standing target within `snapRadius`), `setStance`, `setArc`, `setTilt`, `setSpin`.
- **The person's meter** (Kubb Engine 0.13; kubb-engine's docs/notes/throw.md "The
  person's meter"). `throw.planBy(s)`: a person's throw is planned on their meter,
  `q.meter = plan.meter(s.throwLevel)` (since game 1.1.0 on Kubb Engine 1.3: the person's
  own throw level, `"easy"`, `"hard"` or nil for standard, which `scenes/match` sets from
  `setup.thrower.throw`; docs/notes/saved-players.md "Throw levels"); `plan.solve` keeps the meter's table
  for the throw's distance as `s.sol.level`, and `launch` gives `plan.launch` no level, so
  it reads that table. The bars go by the distance and the level (at 8 m, power and release half
  widths: Easy and Standard 2 and 5 degrees, hard 2 and
  3.5; the release bar widens 0.45 a metre closer in; a kubb's the same since engine
  0.16, 1.35 times before). Since engine 1.3 a person's throw has no nerves at any level:
  inside both bars and steady it goes where it is aimed, Easy gives more time to press.
  The crank dial draws whatever bars the plan gives; at hard's 3.5 degrees at 8 m the
  release bar is the narrowest a person meets (to check on the device): every solve may move them,
  and the clock reads `powerLo..powerHi` and `releaseLo..releaseHi` from the plan each
  frame (its face is keyed on them), so they are redrawn whenever the circle or the
  stance moves. A release past its bar pulls a person's baton off the line
  (`plan.releasePull`): HIGH with PULLED LEFT, LOW with PULLED RIGHT, in the verdicts'
  side cell (`hud.verdicts`' fourth cell, `L.sideV`). The Playdate's throws (`s.watching`)
  keep their level: its own plan comes from `core/autothrow`.
- **The Kid meter (retired in 3.2)** (Kubb Engine 0.15; kubb-engine's docs/notes/throw.md "The Kid meter",
  docs/notes/kid-mode.md). In a Kid match (`s.kid`, from the setup) `throw.planBy` plans a
  person's throw on `plan.meter("kid")`: bars about five times the standard's at 6 m
  (17.6 and 48 degrees either side; 27.5 and 75 at 3 m and under), an error inside them
  counting a fifth as much, a gentler pull and shake past them, and a soft flick's
  shortfall counted at 0.3 (`flickIn`). The clock draws the wider bars from the plan as it
  draws any. Replayed on the desktop, the 23 swings recorded on the device with a plan
  (`telemetry/2026-11-15/traces.jsonl`, the first day of the clock throw: two people
  learning it at about 8 m) land inside both bars 14 times on the Kid meter against 4 on the
  standard, and within 0.3 m of the aim (length and side of the clean launch) 11 times
  against 6; the mean length error halves (1.17 against 2.28 m) and the side error is a
  third (0.11 against 0.34 m). A helicopter counts in a Kid match: the flag at release says
  HELICOPTER: IT COUNTS.
- **The level.** `throw.levelFor(s)`: `s.level` (a named player's, or the Playdate's
  match option COMPUTER) or `throw.level`, which `main.lua` reads from the datastore
  "level" that the System Menu's "Level" kept until 0.13 (club by default; the item is
  gone: a person's level no longer changes their throw). It is the Playdate's throw level,
  the trace line's `level` and what the game file's [Throw Levels] name.
- **The throw.** On a release `launch(s, r)` takes `plan.launch(s.sol, r, {projectile,
  tilt, spin})` (no level: the meter's) and `fire` launches `world.launchBaton` or
  `world.launchDrill` (with `L.scatter` last, the hand's steadiness, engine 0.11) with
  its outputs (and the flight prediction the cameras use with the same speed, loft and
  swivel). The swing's let-downs (stopped at or before 6) throw nothing. The recorder adds
  no samples in the swing's cooldown.
- **The view from the player's end** (game 1.1.0; `s.turned`, set by `scenes/match` for the
  Playdate's throws against the Playdate). The throw is set up and simulated in the
  thrower's frame as always; only the camera and the drawing turn. `throw.endCamera(s)`
  makes `camera.fromEnd(s.endCam, pts, throw.tune.endBox, "end")` in the player's frame
  from the king, the thrower and the Playdate's circle (the points of the engine session's
  `wide.endCamera`), then turns it back into the thrower's frame. It is made at
  `throw.prepare` and again at `throw.showAim`, and held for the whole throw: no follow or
  impact camera, the baton comes from the far end toward the player (engine 1.4.1's
  `camera.endFollow` is not used; the camera is the fitted one, as the engine's guidance
  for Reduce Motion holds). From engine 1.4.1 kind "end" is a person's eyes 1.6 m up and
  1.2 m behind the middle of the baseline, turned toward the points, where it was 3.2 m
  back and 3 m up looking straight down the middle. So the player's own baseline, under
  those eyes, is no longer kept: kept, it slanted across the middle of the screen. The box
  is 56..314, 18..212, between the minimap and the WATCH tab and clock and over the SPEED /
  SKIP plaque, so a kept point (a targeted base kubb too) never stands behind them; with
  the whole screen as the box a targeted base kubb could stand behind the clock, and a box
  above the HUD row (bottom 156) brought the base kubbs back large against all three. The
  cost: on a turn at field kubbs the player's base kubbs are just under the frame, and a
  baton thrown long leaves it at the bottom. `render.world.setTurned` turns the ground
  and the light; the HUD's minimap (`hs.turned`, in its layer key) and the wind arrow turn
  too. Pass and play never sets it.
- **The watch camera** (game 1.7.0, Kubb Engine 1.13.3's `core/watch`, the web's and the
  iPhone's TV camera; Jamie 2026-12-04: "TV is great!"): while the Playdate's throw flies
  and rests, `throw.tune.watchCam` (`"tv"`; `"near"`, `"side"`, `"target"`; nil keeps the
  end camera) replaces the end camera. `tv` is the director: a shot list a throw (near, a
  step in from the player's end on a 40 degree lens; side, a broadcast camera on the
  sideline; target, low behind the strike looking back at the thrower), cut once 0.22 s
  before the strike so the slow motion plays on the second angle. The web samples a whole
  recording first; here the physics runs ahead of the picture, so `watchFrame` grows the
  track as frames are recorded (the projectile in the player's view frame, one sample a
  recorded frame), the landing is the flight's stage 1 prediction until the physics knows
  the first contact, and the shot list is picked at the launch from whether the Playdate
  aimed at a piece (`s.cpuTarget`). The camera is made in the view frame and turned into the
  thrower's (`turnCam`, as the end camera). The box is the screen under the rail
  (`throw.tune.watchBox`). Off under Reduce Flashing (the web: Reduce Motion) and for a
  skipped throw. It makes one small table a frame (core/watch's goal). Not yet timed on the
  device: closer lenses draw larger pieces, so the 40 ms frame needs measuring there.
  Self-test `watch-cam`.
- **Speed** (game 1.1.0, `s.speed` 1, 2 or 4, `s.watching` only): the Playdate's swing on
  the clock, the flight and the rest hold run on `dt * s.speed`. The flight is computed
  ahead, so the throw is the same at every speed. `s.watchBar` draws the SPEED / SKIP plaque
  (`render/watchbar`, docs/notes/match.md "VS PLAYDATE: the player's end, SPEED and SKIP").
  A skip sets `s.instant` and `s.speed` to `scene.tune.skipSpeed` (1000).
- **A baton to go** (game 1.1.0, `throw.setTogo(s)`, docs/notes/match.md "Throw to go"): the
  circle on the ground `togo.tune.markerShort` (1.4 m) short of the king, on no piece, and
  the release at `togo.arc()`; the person may move either as for any baton. No wind. The
  circle may come as near as the set-up's `markerNear` (2 m, `s.markerNear`), under the
  drill area's 3.5 m that every other throw keeps (Codex on #169).
- **The Playdate's throws** (`throw.autoLaunch(s, a)`, `s.scripted`): `core/autothrow`'s
  launch as it is, mistakes included (`a.speed`, `a.loftDeg`, `a.swivel`, `a.tumbleRate`,
  `a.tilt`, `a.legal`; a kubb drilled with `a.drill`'s `world.launchDrill` fields, its
  `scatter` (the level's `drillScatter`, engine 0.11) included, lobbed
  when there is no `a.drill`; `a.drill` with only a circle, the autobench's case, is the
  plan's clean drill onto it). With `a.swing` and not instant the scene goes to mode
  `cpuswing` first: the Playdate's arm on the clock, back to `a.swing.back` over
  `cpuBackShare` of `cpuSwingTime` (0.6 s) and forward to `a.swing.releaseAngle`, then the
  throw, with its dots kept on the clock. `throw.showAim` shows its stance, and its circle
  when `a.plan` says where (`s.cpuTarget`); the clock shows `a.plan`'s targets.
- **The clock** (`hud.clock`, "Drawing speed") is always on in the throw scene: the scene's
  `s.dial` (reused) gets the swing's phase, arm and peak (the idle crank's arm), the plan's
  targets, the dead zone (`swing.tune.startBackDeg`) and overpowered past `overDeg` (150, 11
  o'clock), the last throw's peak and stop as dots (until the next wind-up), and the prompt:
  `WIND BACK` (idle, and winding short of the power target), `FLICK!` (inverted, inside
  it), `EASE OFF` (past it), `CRANK DOWN` (the crank parked behind 6 without arming: it must
  come down through 6 first), nothing during the flick; `WATCH` for the Playdate. In flight
  and at rest the hand stays where the crank stopped. `s.promptText` keeps the prompt for
  self-tests.
- **After a throw** `hud.verdicts(powerV, releaseV, steady, sideV)` (SHORT/POWER ON/LONG,
  LOW/ON TIME/HIGH, STEADY/SHAKY, and the nerves' PULLED LEFT/STRAIGHT/PULLED RIGHT, all
  `plan.launch`'s; "Nerves") shows from rest until the next wind-up, the player's
  throws only (`s.showVerdicts`; a new team's turn clears them). The result flag and the
  slow motion flag sit left of the clock. A drilled kubb's rest distance from the circle (`18 CM AWAY`,
  `s.restText`) is a flag in the plan chip's place (`hud.cutFlag`), at rest and on the next
  aim while no tilt or spin is planned. Decided 2026-11-15: the drill callout went (its
  SHORT/ON/LONG was the power band's, now the verdicts' first cell; its ruler and its 234 px
  plate overlapped the verdicts), and its distance moved to that flag. `hud.planChip` shows
  TILT or SPIN while it is not zero.
- **Crank direction** (Jamie, 2026-11-19: "a playdate user was super confused because he
  was turning the crank opposite of the direction I thought made sense. He says even though
  he knows it now it is still backward to him. That feels like a left - right hand pref for
  playdate crank."). `source/device/crank.lua` (`tw.crank`, `test_crank.lua`) keeps the
  device's choice: `crank.apply(flipped)` sets `swing.tune.forwardSign` to the core's own
  sign (`crank.defaultSign`, read at load) or its opposite; the vendored core is never
  edited. `main.lua` reads the datastore `crank` at launch (`crank.valid`: only `{ flipped =
  true }` is flipped; anything else, a damaged file included, is today's direction) and
  sets `throw.crankSaved` to write it back, never in a self-test run (that branch never
  reads it either, so no scenario depends on a device's choice). The choice is
  "crank" in the scene's own System Menu item on every scene with a throw: Pitch (after
  "how to"), Drill and Match (after "play"); it acts when the menu closes and the item reads
  "play" again. `throw.flipCrank(s)` flips it, drops a wind-up in progress (the swing to
  idle unarmed, the arm read afresh, the recorder cleared: nothing is thrown by the
  change), clears the nudge and shows CRANK FLIPPED in the prompt flag for `flipNoteS` (1.5
  s) of aiming while the crank is idle. A throw in the air plays on. Every consumer reads
  `forwardSign` at use: `swing.armAngle` and the swing, the arming at the bottom
  (`swingInput`), the settle scene's tip, the recorder's trace line (its `sign`), and
  `input.swingSteps` and the self-tests' `windup`/`flick`. The score sheet and the games
  list scroll with the raw crank and do not flip. The dial is the arm: back stays up the
  left whichever way the crank turns (HOW TO THROW teaches it that way). A flipped device's
  traces replay as thrown through `trace.replay`'s recorded sign (`test_crank.lua`); with
  `--current-sign` they would replay the other way round. The recorder keeps the sign a
  swing's first sample came in with (`recorder.sign`), and a flip drops its samples only
  while aiming: a throw in the air when the crank is flipped is still written at rest, with
  the sign it was thrown with (`crank-flip-flight`).
- **The nudge** (`throw.tune.nudgeTurns` 3, `nudgeTurnDeg` 60, `nudgeBottomDeg` 20;
  `crank.nudge*`): while the swing is idle (not the Playdate's turn, not with A or B
  held) the scene counts forward turns of the crank, from within 20 degrees of 6 o'clock
  to 60 or more forward, each starting at the bottom again. After three with no throw
  `hud.hint` shows `s.nudgeText` (`CRANK BACKWARD? MENU, PITCH: CRANK FLIPS IT`, the item's
  name from `throw.setMenuName`: PITCH, DRILL, MATCH) over the prompt flag, right edge at
  the screen's (y 140); `s.hintText` keeps it for self-tests. A wind-up hides it and drops
  the count to one short (one more forward turn shows it again: a player turning the wrong
  way also winds by accident, flicking backward through 6); a throw, a flip and another
  team's turn clear it. Numbers are guesses, not measured on players.
- **Readout** (the practice pitch's "Pitch: readout", debug only): `hud.readoutText(s.last)`,
  `back <peak>/<target centre> stop <stop>/<target centre> flick <deg/s> shake <0..1>`, then
  HELICOPTER, and the distance and kubbs down, or a drill's rest distance.
- **Telemetry**: the trace line's result is the swing's fields plus the plan and the launch
  (`writeTrace`, at rest; `core/trace`'s header): `level`, `projectile`, `drillId` (a drill
  run's), `tx`, `ty`, `px`, `py` (from the thrower's line), `plan` and `loft`, `powerLo`,
  `powerHi`, `releaseLo`, `releaseHi`, `planTilt` or `spin`, `launchSpeed`, `launchLoft`,
  `swivelOff` (degrees off the plan's swivel), `tumbleRate`, `tilt`, `legal`, `powerV`,
  `releaseV`, `steady`, the nerves' `sideDeg`, `lenShare`, `sideV`, `lenV`, `distance`, and a drill's `mode`, marker, landing, rest and
  thrower. `frames.jsonl` is unchanged.

## The timed throw

The one throw on every client (Jamie and Tyler, 2026-12-03 and 12-04: "it is time for us to
anchor on that and now figure out how to get to a single throwing mechanism"); the web's
`src/game/timed.js` and the iPhone's `TimedThrow.swift` are the reference, number for number.
On the Playdate (`device/timedcrank`, the scene's `throw.tune.gesture = "timed"`, the
default; `"clock"` keeps the crank as a clock below while the timed throw is tried):

- **Wind**: the crank turned back winds the arm, one crank degree an arm degree, up to
  `maxBack` (175); the arm stays where the crank leaves it. No arming at the bottom of the
  turn: the crank is read for its change, not its position.
- **Start**: a press of the D-pad (any direction), A or B once wound past `minBack` (20)
  starts the swing (Jamie, 2026-12-04, decision 6: "D-pad starts it": the right hand
  cranks, the left thumb starts and releases; A and B for a player who lets go of the crank
  first). Wound short of `minBack` the D-pad still moves the circle. It is one tune value,
  `timedcrank.tune.start` (`"button"`); `"forward"` (a forward turn of `startDeg`) and
  `"stop"` (the crank held still `stopS`) were built to try and are not chosen. A forward
  turn eases the arm off.
- **Release**: `timedcrank.sweepFor` reads the thrower at the start of the swing.
  Easy uses 240°/s, Standard and Hard use 400°/s. Drawing and judging the press
  use the same speed until release, whatever the crank does. A
  press of the D-pad, A or B releases it. While it sweeps those buttons do nothing else.
  Before the bottom of the turn is TOO EARLY, past 12 o'clock (`cap`, 180) TOO LATE: PRESS
  SOONER; both throw nothing and say so in the hint for `timedNoteS`.
- **The press's time**: the Playdate has no time stamp on a button, so a press is seen at
  the start of the frame after it; it is judged at the middle of that frame (`t - dt / 2`),
  unbiased and within half a frame (10 ms at 50 fps, 4.8° a frame on Easy, 8° otherwise). The web
  and the iPhone judge on the event's own time.
- **To the engine**: nothing new. At the release the throw is a clean full flick from the
  wound arm to where the sweep had reached (`timedcrank.flick`: `flickDps` 1300 in steps
  of at most 1/`hz` s), fed to `core/swing`, so `launch(s, s.swing.result)` is the clock's:
  full flick, smoothness 1, no helicopter from the hand. The trace recorder gets the flick's
  samples and the line says `gesture = "timed"`, so a trace replays as thrown, except a wind
  of 20 to 29 degrees: `core/swing` does not leave idle under its `startBackDeg` (30), so
  that trace keeps its `back` and `releaseAngle` in the result but `swing.replay` gives
  nothing. A replay that wants those belongs in kubb-engine's trace tools.
- **The bar** (`hud.bar`, in the clock's place): the arm from 12 o'clock forward at the top
  down through home to `maxBack` at the foot, at the right edge (`hud.tune.bar`). The power
  target is striped, the release target solid, both with end marks; the short wind is the
  dead zone's dots, overpowered the hatch; a white slit is the drive's knee. The knob is the
  arm: where the crank left it, then sweeping up. The last throw's wind and release are
  hollow notches. The prompt and the hint stand left of it.
- **Self-tests**: `input.swingSteps` gives a timed swing under the timed gesture
  (`input.timedSteps`: a press of A starts it, the release's frame time cut so the release is judged exactly where
  asked); a scenario about the clock itself sets `s.gesture = "clock"`.
- **HOW TO THROW** walks the timed throw since Kubb Engine 1.13.3 ("HOW TO THROW" below);
  until then it threw with the clock.

## The drive

Kubb Engine 0.16 (kubb-engine's docs/notes/throw.md "The drive", docs/CLIENTS.md "0.16 on
top"). The owner, after playing 0.12.1: "The baton here threw normal and far too soft. A
real player would throw hard at a tight group this close... We need a way to throw low and
hard into a group." and "When throwing at a close Kubb players do not even have the baton
flip. It comes out of the hand and powers into the group." The Playdate vendors the core
only and plans in `scenes/throw.lua`, so it does the ARC control itself:

- **The default** needs nothing: `plan.arcFor("baton", d)` is the lowered line, so a
  player who touches nothing throws at a kubb 1.5 m away a release of 6 (under the knee),
  launch loft -4.6 at 6.5 m/s, with no end over end turn (`plan.solve`'s drive turn), at 4
  m 13.6 (loft 4.9, 10.3 m/s), at 8 m 60 as before. From engine 0.18 the computer at
  club and pro throws the same line ("The computer's drive" below).
- **The floor** (`throw.arcFloor`, `plan.arcFloor` for the plan's question): the lowest
  release this throw can be planned at (a backswing of at most 140, `driveBackMaxDeg`, and
  a line the hand can make): 0 at 1 m, 0.3 at 1.5 m, 5 at 2 m, 9.3 at 3 m, 12.3 at 4 m, the
  knee (15) from about 6 m; a thrown kubb's is the knee. On 0.16 it was dear (a
  bisection of carries); 0.18 made it cheap for a repeat (below, "The floor on 0.18":
  `plan.arcFloor` 11.54 ms on the device at 1.5 m, 6.69 at 3 m), and core 1.0 for any
  stance and circle (below, "The floor on 1.0": on the device, build 17, `plan.arcFloor`
  3.53 ms at 1.5 m and 3.15 at 3 m; a kept drive raised to a new floor 34 to 77 ms). The scene still works it out only
  when B + down steps ARC (`throw.arcFloor`; up never needs it), keeps it in `s.floorKey`
  with what it was worked out for (stance, circle, aim height, projectile, meter) and never
  per frame: with B held the circle and the stance cannot move, so a held slide down works
  it out once. `throw.knownFloor` reads it without solving (the ARC words).
- **A drive kept under a new floor: one solve per settled change.** `plan.solve` raises
  a kept release under the floor by working the new floor out on every solve. The rule
  (`aimInput`'s guard, `throw.keptDrive`): while the circle or the stance moves (the d-pad,
  A + d-pad: the only inputs that change the plan frame after frame) a drive kept by B is
  not solved at all; the frame the movement stops solves it once. Meanwhile the clock keeps
  the last good plan's targets and the arc is drawn greyed (`s.planStale`), so it never
  passes for the throw from where the player now stands. Every other change solves once
  when it happens: a snap (`throw.aimAt`), the circle retargeting at rest after a kubb
  falls, a switch of projectile, RESET, a launch with a dirty plan. The crank changes no
  plan. A new throw of a match (`throw.prepare`, so also the computer's turn ending) starts
  the arc afresh, so no release is kept under a floor across throws. The `drive-solves`
  self-test counts the scene's solves frame by frame through all of these. Codex on #163
  found the walk missing from the first version of this guard. The guard and
  `s.planStale` stay on core 1.0 ("The floor on 1.0"): they can go when a solve raised to a
  new floor fits an aim frame with room on the device, leaving the half-rate skip of "The
  aim at a short throw".
- **The floor on 0.18** (measured 2026-11-22, desktop Lua 5.4, the scene's own question:
  the person's meter, a kubb's aim height). 0.18.0's `plan.solve` finds the floor by
  Illinois steps and keeps the last one, so a plan whose release alone changed, and
  `plan.arcFloor` at a still stance and circle, cost what a default plan does: 0.016 to
  0.03 ms at 1.5 to 5 m (0.06 to 0.60 on 0.16). A stance or circle it has not seen still
  costs the old price, because the search first carries the line from the release floor
  (6 o'clock), which at these distances runs straight at the aim within rounding, and the
  carry of a line no speed reaches runs 3000 steps before it says so (about 0.45 ms of the
  0.5). A kept drive raised to a new floor, frame after frame as the circle or the stance
  moves: 0.42 to 0.52 ms a solve on 0.18 against 0.08 to 0.43 on 0.16 (1.5 to 4 m; 0.16's
  bisection started from the kept release and was cheaper from 2 m out), against 0.02 for a
  default plan. By the ratio above (about 280 times) that is about 120 to 150 ms on the
  device a frame, four frames of the 30 fps budget (33 ms), so the guard stays and the
  scene keeps its own floor cache (`s.floorKey`): without it, holding B after moving the
  circle would work the floor out at once (the same 150 ms) where today nothing is worked
  out until B + down steps ARC. The one solve the guard makes when the movement stops costs
  about 150 ms on the device on 0.18 (about 25 to 35 ms on 0.16 from 2 to 4 m): one still
  frame, as B + down's first floor always was. What the engine could do is in
  `docs/notes/performance.md` "Engine 0.18". (Measured on the device afterwards, build 16:
  a repeat floor 7 to 16 ms, not 150; the new-floor case was not in the check.)
- **The floor on 1.0** (measured 2026-11-22, desktop Lua 5.4, the same question; the
  table is `docs/notes/performance.md` "Engine 1.0"). Core 1.0 tests a line's drag-free
  speed before any carry, so the line at the hand's geometric limit costs nothing: a
  default plan and `plan.arcFloor` 0.005 to 0.008 ms at 1.5 to 5 m (0.016 to 0.028 on
  0.18), and a kept drive raised to a new floor 0.04 to 0.10 ms (0.24 to 0.52 on 0.18),
  its slowest solve about 0.15. On the device, by the factors the build 16 check gives
  (about 280 and 430 times), the new-floor solve is 11 to 42 ms and up to about 65 at
  worst, against a 20 ms aim frame: the guard stays, and so does the floor cache, which
  now saves a default plan's 2 to 3 ms and costs nothing. The perf check gained the
  new-floor case ("a kept drive raised to a new floor", the stance walking and the circle
  moving at 1.5 and 3 m); on the device (build 17) it is 34 ms at 1.5 m and 77 at 3 m, so
  the guard stays (`docs/notes/performance.md` "Engine 1.0").
- **B + up/down** (`throw.stepArc`, the session's `stepArc` with the Playdate's tick): `f =
  throw.arcFloor(s)`, then `max(f, plan.clampRelease(max(s.sol.release, f) + ticks *
  arcTickDeg, projectile))`. It steps from the release as planned (the default, or a kept
  release that `plan.solve` raised to the floor), so a tap at the floor and back moves the
  throw at once. `throw.setArc` (self-tests) clamps by projectile and leaves the floor to
  `plan.solve`.
- **The control** (B held, `hud.arcChip` and `hud.hint`): the plan's launch angle in the
  result flag's place, `ARC 22°`, or under the knee `DRIVE -5°` white on black (DRIVE is the
  web's word), widening to the left for `DRIVE -15°`; and in the hint over the prompt what
  a lower arc does (`throw.ARC_WORDS`, `throw.arcWords`): DOWN: LOWER AND HARDER from the
  knee up, DRIVE: LOW, HARD, NO FLIP under it, NO LOWER FROM HERE at the floor, and for a
  drilled kubb DOWN: LOWER, IT RUNS ON and A KUBB GOES NO LOWER. The nudge's hint waits
  while B is held. The clock marks the knee with a notch across the ring at half past 5
  (black with a white slit: it reads on the bare ring and on a target's rim), part of the
  cached face (`hud.tune.clock.kneeDeg`). The chip is a plate keyed on the rounded angle
  and DRIVE; the hint on its text.
- **HOW TO THROW**: the plan step's after lines get the Playdate's third, `THE LOWEST ARCS
  ARE THE DRIVE: LOW AND HARD.` (it said `UNDER HALF PAST 5` on the clock) (`render.howto.driveLine`; the engine's `howto.STEPS` are
  vendored).
- **Drawing it**: the aim arc was already the plain parabola from the hand to the face
  (`arcLaunch`: `vz = (z1 - h + g T^2 / 2) / T`), so a drive's leaves the hand going down
  (`vz < 0` at the floor: hand 0.50 m, face 0.15 m at 1.5 m) and the plan view fits it as
  any arc. At release the baton leaves the short throw's hand tipped forward
  (`handTip`, 0.30 rad at 1.5 m) and, with no turn, arrives near upright: the `drive`
  self-test's thrown drive keeps its axis at 0.95 up or more until it touches the kubb.
- **The crank** is unchanged: the drive is a longer backswing. The default at 3 to 4 m
  asks for 128 to 131 (its power band about 122 to 136 on the meter), the floor for 140
  (134 to 147); the clock's hatch starts at 150 (`overDeg`, 11 o'clock), so every drive's
  band sits under it. Replayed on the desktop (kubb-engine's `tests/fixtures/traces/`, the
  swings of 2026-11-13 to 15 that today's swing reads as throws: 33; 23 of them recorded
  with their plan's bars), the recorded backswings have a median of 129 and 22 of 33 went
  to 120 or more, 18 of those 22 with a full flick: the crank reaches a drive's band
  comfortably. The 23 planned swings, their misses about their own plan's centre moved
  onto the plan at the drive positions' group 2 (kubb-engine's
  `tests/fixtures/drive/positions.lua`) with the nerves on: from 1.42 m 1.30 kubbs a baton
  and 14 of 23 felling two or more on 0.16's default (loft -2.9, 5.7 m/s) against 1.17 and
  12 on 0.15's (loft 5.0, 4.4 m/s); from 3.0 m 1.09 and 11 against 0.83 and 8; inside both
  bars 9 of 23 on either (the bars go by distance, not by the arc).
- **A thrown kubb** is planned on narrower bars (`kubbPower`, `kubbRelease` 1, were 1.35):
  nothing to build. The same 23 swings onto a drill at the basket's spot (one tap of spin,
  20 ground seeds a swing): within 0.3 m of the spot 46% on 0.15's bars and 31% on 0.16's,
  landed dead 58% and 46%, median rest 40 and 51 cm; the 9 recorded drill swings alone 44%
  and 39%, dead 58% and 42%.

## The computer's drive

Kubb Engine 0.18 (kubb-engine's docs/VERSIONING.md 0.18.0, docs/CLIENTS.md "0.18 on top").
Nothing to build: the Playdate plans its throws with `autothrow.choose` (`scenes/match`,
the frame its aim is shown), and the core now does three things a player notices:

- **It drives at club and pro.** Every baton but the king shot is planned on the person's
  default line (`plan.arcFor` by the distance: a drive close in, the line before from 8 m),
  where it threw the line before (`plan.sharedArcFor`). Beginner keeps its arc.
  From an advantage line at a group 1.7 m away its baton leaves at about -3 to -5 degrees,
  7 m/s, upright, with no end over end turn (the `cpu-drive` self-test: release 6.6, a
  launch loft of -3.3 at 7.3 m/s, a turn of 1.2 rad/s from its nerves, its axis 0.87 up or
  more until it touched; 1 down). In
  headless matches on the Playdate's core at club, 92 of 585 batons were planned under the
  knee (82 of 443 at pro), none on 0.16.
- **Its king shot** is thrown on the line before, its swing's mistakes and nerves times
  `autothrow.tune.kingScale` (beginner 1.4, club 1.6, pro 1.3), set in the engine's Gym.
- **The baton's blow on a face** is a little harder (about 4% faster, 6% more turn), for
  everyone's batons; the Playdate's physics step costs the same.

What the scene had to check, and found nothing to change: the Playdate's aim shows its
stance, its circle and its bars on the clock (`dialState` reads `s.cpuPlan`, so a release
band under the knee sits under the notch at half past 5); its arm plays on the clock to
the plan's release (`cpuSwing`, any release angle); the flight is the physics' own; no
aim arc or ARC chip is drawn while the Playdate throws (`s.watching`), and `throw.isDrive`,
`stepArc` and the floor read the person's plan only. The core's computer players in teams
(0.17) need nothing: the Playdate's lineup entries never say `cpu`, so the kubbs do not go
round the team (`core/order` `rotateInk`) and the TEAMS screen, the hand-off and the
thrower change are as before.

Its planning cost, `autothrow.choose` in desktop Lua (median of 200, ms; the perf check's
eight-kubb position, then the same eight from an advantage line 1.7 to 2.8 m away):

| position | 0.16 club | 0.18 club | 0.16 pro | 0.18 pro |
|---|---|---|---|---|
| eight field kubbs standing, from the baseline (no drive) | 0.048 | 0.048 | 0.113 | 0.116 |
| the eight from an advantage line (0.18 drives) | 0.035 to 0.041 | 0.057 to 0.080 | 0.114 to 0.116 | 0.137 to 0.150 |

By the perf check's own ratio for `autothrow.choose` (52 ms on the device for 0.113 in
desktop Lua at pro, 17 for 0.048 at club: about 360 to 460 times) a close drive's choose
is about 20 to 30 ms on the device at club (was about 15) and 63 to 69 ms at pro (was about
53); the choose frame was 89 ms at pro on 0.13 with a 52 ms choose, so a pro drive's is
near 105 ms. It is one still frame while the aim shows for `cpuThink` (0.9 s), where the
soak's line is 100 ms. Measured on the device (build 16, core 0.18;
`docs/notes/performance.md` "Engine 0.18"): at the check's eight field kubbs from the
baseline (no drive) the pro's choose is 49.9 ms and its choose frame 89.8, its slowest
frame 124.4; a close drive's choose is not in the check yet.

## HOW TO PLAY

The rules of Kubb on six cards for someone who has never played (Jamie, 2026-11-15:
"short cards"), written the way a friend explains it on the lawn: plain words, real Kubb
talk, Rules V4.0 as the game plays them. `core/howtoplay.lua` (`tw.howtoplay`, pure,
`test_howtoplay.lua`) holds the cards (`CARDS`: `id`, `title`, `text` paragraphs and what
the little pitch shows: pieces, a throw's arrow, an advantage line) and the paging
(`press`: A and right on, B and left back; B on the first card leaves, A on the last goes
to HOW TO THROW, B on the last is done). `render/howtoplay.lua` draws a card in the
hand-off card's look (white on black, the title in display 32, or 16 when too wide, the
words in the label font wrapped to the column, the pitch from above on the right with
THEM at the top and YOU at the bottom, the page count bottom right) into one 400 x 240
image, and raises an error when the words run past `textBottom`: the `howto-play`
self-test draws every card. `scenes/howtoplay.lua` keeps each card's image once made.

1. THE PITCH: two teams, five kubbs on each baseline, the king in the middle; knock down
   all their kubbs, then the king. 2. BATONS: six a turn, underarm, end over end; a
   helicopter does not count; the 2-4-6 opening. 3. THROW THEM BACK IN: the kubbs you knock
   down come back into your half as field kubbs, stood up where they land; out once is
   thrown again, out twice and you pick the spot. 4. FIELD KUBBS FIRST: a base kubb hit too
   soon is stood back up; field kubbs left standing let the other team step up to the one
   nearest the middle. 5. THE KING LAST: from your baseline once all their kubbs are down;
   too early and you lose, or if a kubb thrown in knocks him over. 6. THE SCORE SHEET: every game
   in Planet Kubb Notation, under the title's System Menu "Games"; A: HOW TO THROW.

## HOW TO THROW

The walkthrough of the timed throw (Jamie, 2026-11-14, of the first one: "an interactive
thing that walks the player through the different steps and meaning of the crank for the
throw"; written for the clock throw 2026-11-15, and for the timed throw in 1.13.3). It runs
over the practice pitch, so every step is the real thing: the real crank and bar, the real
circle, walk and plan, and real throws at the far base kubbs (recorded like any practice
throw). Pure part `core/howto.lua` (`tw.howto`, `test_howto.lua`); panel `render/howto.lua`;
glue in `scenes/throw.lua` (`throw.showHowTo`, `throw.stopHowTo`, `throw.howtoFrame`).

- **Steps** (`howto.STEPS`, DESIGN 4's order): 1 the crank is your arm (wind it back
  `howto.tune.windDeg`, 30 degrees, or more); 2 wind, press, press (any throw); 3 how far
  back is how far (a throw with the power ON, or `tries` throws); 4 when you press is the
  arc (the release ON, or `tries`); 5 the d-pad moves the circle (`circleMove` m from where
  it was when the step began); 6 hold A to walk (`walkMove` m); 7 hold B to plan (the arc
  moved and a tilt or spin set); 8 that is the throw. Each step says what to do; once it is
  done it shows the result. The guide shares `device/feedback` with the HUD
  (`POWER ON  ON TIME  STEADY`). It explains that early flies low and late
  flies high. A advances. A quick tap of B (let go within `throw.tune.howtoTap`, 0.3
  s, no d-pad while it was down, and not a press the throw took to start or release a
  swing) skips a step; the last step ends on A or a tap.
- **The panel** (`render.howto.tune`): a black band under the rail (y 14, 64 px: it ends
  above the far base kubbs of the first-person aim), the title in the display font and
  the footer (`TAP B: SKIP`, `A: NEXT`, `A: PLAY`) on its first row, up to three lines in
  the label font; only the title strip while B holds the camera out over the shoulder
  (the plan view's target half starts at y 24). Shown while aiming only (a throw in the
  air is the throw's). One image, redrawn only when `h.rev` changes.
- **The scene** sees the walkthrough's world once a frame (`s.howtoObs`, reused): how far
  the arm is wound (`back`, while the timed throw winds), a throw come back to aiming (`s.throws` against `s.howtoThrows`) with its
  verdicts (`s.vPower`, `s.vRelease`, `s.vSteady`), the circle, the stance, the planned
  release, tilt and spin, A pressed and B's tap. `throw.showHowTo` turns a drilling pitch
  back to batons and starts the plan fresh.
- **Where it lives**: the last card of HOW TO PLAY, the drills menu's last item (below:
  A on that card opens the practice pitch with it on, main.lua `"howto"`), and the
  practice pitch's System Menu "Pitch: how to" (chosen while it runs, it ends it). The
  drills menu starts on HOW TO PLAY until HOW TO THROW has been seen: main.lua's `throw.howtoDone` writes the datastore "howto"
  as `{ seen = 2 }` when it ends (finished, skipped through or stopped; not in self-tests;
  0.2.0's walkthrough wrote `seen = true`, so a player who saw that one sees this one).
- Self-test `howto` (above): every step with scripted input fed as the step comes up (the
  crank wound back 60 degrees and eased off again before A; the throws on the plan's clean
  wind and press as it then is, ON ON STEADY), the plan step with B held
  and the camera out, A on the last step, then a second run skipped through with eight
  taps of B; it also checks every line fits the panel in the label font.

## The aim arc

Jamie and Tyler (2026-11-14): "the player should visually see the arc of the baton throw
... like a game of billiards on a computer". While a player aims a baton or a drilled kubb
(not the Playdate's throw), `throw.drawFrame` draws the plan's clean throw over the world
(`drawArc`, outside its caches, no tables): from where the player stands, at the plan's
loft and speed (`arcLaunch`, `s.sol`), onto the target circle (a drill's, 2026-11-15, down
to where the kubb lands short of its circle: `drill.solveAt`'s flight time `sol.T` and
landing `sol.land`, its centre at `drill.tune.landZ`; since 2026-11-16 that is short by the drill's mean run on,
`drill.slideFor`, so the arc ends where it lands and the circle is where it most likely
ends; the circle and the dotted line stay); drawn as the plain parabola from the hand to
that landing in the flight's time, which is within 2 to 4 cm of the flight with the air's
drag (`arcLaunch`); a baton's on a standing kubb or the king (since 2026-11-16) ends at
that piece's near face (`s.aimFace`, set by `replan`) at the plan's aim height
(`sol.aimZ`, "Aimed through the piece"), where the clean throw meets it; dashed (`arcPoints` 24,
every other gap drawn, the first `arcSkip` left out, `arcWidth` 2 px). It shows the plan,
not the throw: the backswing, the flick and where the crank stops still decide it (and the
wind will not show in it).

In first person the arc is nearly edge-on (a line up the middle of the screen through the
circle); the plan view below shows it as an arc. `arc = false` turns the arc off.

On a short baton the arc starts at the plan's hand, not the feet (`arcOrigin`, "The short
throw"). A drive's leaves that hand going down and ends on the kubb's face ("The drive").

## The short throw

Since Kubb Engine 0.8 (vendored 2026-11-20 at v0.8.1, v0.8.2 since) a baton at a target nearer than
`flight.tune.nearM` (2 m) is planned as a firm bowl from a low hand: `plan.solve` gives
`handZ` (lower than `handHeight`), `handFwd` (ahead of the feet) and `handTip` (the baton
tipped toward the target) from `flight.handAt` of the planned distance, and a flatter
release (`loftShare`). Jamie (2026-11-20): a kubb a step away is hit low and hard, usually
into a cluster, and overpowering it misses; `plan.launch` heaves an overpowered short bowl
up (`flight.tune.nearOverLoft`). From 2 m out the hand is the feet at `handHeight`,
exactly as before, so every longer throw, the computer's throws (it never stands nearer
than 2 m) and the drills are unchanged.

The crank does not change: the wind-up and the stop are measured as always
(`core/swing`) and read against the plan (`plan.launch`). What the game adds is the
launch: `fire` passes the plan's hand to `flight.launch` and `world.launchBaton` (the
player's throw from `launch`, the computer's from `a.plan`), and the aim arc starts
there. Before this the game launched every baton from the feet, so a crank throw at a kubb
a step away came down on its top and left it standing (the perfbench's "cluster 1m"
toppled none on 0.5.1). `tests/lua/test_shortthrow.lua` feeds crank samples through
`core/swing` and `plan.launch` at 0.5 to 1.5 m (the clean swing topples a kubb square and
one turned 45 degrees; three power bands long misses; from 2 m the hand is the feet), and
the self-tests `short-throw` and `short-over` throw the real scene at a kubb 1 m away.

**The aim at a short throw.** A short baton's plan is the costly one: on the device
`plan.solve` at 1 m took about 25 ms on engine 0.8.1 (2.3 ms on 0.5.1), most of it the
aim height's bisection, each step a `speedForCarry`. The scene solves the plan only on a
frame where something it reads changed (`s.planDirty`: the circle, the stance, the plan's
release, spin or level), and while the d-pad moves the circle within
`throw.tune.halfRateM` of the stance it solves at most every other frame (`s.planSkipped`):
2 m (`flight.tune.nearM`) until game 1.2.0, 9 m (the whole pitch) since, for engine 1.5's
square plan (docs/notes/performance.md "Engine 1.5"). The arc and the clock's power target may then trail the
circle by one frame; the frame the circle is let go solves it, and `launch` solves a
dirty plan before it throws, so a throw always uses the plan for its final aim. The
perfbench's "aim d-pad" row drives the scene with the d-pad held and reports both rates.

## The square arrival (engine 1.5.0)

From Kubb Engine 1.5.0 (game 1.2.0, build 20) a baton planned from `flight.tune.nearM`
(2 m) out by a thrower with the square arrival on leaves the hand leaning with the release
and is turned so it arrives level and end on (kubb-engine docs/notes/throw.md "The square
arrival"; `plan.squareFor`). On for a person's EASY, STANDARD and HARD meters and the club
and pro computers; off for the Beginner computer, whose batons
leave upright as on 1.4. Nothing about the crank changes: the wind-up and the stop are read
as before, and the stop now also sets the lean (`plan.releaseTip`: upright at 6 o'clock,
flat at 4 o'clock and past it), so a late or early release shows up in how the baton
arrives.

What the game had to change: it launches batons itself (`fire`), and until 1.5 it took the
lean from the plan's hand (`sol.handTip`, a short throw's bowl, else upright). On the 1.5
core that launched a square plan's baton upright, and it arrived mid-turn: a clean crank
throw on STANDARD 35 degrees off level at 5 m and 54 at 8 m (desktop, the core's own
physics; with the lean 0 to 2). So:

- `device/batonhand` chooses the hand: the plan's height and step ahead, and the launch's
  lean (`L.tip`) when it has one, as the engine's `throw.fire` and `autothrow.launch` do.
  `fire` uses it for `flight.launch` and `world.launchBaton`.
- `autoFire` copies the computer's lean (`a.tip`, from `autothrow.choose` and
  `togo.cpuThrow`) into the reused launch every throw, and clears it for a drilled kubb.
- The perfbench's clean baton keeps `L.tip` in the action it builds, so its throws are the
  person's.

The aim arc is the plan's centre line (`sol.aimZ` in `sol.flightT`). The square plan
lowers the aim (its leading end meets a kubb 0.7 up its face) and solves the line to where
that end, not the centre, meets the face: 0.185 m short of the target, while `sol.dist`
stays the target's distance. So for a square plan `replan` keeps the solved launch's own
carry to the aim height (`s.arcR`, `flight.carry` once a solve) and `arcLaunch` draws to it
(Codex on #174); the arc then ends where the centre is as the baton meets the piece. The lean is the
baton's attitude about its centre and does not move the centre's line. The flight is drawn
from the physics' poses, so the baton is seen leaning as it goes.

`tests/lua/test_square.lua` holds it: the switch per meter and level, `batonhand`, a clean
crank throw on STANDARD at 5, 6 and 8 m arriving within 6 degrees of level (and over 23
off without the lean), EASY and HARD at 6 m, and the
computer's lean at each level. It also pins the 1.5 core's real pieces off
(docs/notes/performance.md "Engine 1.5").

## The aim camera

Jamie (2026-11-15, after play-testing the over-the-shoulder crane): "when throwing a baton
we should return to the first person view ... when we hold down B to adjust loft we should
move the camera to that over the shoulder view to see the loft and when B is released come
back to the first person view. Do this for drilling as well", and "Having the camera zoom
out to see more of the pitch". The same for batons and drilled kubbs (`aimCamera` in
`scenes/throw.lua`; the math in `core/camera.lua`, tested in `test_camera.lua`):

- **First person** (the default, `camera.aim` into `s.aimCam`): DESIGN 3's crane straight
  behind the thrower (`camera.tune.aim.side` 0, `back` 3 m, `height` 3.4 m), looking along
  the swivel (the plan's: at the circle), the long lens of the framing rule (the farthest
  live target at least `minTargetPx` tall, `fMin`..`fMax`). It looks `circleBeyond` (1.5 m)
  past the target circle (`camera.lookDistAt`, between `lookMin` and `lookDist`), so the
  circle stays on screen wherever the d-pad puts it. A target close in front (an advantage
  line near the middle: at the long lens it fell under the screen, Codex on #96) is lifted by
  `camera.fitNear`: the circle's near edge stays above `fitBottom` (200), first by raising the
  principal row (to `fitCyMin`), then by widening the lens (to `fitFMin`). The Playdate's aims
  with no circle shown look as before (`lookDistFor` its targets, or `lookDist`).
- **The plan view** (B held, `camera.shoulder` into `s.shCam`, `camera.tune.shoulder`): a
  crane `side` (2.6 m) to the thrower's right, `back` (3.6 m) behind along the aim, `height`
  (3.4 m), turned to the middle of the target half (`lookY` 6 m out, x = 0). Its lens and
  principal point are solved in closed form (a lens shift: verticals stay vertical) so the
  target half (the far baseline `farX` either side, the centerline `nearX`, `pad` beyond,
  the far corners also at `cornerZ`), the planned arc and the circle fill the box
  `left`..`right`, `top`..`bottom` (12..388, 24..200): the longest lens that fits, within
  `fMin`..`fMax` (300..880; it comes out about 340 to 770, far base kubbs 4 to 9 px tall). The
  arc's first quarter (before `throw.tune.arcFitFrom`) is kept inside the sides only: it
  may rise in from the lower edge (`shoulderFit`, scratch arrays, no tables).
- **The swing** (`throw.update`): `s.camMix` goes from 0 (first person) to 1 (the plan
  view) while B is held and back when it is let go, over `shoulder.time` (0.4 s), eased
  (`camera.smooth`); `camera.blend` mixes the two (position, look point and principal point
  straight, the lens in log space). A tap of the arc re-fits the plan view, eased in with
  the time constant `shoulder.refit` (0.15 s; within half a pixel it takes the fit, so the
  camera stops: about 0.45 s), not a jump. The crank throws only with B up, so a throw
  normally starts in first person; one thrown before the swing back has finished starts
  from the camera as it is (the follow camera blends its principal point too). `fire` and
  `throw.prepare` put the mix back to 0. While the camera moves every aim frame redraws the
  world (the frame cache keys on the camera): `camera-swing` counts about 48 graphics calls
  an aim frame with the camera still and about 168 while it moves on batons (a flight frame's
  number), only during the 0.4 s swings and the refit after a tap (`drawcalls`' aim mean,
  no B held, is unchanged: 54.7 before, 54.8 after). With a drill's arc drawn too the
  `camera-swing` means are about 54 still and 173 moving.
- Self-tests: `aim-arc` (first person: the circle on screen and the far base kubb 12 px or
  more; the plan view: the circle on screen and the arc in its box, for targets across the
  half, every release, three stances; then the same for drill circles across the d-pad's
  area), `camera-swing` (first person, half way out, the plan
  view, a tap's re-fit, half way back, first person again, exactly the first frame's
  camera; then a drill's).

## Wind

Jamie and Tyler (2026-11-14): "optional in a game to turn on wind ... some indicator in the
game that would indicate where the wind is blowing, and wind would affect the baton throws
and kubb throws ... while they're in the air". The match options' WIND row (off, light,
strong; `opts.wind`, kept by the save, a resume and a rematch).

- **The air** (`core/wind`, pure, `test_wind.lua`): `wind.levels` light 2.5 and strong 6
  m/s. Each turn rolls a direction and a speed (`wind.turn`: the level's mean times
  `turnLow` to `turnHigh`); each throw is a gust of it (`wind.gust`: speed +-`gust`,
  direction +-`gustDeg`), so no two throws meet quite the same air. The match scene
  (`s.windLevel`, `s.windRng` from `opts.windSeed`, the seed or the clock) turns it into
  the thrower's view frame (`wind.vector`; Team B's is turned like the pitch) and hands it
  to the throw scene (`throw.setWind(s, wx, wy, text)`); practice has none.
- **The push** (`core/world`): `world.new{ windX, windY }`. The wind is the air the
  thrown piece's drag acts in ("Physics", the air's drag): `k |r| r` with `r` = wind - v,
  so a zero wind is still air. Over an 8 m baton at 30 degrees (aimed through still air):
  a light cross wind carries it 0.13 m, a strong one 0.35, a strong head wind costs 0.76 m
  and a tail wind adds 0.38; a lobbed kubb (more drag for its weight) 0.20, 0.55, 1.15 and
  0.62. (Before 2026-11-16 the wind pushed with its drag less a still-air drag the game did
  not have, baton k 0.015 and kubb 0.0086: 0.16, 0.44, 0.97, 0.54 for the baton.)
- **The indicator** (`hud.wind`): an arrow across the minimap's middle the way the wind
  blows in the thrower's view, longer the stronger, and `WIND n M/S` on a label above the
  minimap, while aiming and in flight. The aim arc does not show the wind: judging it is
  the player's.
- The Playdate's own throws do not allow for the wind yet. Self-test `match-wind` (a
  strong-wind match: the label, the speed, Team B's turn).

## Input provider

Scenes never read `playdate.buttonIsPressed`/`getCrankChange` directly; they read an input
provider (`source/input.lua`, `tw.input`): `p:advance()` once per frame, then
`p:held(name)`, `p:pressed(name)` (names `left right up down a b`), `p:crank()` (raw
degrees this frame, `getCrankChange` sign: negative = anti-clockwise), `p:crankPos()`
(`getCrankPosition`: 0 = up, 180 = the bottom of the turn), `p:docked()`,
`p:dt()`. `input.device()` wraps the hardware (dt measured, capped at 0.1 s);
`input.scripted(steps, dt)` plays a step list (`n`, `hold`, `press`, `crank`, `cranks`,
`docked`) at a fixed 1/50 s, with the crank starting at the bottom (or `startPos`).
The wind-up starts only when the crank crosses the bottom of the turn going back
(`swing.armAngle`, `swing.crossedBack`); the throw scene feeds the swing nothing before that.
`input.swingSteps(back, release, opts)` builds a scripted swing (self-tests, the
autobench): wound `back` degrees behind the bottom, a full flick that stops exactly
`release` degrees past it (`opts`: `frames`, `pause`, `peak`, `lead`, `shaky` for a
stuttered flick); the crank sign is applied for you.

## Tunables

Every number that is a guess lives in one table per module, with a comment:

- `tw.camera.tune` (`source/core/camera.lua`): aim crane (first person), lens range,
  framing rule, how far past the circle it looks (`circleBeyond`), the plan view
  (`shoulder`: crane, fit box, lens range, swing and refit times; "The aim camera"),
  impact camera, follow margins and mid-flight zoom; `tw.camera.minimap` for the minimap.
- `tw.swing.tune` (`source/core/swing.lua`): crank sign (`forwardSign`, the one constant
  to flip if forward feels backwards on hardware; a player flips it per device with
  "crank", "Crank direction" above), the dead zone (`startBackDeg`), the
  backswing cap, the flick's start and stop speeds (`swingStartDps`, `releaseStopDps`,
  `speedWindow`), the sky ball (`skyDeg`), the cooldown, the flick's power
  (`fullFlickDps`, `minFlickFrac`), the pull and the shake (`roughFull`).
- `tw.plan.tune` (`source/core/throwplan.lua`): the power scale (`reachZeroDeg`, the
  anchors: 9 o'clock 4 m, 10 o'clock 8 m), the loft scale (5 o'clock 12 degrees, 3 o'clock
  32), the default arcs by target (`arc`), `arcStepDeg`, the release's range, `tiltStepDeg`
  and `tiltMaxDeg`, `spinSteps` and `spinPerStep`, the sky ball's extra, the helicopter
  limit, the shake's tilt and pull, overpower, STEADY, the baton's tumble (`tumbleTurns`,
  `armR`, `wristShare`, `tumbleMin`: "The baton's tumble"), the height a clean baton's
  centre goes through a standing piece (`aimHeightShare` 0.5: "Aimed through the piece");
  `tw.plan.levels` (beginner, club, pro: the targets' half widths, the error inside a
  target, the shake and overpower costs, the nerves and `tumbleSd`; `plan.LEVELS` in menu
  order).
- `tw.flight.tune` (`source/core/flight.lua`): gravity, hand height, loft range (5 to 55) and step,
  baton size, wobble. (`boostBelowDeg` and `flight.loftBoost`, the old player's low throw,
  were removed 2026-11-15, as were `swing.tune`'s launch and tumble ranges: the plan's
  scales set the speed, `plan.tumbleFor` the tumble.)
- `tw.scenes.throw.tune` (`source/scenes/throw.lua`): refresh rate, walk speed, how far
  back the player may step, the circle's snap radius (`snapRadius`, `throw.aimAt` only) and how near a live target
  a circle moved by hand must be to stay put (`keepNear`), where the clock shows
  overpowered (`overDeg`), the Playdate's arm on the clock (`cpuSwingTime`,
  `cpuBackShare`), rest hold, practice
  surface, the flight's pacing (`flightRate`, `framePeriod`, `tailPeriod`, `minBudget`;
  `physicsBudget` only for scripted input; see "Playback") and how far ahead the physics
  may record, impact-camera
  slew and baton framing radius, the instant
  rest hold, the drilled kubbs kept on the practice pitch (`drillKeep`), the target
  circle (`markerRadius`, `markerSegments`), the aim arc ("The aim arc") and HOW TO
  THROW's tap of B (`howtoTap`).
- `tw.howto.tune` (`source/core/howto.lua`) and `tw.render.howto.tune`: HOW TO THROW's
  pass thresholds (crank at the bottom, tries, how far the circle and the walk must move)
  and its panel ("HOW TO THROW"). `tw.render.howtoplay.tune`: HOW TO PLAY's card layout
  (title, rule, the words' column and bottom, the little pitch).
- `tw.drill.tune` (`source/core/drill.lua`): every drilling mapping (docs/notes/drills.md
  "Drilling").
- `tw.outcome.tune` (`source/core/outcome.lua`): when a body counts as standing, moved or
  turned, and how high a tossed kubb must rest to be on another.
- `tw.autothrow.tune` (`source/core/autothrow.lua`): the computer thrower's level, aim, basket,
  the spot beside the group (`spot*`), the baton's lane (`lane*`), a drill's steadier swing
  (`drillScale`) and the synthetic swing's mistakes. How far off a throw goes with its
  range is the shared nerves (`tw.plan.tune` "Nerves", `plan.levels` `nervesDeg`,
  `nervesLen`).
- `tw.world.tune` (`source/core/world.lua`): step, solver passes, slop and push, contact
  margin, bounce threshold and passes, wood-on-wood friction and bounce (`pairMu`, `pairE`:
  every pair of pieces), sleep and wake
  thresholds, topple angle, out margin, maximum throw time, stake height (0.15 m: a real stake, 6 inches out of the ground).
  `tw.world.surfaces`: one parameter set per ground (grass, sand, snow, Techno's grid,
  the Court's foam and Mars's regolith; no ice; the Playdate plays grass alone): friction, bounce, dig, rolling resistance, and the ground's `texture`
  (Physics, "The ground's texture"). `world.SURFACES` lists the playable ones in order.
- `tw.collide.tune` (`source/core/collide.lua`): `batonRound`, how rounded a box's edges are
  to a baton ("Physics", "Baton hits"). `world.tune.batonTurnHold`: how the ground holds a
  baton's spin.
- `tw.bench` (`source/core/bench.lua`): the benchmark scenario (pieces, throw, seconds,
  and `bench.debris`, the lying batons and kubbs of a full turn).
- `tw.debris.tune` (`source/core/debris.lua`): `matchEps`, how close the engine's pose of a
  piece (a lying tossed kubb, a standing kubb, the king) must stay to the one recorded at
  rest for that exact pose to be used.
- `tw.match.tune` (`source/core/match.lua`): `settleDeg` and `settleGap`, how tilted (0.5
  degrees) or how far off the ground (2 mm) a carried standing piece must be for
  `match.settleStanding` to run it to rest.
- `tw.render.world.tune` and `tw.render.hud.tune`: shadow direction (also the light that
  shades the faces), the tones (`awayBelow`; a piece is never grey and keeps its look
  standing, falling or lying, with outline and detail sized by its length at its
  distance), outline and grain sizes, the ground (`lineWidth`, `dash`/`dashGap`,
  `advDash`, `roughPattern`, `rough`, `outsideFrom`, `roughFar`), stakes (`stakeHeight`,
  `stakeThick` at their true size, `stakeMinPx` the thinnest; no shadow), the baton's
  bands, the king's drawing (`kingCrown`, `kingCollar`, `kingCollarTop`, `kingRing`,
  `kingDiamond`, `kingDetailFrom`: drawing only, the physics king stays a plain box; the
  `king` scenario shows it), (the kubb set's `set`, `setFrom`, `setDetailFrom` and
  `render.world.sets` went on 2026-11-20: docs/notes/match.md "Kubb sets"), HUD fonts (`labelFont`, `displayFont`) and every HUD box
  (`rail`, `prompt`, `clock`, `verdicts`, `planChip`, `cutFlag`, `flag`, `slow`, ...), and `cache` in each (the
  image caches of "Drawing speed"; `false` draws everything from scratch every frame, with
  the same pixels), and `layer` in `render.world.tune` (the background layer of "Drawing
  speed").
- `tw.render.burst.tune` (`source/render/burst.lua`): the hit bursts' phase lengths, the
  double's second star, the anchor lift, the chips; `tw.burstpick.tune` the double's window and the fall judged at the impact (`fallV`, `fallW`, `judgeFor`, `grazeFor`);
  `tw.sound.tune` (`source/sound.lua`) the knocks' volume and rate spread and the king's
  chord ("Knocks"); `throw.tune.knockLate`.
- `tw.playback.paceTune`, `tw.playback.calm`, `tw.playback.slow` (`source/core/playback.lua`):
  the pace of the picture, the calm tail and the slow motion ("Playback", "Slow motion").
- `tw.scenes.title.tune`, `tw.render.cards.tune`, `tw.render.ui.tune`: where the title's
  menu, the cards' lines, pips and pitch map, and the ringed buttons sit (screen pixels
  from the design boards), and the system paths tried for the label font.
- `tw.raising.tune` (`source/core/raising.lua`): the search that slides an obstructed
  footprint clear, and the punishment candidate grid. Stake radius and other piece sizes are
  in `tw.pitch`.

## Playback

What a throw looks like on the device is set by three costs per frame: the physics (on
the device a step with nothing in contact costs about 1.9 ms, a step with kubbs in contact
about 29, and the three match-case throws averaged 4.6 to 7.2 ms a step; real time needs 4.8
steps per 20 ms), the draw (about 18 ms in flight, 11 after the hit) and the rest of the
update (device run of 2026-11-13). The device cannot compute a
throw in real time, so the picture always plays slower than real time; the goal is that it
does so steadily. `source/scenes/throw.lua` and `source/core/playback.lua`:

- In flight the display is unlocked (`flightRate` 0) and every frame takes `framePeriod`
  (0.040 s): the physics gets what is left after the update's own work, the draw and the
  display (each measured from the frames before, `drawEst` and `postEst`), at least
  `minBudget`. The estimates rise by `estRise` (a quarter) of a step up and fall by a
  quarter of a step down; jumping straight to the slowest frame left the physics 1.7 ms a
  frame short of what the draw really took (0.38 against 0.45 of real time). Locked at 50 Hz, a frame that ran past 20 ms waited for the next 20 ms tick,
  so frames came at 40 or 60 ms by chance.
- `playback.advance` stops before a step that would run more than half a step past its
  budget (judged by the last step's time), not after.
- The pace (`playback.pace`, `paceTune`): the picture plays at real time while 0.4 s
  (`horizon`) or more is computed ahead of it, slower in proportion below that (never under
  `floor`), changing by at most `rise` per second up and `fall` down. So the picture slows
  smoothly to the rate the physics makes frames, instead of running to the end of what is
  computed and stopping. `playback.speed` (the slow motion) is applied on top: the slower of
  the two wins.
- The calm tail (`playback.calm`): once every awake body moves slower than 0.05 m/s and
  0.5 rad/s, nothing visibly moves and the throw only waits for the sleep timer. The scene
  holds the picture and the camera's aim there, gives the physics `tailPeriod` per frame,
  and when the world is at rest it jumps to the end. Starved frames in the tail are not
  counted.
- A held frame (`holdStarved`, 2026-12-05): when the physics is starved and has recorded
  no new frame, the time shown does not move, and the frame used to redraw the same
  pieces (about 28 ms) with only the camera's slew changed. Now such a frame is not
  drawn: the screen keeps the last picture and the physics gets the rest of
  `framePeriod`. On the device (throws only, build 26; rest s and starved frames, five
  throws each): cluster 5m 9.12 and 21 to 8.89 and 15 (6 frames not drawn), cluster 1m
  11.59 and 44 to 11.06 and 33 (9), drive 1.5m 8.22 and 26 to 7.98 and 19 (6); the 8 m
  base and the drill never starve and are the same within the spread. The performance
  check prints the count as "not drawn". Only on the device's clock.
- Self-tests and the desktop use scripted input, which has no device clock: they get
  `physicsBudget` per frame, as before.
