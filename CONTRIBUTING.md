# Contributing to Hearthward

Thanks for helping. There's one rule, and the rest of this file spells it out: **don't break
anything.** The game, its saves, its worlds and its speed should all be as good after your
change as before it, on every platform it builds for.

To set up, build and debug, see the [README](README.md); the rest of the developer docs are
in [docs/](docs/README.md).

## Before you open a pull request

1. **The smoke test passes**, with the native core and without it:

   ```sh
   tools/godot.sh --headless --import
   tools/run-checked.sh tools/godot.sh --headless --quit-after 9000 res://tests/smoke_test.tscn
   HEARTHWARD_NATIVE=off tools/run-checked.sh tools/godot.sh --headless --quit-after 9000 res://tests/smoke_test.tscn
   ```

   `run-checked.sh` fails on any error Godot prints, not just on its exit code, so a change
   that logs an error fails too. Add checks for what you add or fix: a `_check_…` function in
   [tests/smoke_test.gd](tests/smoke_test.gd) (see [docs/testing.md](docs/testing.md)).
2. **CI is green** on your branch. It runs the smoke test, then builds the game for Windows,
   Linux and macOS, with their installers, and starts, installs and uninstalls each
   ([docs/ci.md](docs/ci.md)).
3. **The pull request says what changed and how you checked it**: the commands you ran, a
   screenshot for anything you can see, and the benchmark before and after for anything that
   runs every day or every frame.

## What "don't break anything" means here

### Old saves still load

Players' worlds are files, and every version of the game should load every older save.

- Saves are versioned (`WorldSaves.FORMAT_VERSION`, in
  [world/world_saves.gd](world/world_saves.gd)). To save something new, add a layer, bump
  the version, and give worlds saved before it a sensible default as they load, as
  `Towns.prepare` and `People.prepare` do for each layer added so far. Never change what an
  existing layer means.
- Saves store enums as numbers: terrain, plants, structures, jobs, techs, tools and the
  rest. Only ever add new values at the end, never in the middle, and never remove one.
- The smoke test saves and loads worlds, and loads saves from older versions; add to it
  when you add to a save.

### Worlds stay the same from the same seed

A world unfolds the same way every time from its seed, day by day, however the frames fall.
That's what lets a bug be found again, and the native core be checked against the GDScript.

- Anything random in the simulation comes from the world's seed: `Towns._roll()` (the same
  person, day and purpose always give the same roll), or a `RandomNumberGenerator` seeded
  from the world. Never `randf()`, `randi()` or anything else that differs from run to run.
- Each day's work happens in a fixed order. Don't let an outcome depend on timing, the frame
  rate or threads.

### The native core matches the GDScript

Parts of the simulation have two implementations: GDScript, and the C++ in
[native/src/](native/src/) that stands in for it where it's built
([docs/development.md](docs/development.md#the-native-core)). They must do exactly the same,
roll for roll and path for path.

- Change both together. The smoke test runs both and compares them.
- After changing `native/src/`, rebuild with `native/build.sh` so you test what you ship.
  Nothing in `bin/` is committed: every machine, CI included, builds the libraries for itself.

### It doesn't get slower

The simulation runs thousands of people and animals a day, and its worlds grow for
centuries.

- Run the benchmark before and after any change to something that runs every day or every
  frame, on the same machine, and put both in the pull request:

  ```sh
  tools/godot.sh --headless res://tests/benchmark.tscn
  ```

- Keep hot loops lean: packed arrays rather than nodes or objects; work spread over the days
  and months rather than done for everything every day; no scans of the whole map in a
  day. [docs/performance.md](docs/performance.md) has the costs, and the patterns the
  simulation uses.
- For problems that only long runs show, fast-forward a world a century and check its
  bookkeeping: `tools/godot.sh --headless --script tools/fast_forward.gd -- --years 100`.

### It runs on the pinned Godot

Use the Godot version in [`.godot-version`](.godot-version) (`tools/install-godot.sh`
installs it). A newer editor upgrades the project's files as it opens them, which breaks
them for everyone else. Upgrading Godot is a change of its own
([docs/development.md](docs/development.md#upgrading-godot)).

### Players can still install it

Players get the game from releases: the installers for Windows, macOS and Linux that CI
builds and tests. Leave the game's version (`application/config/version` in
`project.godot`) alone: it changes only when a release is made
([docs/ci.md](docs/ci.md#making-a-release)). If your change adds a file the game needs beside
its executable, make sure the exports and installers carry it (`tools/export.sh`,
`tools/package.sh`), and that the Linux native core still builds in its container
(`native/build.sh linux-portable`), so it loads on systems from 2022 on.

### The docs stay true

- What the game does is in [docs/game.md](docs/game.md); the design and roadmap, with each
  phase's status and measurements, in [docs/humans-plan.md](docs/humans-plan.md); setting
  up, building and debugging in the [README](README.md); the rest for developers in
  [docs/](docs/README.md). Update the ones your change makes wrong, in the same pull
  request.
- Adding a dependency? Add its license to [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md),
  and make sure the builds carry it (`tools/export.sh`).

## Code style

- **GDScript:** typed (`:=`, typed arrays and return types), indented with tabs, one class
  per file with a `class_name`. Give each class, and each function and constant that isn't
  obvious, a `##` doc comment saying what it is or does, in plain sentences, like the code
  around it. After adding a `class_name`, run `tools/godot.sh --headless --import` so Godot
  knows it.
- **C++:** C++17, in [native/src/](native/src/), doing its sums exactly as the GDScript it
  stands in for does (it's built with `-ffp-contract=off` for that reason).
- **Words:** comments and docs use British spelling, as the code does (colour, neighbour,
  plough).
- **Art** is drawn by the scripts in `tools/` ([art/README.md](art/README.md)): change the
  script and redraw the sheet, or edit the PNG, not both.
- **Commits:** a short summary line, then why, if that isn't obvious.

## Reporting a bug

Say what you saw, what you expected, and how to get there: the game's version (its
download's name, such as Hearthward-0.1.0), the world's seed, size and landscape, and the
date. A save and the log help most; both are in the game's user data
folder ([README](README.md#errors-and-logs)).

## License

By contributing, you agree that your contribution is released under the project's
[MIT License](LICENSE).
