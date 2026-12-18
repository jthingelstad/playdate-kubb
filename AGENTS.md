# Kubb: Throwing Wood

A Kubb game for the Playdate (Lua, SDK 3.1.2). The design is `docs/DESIGN.md`; read it first.
`CLAUDE.md` is a symlink to this file.
Selling it in the Playdate Catalog: `docs/CATALOG.md` (what Panic asks for, where the game
stands, the listing assets and the accessibility disclosure).

## Repo and pull requests

- GitHub: `jthingelstad/playdate-kubb` is public. Keep account ids, email addresses, device serial numbers,
  home-directory paths and personal details out of files, commit messages and pull requests.
- `main` takes changes only through a pull request with a green `validate` check on a
  branch that is up to date with `main` (ruleset "main: pull requests on a green
  validate"). Merges are rebase merges; auto-merge is on; branches are deleted on merge.
- `validate` (`.github/workflows/validate.yml`) runs the vendor check, the Lua tests and
  the notation gate.
  Before opening a pull request run `make test` and `make selftest` locally: the Simulator
  cannot run on GitHub.
- Codex reviews every pull request. Read its inline findings and fix or answer each one
  before calling the work done. Jamie's standing approval: merge your own pull request once
  `validate` is green and Codex is handled.
- Installing a build on Jamie's Playdate and publishing one (the zip on
  files.thingelstad.com, the Playdate games site, the Catalog) need his word each time.
- Where it runs: the cloud environment has the Playdate SDK and runs `make selftest`
  headless; Jamie's Mac (Otto) has the SDK and the Simulator with a device attached. The
  workstream's state is `STATE.md` in the private `throwingwood` repo.
- Other sessions share this checkout. Do side work in a `git worktree`, not by switching
  branches here.

## Commands

