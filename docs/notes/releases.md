# Releases

The release history moved out of `AGENTS.md` (2026-11-17). How to make a release is in
`AGENTS.md` ("Commands", `make release`).

The [Playdate games site](https://playdate.thingelstad.xyz/throwing-wood/#try) hosts
the sideload ZIP from 3.2.0 onward. The [Throwing Wood site](https://throwingwood.com/playdate/#get)
links to the same file. Earlier downloads remain on files.thingelstad.com.

- 0.1.0 (build 2), 2026-11-14: the first for friends.
- 0.2.0 (build 3), 2026-11-14: HOW TO THROW walks through the real crank; drills set the
  angle.
- 0.9.0 (build 4), 2026-11-15: the last test build before 1.0.0; the crank-clock throw,
  saved players and teams, DOUBLES and THE WALL.
- 0.9.5 (build 5), 2026-11-15: the release candidate for wider play; HOW TO THROW for the
  clock throw, the baton hits pass, drilled kubbs that settle and a target circle that no
  longer locks onto kubbs; build 6 the same day adds HOW TO PLAY, the release-candidate
  polish and the plain-words pass.
- 0.9.6 (build 7), 2026-11-17: the physics-honesty release; the nine audit fixes, throws
  that come down where they are aimed, friction in the bounce (drills run on 0.68 m on
  grass, was 0.88), a row of touching kubbs that falls as a row, and pieces that come to
  rest.

- 0.9.7 (build 8), 2026-11-18. Batons turn over less. Club and Pro aim for a half turn
  and add spin to their drills. Slow impacts can move fallen wood. Open practice keeps
  six batons on the pitch and picks up the oldest for the next throw.
- 1.0.0 (build 17), 2026-11-22: the 1.0 release on Kubb Engine 1.0.0.
- 1.1.0 (build 18), 2026-11-26, on Kubb Engine 1.4.0. Each person throws EASY, STANDARD or
  HARD, set on TEAMS with an A tap (the level is the width of the bars, never a hidden
  miss). Against the Playdate the screen stays on your side: its throws, inkast and raises
  come toward you from your end, with B SPEED 1X/2X/4X (remembered) and A SKIP (the same
  match, no waiting). Raise kubbs in any order: one held view of the group, B NEXT, left
  and right pick the end, the crank tips it; Auto raise moved to the System Menu. THROW TO
  GO (on by default, not in a Kid match): one baton each at the king decides who throws
  first, the person first, written in the game file as `[Engine:first]`.
- 1.1.1 (build 19), 2026-11-27, on Kubb Engine 1.4.1: the build for the Catalog
  application. Against the Playdate the end camera keeps the king, the thrower and the
  circle in view, and its raise watched from your end takes the raise camera. The
  frame-time log (`frames.jsonl`) is written only while the `debug` file is there.
- 1.2.0 (build 20), not yet released, on Kubb Engine 1.5.0: a person's baton (EASY,
  STANDARD, HARD) and the club and pro computers' arrive level and end on from 2 m out
  (the square arrival: the release sets the lean, the plan the turn); the computer at every
  level keeps its baton's line off the king and its own half's kubbs (field.king). The
  real pieces of the 1.5 core stay switched off on the Playdate.
- 1.3.0 (build 21), not yet released, on Kubb Engine 1.7.0 (1.2.0 was never released
  on its own; 1.3.0 carries it): the computer's batons are rarely helicopters (its tilt is
  its hand's own small draw, no longer its swing's shake: in 1.5 about half of beginner's
  and 40% of club's king shots were helicopters). The faithful pieces 1.7.0 gives the web
  and the iPhone stay off on the Playdate (device/corepieces, the `corepieces` self-test).
- 1.4.0 (build 22), not yet released, on Kubb Engine 1.8.0. The crank supplies
  the player's whole inkast release. Practice and match throws both pass its
  nose angle, roll, spin and wobble to the engine. The Playdate keeps the
  existing ground and piece geometry.
- 1.5.0 (build 23), not yet released, on Kubb Engine 1.11.0. One scene, one surface:
  the Playdate plays on grass, so the SURFACE row and the practice pitch's sand and snow
  are gone (a kept sand or snow choice reads as grass). A match saved by an earlier
  build is not resumed: it is set aside and the game starts as new; players, histories,
  games, records and settings stay. Throws on the Playdate's plane play as on 1.8.0
  (the same physics steps to rest in every fixture of the performance check).
- 1.6.0 (build 24), not yet released, on Kubb Engine 1.12.0. The Playdate's baton to go
  is thrown with the same hand as its other batons: a beginner computer's was a
  helicopter about a third of the time (35.9% of 1,000) and is now under 1% (0.8%), and
  it aims 1.8 m short of the king (was 1.25), so it rarely fells the king and rests about
  1.4 m from it. A match saved by 1.5.0 (build 23) is not resumed: it is set aside and
  the game starts as new; players, histories, games, records and settings stay. The
  inkast's aim and the physics are as on 1.5.0.
- 1.6.1 (build 25), not yet released, on Kubb Engine 1.13.0. Nothing a player sees
  changes: 1.13 changed only the web's and the iPhone's default aim, and the Playdate's
  part of the engine is the same file for file as 1.12.0's. A match saved by 1.6.0
  (build 24) resumes; one saved by 1.5.0 or earlier is still set aside.
- 1.7.0 (build 26), not yet released, on Kubb Engine 1.13.3. The timed throw is the one
  throw (Jamie, 2026-12-04): crank back to wind (the arm stays where it is left), the D-pad,
  A or B to swing, and again on the mark to release; HOW TO THROW walks it. Against the
  Playdate no card waits for A in play: whose turn it is and the throw to go's verdict are
  cues in the flag. The Playdate's own throws are seen through the TV camera (near, side
  and target angles, one cut before the strike), not under Reduce Flashing. Pass and play
  keeps its cards. A match saved by 1.6.1 (build 25) resumes; one saved by 1.6.0 (build 24)
  is now set aside (engine 1.13.3 changed the core). Not yet felt or timed on the
  device: the press timing (about 10 ms at 50 fps), the bar and the TV camera's frame time.

