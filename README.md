# Kubb: Throwing Wood

Kubb, the lawn game with batons and a king, on the Playdate. Wind the crank back for
distance, press the D-pad to start the swing and press again on the mark to let the baton
go. Play a friend by passing the Playdate back and forth, or take on
the Playdate itself. Every finished game is saved as a score sheet in Planet Kubb Notation.

## Playdate 3.2

Play offline on grass in Black & White. Choose Beginner, Club or Pro, or play with
one to six people on each side. On TEAMS, tap A on a name to change that person's
throw. Easy slows the swing, Standard keeps the familiar timing, and Hard narrows
the release mark. Practice uses Standard. POWER ON means you wound the crank
the right distance. ON TIME means you pressed on the release mark. If you
release early the throw flies low. A late release sends it high.

With Throw for First on, each team throws one baton. The closest to the
king without knocking it over goes first. With it off, Team A starts.
In a 2-4-6 opening the first team gets two batons, the other team gets
four, then both get six. Resume shows the throws left in the turn.

**Finish your match before updating from 1.7.1.** The game sets an unfinished
match aside as `match-old` and keeps your players, histories, score sheets and drill
records. The old Kid rules have retired. A saved Kid choice opens on Club. Try
Easy against Beginner for a gentler start.

Play it: test builds to sideload are at https://playdate.thingelstad.xyz/throwing-wood/.

Design: `docs/DESIGN.md`. Working rules and commands: `AGENTS.md`.

```
make build      # build/ThrowingWood.pdx
make test       # Lua unit tests and the notation gate
make selftest   # scripted Simulator runs, frames in build/selftest/
```

Needs the Playdate SDK 3.1.2 at `~/Developer/PlaydateSDK`, Lua 5.4 from Homebrew
(`lua@5.4`) and Node. The notation parser the tests use is vendored in
`tests/vendor/pk-kubb-score/`.

What is built and how it works: `AGENTS.md` and `docs/notes/`.

## License

The game is under the [MIT license](LICENSE).

- The display font, Throwing Wood Display (`source/fonts/`), is a 1-bit rendering of
  Londrina Solid and is under the SIL Open Font License 1.1 (`source/fonts/OFL.txt`; the
  original font and licence are in `tools/art/`).
- The Planet Kubb Notation test tools are also MIT-licensed. Their
  [vendor notes](tests/vendor/pk-kubb-score/README.md#license) include the Peggy attribution.