- `make build`: `pdc` compiles `source/` to `build/ThrowingWood.pdx`.
- `make test`: `make vendor-check`, the Lua tests (`tests/lua/run.lua` on Lua 5.4: the
  Playdate's own modules) and the notation gate's own tests (`tests/node/notation-gate.mjs`
  over `tests/fixtures/games/`, `tests/node/gate-rejects.mjs` over `tests/fixtures/bad/`).
- `make selftest`: builds, then runs every scenario in `source/selftest/` in the Simulator,
  and gates the game files its matches write. Frames land in `build/selftest/`.
  Use this target when a Playdate is attached. It keeps the automated Simulator off
  USB serial and the mounted Playdate disk so the hardware stays available.
- `make vendor-sync TAG=vX.Y.Z` and `make vendor-check`: see "The core is vendored".
- `make bench`: the physics benchmark on the desktop (`tools/bench.lua`; `--micro` adds
  `device/microbench`). The device side: `docs/notes/performance.md`.
- `make games`, `realgames`, `physfuzz`, `mjref` and the core's tests and measuring tools
  are kubb-engine's: run them there.
- `make clean`.
- `make release`: a clean build zipped as `build/ThrowingWood-<version>.pdx.zip`, for
  friends to sideload (play.date/account/sideload). Raise `version` and `buildNumber` in
  `source/pdxinfo` for each one (a Playdate keeps the higher build), and the same pair in
  `source/device/version.lua` (`tw.version`). pdxinfo is the source of truth;
  `test_version.lua` fails when the two disagree, and `make release` runs it first. The
  title shows the game's version with the Kubb Engine's in parentheses, `3.2.0 (3.2.0)`
  (`tw.version.text`; the engine's from `source/engine/version.lua`). The build number is
  not in the label: it stays in pdxinfo and `tw.version.build`, and the bench logs print it
  on its own as `build 17`.
  Since 3.2.0 the Playdate games site hosts the ZIP under `public/throwing-wood/downloads/`.
  Both https://playdate.thingelstad.xyz/throwing-wood/ and https://throwingwood.com/playdate/
  link to that file. See `docs/notes/releases.md` for the release history.

Tools are called by full path: SDK at `~/Developer/PlaydateSDK` (no `PLAYDATE_SDK_PATH`),
`/opt/homebrew/opt/lua@5.4/bin/lua5.4` (keg-only), `/opt/homebrew/bin/node`. Install
nothing else without asking. On Linux (the cloud environment) the Makefile uses
`$PLAYDATE_SDK_PATH` or `/opt/playdate-sdk`, `lua5.4` and `node` from PATH, and runs
`make selftest` headless under `xvfb-run` (`docs/notes/selftests.md`).

## Modules and `import`

- Every Lua file uses Playdate's `import "dir/name"` (path from `source/`, no `.lua`). Import
  runs a file once; a second import does nothing and returns nil, so modules do not return
  values.
- One global namespace table, `tw`, made in `source/core/tw.lua`. A module builds a local
  table and stores it as a field: `tw.vec`, `tw.scenes.title`, `tw.selftest`. Callers do
  `import "core/vec"` and then `local vec = tw.vec`.
- `tests/lua/run.lua` defines a global `import` that loads `source/<name>.lua` once the same
  way, so core files run unchanged under desktop Lua and under `pdc`.

## The core is vendored

- `source/core/` is the Kubb Engine's `core/` (`jthingelstad/kubb-engine`) at the release
  tag in `engine-core.json`, byte for byte, and `source/engine/version.lua` is the engine's
  `version.lua` at the same tag (`tw.engine.version`, the version the title shows). Today:
  v3.2.0. Never edit `source/core` or `source/engine`. Fix behaviour in
  kubb-engine, release it there as a tag, then `make vendor-sync TAG=vX.Y.Z` here (it
  reads the tag from the checkout `../kubb-engine` or `$KUBB_ENGINE` through git, never
  its working tree, and refuses files that disagree with the tag's `engine.json`). Never
  write in the kubb-engine checkout from here.
- `make vendor-check` (in `make test` and CI) fails when `source/core` or
  `source/engine/version.lua` differs from `engine-core.json`; with an engine checkout present it also checks `engine-core.json`
  against the tag.
- The core's rules (pure Lua, no `playdate.*`, no tables per physics step, tolerances not
  bit-exact) and its notes, tests and tools are in kubb-engine's `AGENTS.md`.
- Playdate-only pure modules live in `source/device/` (`version`, `crank`, `frametel`,
  `microbench`, `namepick`, `enginetune`, `batonhand`, `corepieces`, `savetag`, `timedcrank`,
  `carrycache`, `errlog`), tested on the desktop like the core and kept
  free of `playdate.*`.
  Drawing, input and files live in `main.lua`, `input.lua`, `recorder.lua`, `scenes/`,
  `render/` and `selftest/`. In per-frame paths avoid making tables or closures.
- Since engine 0.14 `core/scenes` stores itself as `tw.scenes`, the table the game's
  screens register under; `main.lua` imports it before any screen so both share one
  table (no name is shared). Import it first in any new entry point.
- The engine's tune values the Playdate sets differently (plays that stall a frame on
  the device, names up to 16 letters) are in `source/device/enginetune.lua`, each with
  its measurement, never in `source/core`.

## Tests

- Lua: add `tests/lua/test_<thing>.lua` for a `source/device` module. Use `test(name,
  fn)`, `expect.eq`, `expect.near`, `expect.truthy`. The runner picks up every
  `test_*.lua`.
- Notation gate: every game file the game writes is Planet Kubb Notation 2 in its
  canonical form (since engine 0.13.1) and must pass the pk-kubb-score grammar's canonical form,
  be unchanged by its canonical writer, give zero `kubb.js` warnings and the same winner
  as `[Win]` (`make selftest` runs it over the self-tests' matches). The gate, its
  rejects and `tests/fixtures/games` and `bad` are kubb-engine's at the vendored tag;
  `tests/fixtures/legacy` holds files in the older notation (the `(@ ...)` comments),
  which `core/gamefile` must still read (`test_gamefiles.lua`). `tests/vendor/pk-kubb-score/`
  holds copies of a tagged pk-kubb-score release's parser, canonical writer and scorer
  (`SOURCE` names the tag and commit; Jamie approved the copy 2026-11-13). Never edit
  them; `make sync-notation` refreshes them from `../pk-kubb-score` (or `$PK_KUBB_SCORE`)
  at its latest tag (or `PKTAG=`) through git, which is read only: never write there or
  run `npm install` there.

## Rules to know before editing

The detail behind each of these is in the subsystem notes below. The rules engine,
notation, physics, throwing order and tunables are kubb-engine's (its `AGENTS.md`).

- **Input**: scenes never read `playdate.buttonIsPressed`/`getCrankChange` directly; they
  read the input provider (`source/input.lua`, `tw.input`), so self-tests can script it.
- **Drawing**: change a piece's pose only through `render.world.setPose`; after changing
  `render.world.tune` or anything else the caches cannot see, call
  `render.world.invalidate()`. A new HUD part that depends on something must put it in its
  layer's key, or the layer shows a stale image (`make selftest` compares frames with
  `cache = false` and `true`). Keep the `drawcalls` self-test's flight and impact counts
  within about 30 of those in `docs/notes/performance.md`.
- **Saved data**: player keys `p<n>` are never reused; `roster.valid` cleans what the
  datastore gives back and never errors at launch; removing a player deletes the history
  and keeps the game files. Self-test runs put `selftest-` in front of the players files
  and save a match under `selftest-match`, the soak under `soak-match`, and matches with
  `noSave` never save: none of them may touch a player's saved data. A version 1 match save is
  deleted at launch and never resumed; one saved on another Kubb Engine major.minor, or with
  no engine tag (every build to 1.4.0 build 22), is set aside as `match-old` and never
  resumed, unless that engine's vendored core is byte for byte this build's
  (`savetag.sameCore`, proved against `tests/fixtures/engine-core/`) (`device/savetag`,
  `savedmatch.lua`; docs/notes/match.md "Saves from another engine").
- **Self-tests**: a scenario is `source/selftest/<name>.lua` and must also be imported
  from `main.lua`; files starting with `_` are helpers. A Simulator that segfaults on quit
  after writing `DONE` is not a failure; a run with no marker is. The Simulator connects
  to a Playdate plugged in over USB: do not unplug or reboot it. Screenshots for Jamie are
  the 2x frames.
- **On the device**: the flag files `autobench`, `perfbench`, `soak`, `nolock` and `debug`
  go in the game's Data folder (`debug` also records the crank traces, `traces.jsonl`). Read `bench.txt` and `perf.txt` and delete them when done (a `perf-mark.txt` left by
  the performance check names the step it stalled in; delete it too), delete `nolock` when the
  testing is done, and never touch `traces.jsonl`, `frames.jsonl` or `games/` (players'
  recordings and games).