- 1.7.1 (build 27), 2026-12-06, on Kubb Engine 1.13.3: the first release since 1.1.1,
  carrying 1.2.0 to 1.7.0 (Jamie, 2026-12-06: "lets also get the newest Playdate build
  out"). Beside 1.7.0 it skips drawing a flight frame whose picture holds (#200), so busy
  throws settle 3 to 5% sooner; 40 ms flight frames kept. Benched on the device as build 26
  (telemetry 2026-12-04 and 2026-12-05). A match saved by 1.7.0 (build 26) resumes.

- [3.2.0 (build 31)](https://playdate.thingelstad.xyz/throwing-wood/downloads/ThrowingWood-3.2.0.pdx.zip), 2026-12-18,
  on Kubb Engine 3.2.0. The crowned king and two kubbs
  join the new Throwing Wood lettering on the title and launcher. Easy gives you
  more time to release. Standard and Hard keep their timing. Close drives hit
  harder. The crank still sets power and release timing still affects elevation.
  Pass the Playdate between up to six people per side. Each player keeps their
  own timing, even when someone else takes a baton. Long names shorten on the
  pitch and stay whole on the score sheet. The computer plays Beginner, Club or
  Pro under regular rules. Try Easy against Beginner in place of the old Kid mode.
  Resuming a match shows how many throws you have left. The handoff shows
  who goes next, even on a six-player team. Throw for First shows the deciding
  millimetres in a close call. POWER ON and ON TIME distinguish the two marks.
  Build 30 splits the search for room to stand tightly packed kubbs across
  frames so the Playdate can keep responding during a raise. Build 31
  reuses the measurements of neighbouring pieces during the search.
  CHECKING PLACEMENT appears when the search takes a while.
  **Finish your current match before updating.** Games in progress on 1.7.1 cannot
  resume. Players, histories, completed games and drill records carry over.

The bundle id changed on 2026-11-17 from `com.thingelstad.throwingwood` to
`com.throwingwood.playdate`, so every id is rooted at the game's own domain (the iPhone app
will be `com.throwingwood.app`). Saved data lives under `Data/<bundleID>`, so the old folder
is left behind: a Playdate that had an earlier build keeps its players, games and traces in
`Data/com.thingelstad.throwingwood/` and starts fresh under the new id.