- **Errors**: every frame runs under `xpcall` in `main.lua`. An error, and each failure the
  game catches (a resume, the save on exit, a finished match's file), is printed and appended
  to `errors.txt` in the Data folder with the time, version, build and scene
  (`device/errlog`; past 32 KB it becomes `errors-1.txt`). A frame's error is then raised
  again for the system's crash screen; the match was saved after the last action. Read
  `errors.txt` off the data disk when a player reports a crash.

## Subsystem notes

Detail, measurements and history live in `docs/notes/`. Read a file before changing the
part it covers; section names quoted in code comments are headings or bold items there.
The core's notes (rules engine, real games, physics, physics fuzz and the rest) are
kubb-engine's `docs/notes/`; the few files here of those names only point there, for the
vendored core's comments that cite them.

- `docs/notes/throw.md`: the throw scene, HOW TO PLAY, HOW TO THROW, the aim camera,
  the input provider, playback. Before touching `scenes/throw.lua` or the input.
- `docs/notes/saved-players.md`: the roster, histories, PLAYERS, TEAMS, the save version,
  throw levels. Before touching the players screens or the datastore files.
- `docs/notes/selftests.md`: running the Simulator, film mode, the helpers and every
  scenario. Before adding or changing a self-test.
- `docs/notes/performance.md`: Measuring on the device (autobench, the performance check,
  soak, flag files),
  Drawing speed (caches, layers, plates, the clock), Frame-time log, Crank traces. Before
  touching `render/`, the HUD, or anything on a per-frame path.
- `docs/notes/drills.md`: Practice drills, Throw scene practice, Drilling. Before touching
  the practice pitch.
- `docs/notes/match.md`: the match scene, debris, raising and settling, saves, Kubb sets.
  Before touching `scenes/match`.
- `docs/notes/presentation.md`: Woodcut type, title, cards and launcher; Slow motion; Hit
  bursts; Knocks. Before changing the look, the cards, the bursts or the sounds.
- `docs/notes/releases.md`: every release so far.
