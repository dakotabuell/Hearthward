# Developer reference

Beyond setting up, building from source and debugging, which are in the
[README](../README.md): how the project is laid out, the tools that run it, the native
core, and upgrading Godot. Making a release is in [ci.md](ci.md#making-a-release).

## Project layout

```text
art/                     The sprite sheets, and how they're drawn (art/README.md)
docs/                    Documentation (docs/README.md)
autoload/settings.gd     Settings singleton: load, apply, save
world/                   World data, generation, simulation and saving (no nodes or drawing)
native/src/              The simulation's native core in C++ (see below)
native/godot-cpp/        The C++ bindings to Godot it's built with
native/cmake/            The toolchain for cross-compiling it for Windows (MinGW-w64)
packaging/               The installers: Windows (NSIS script and icon), Linux (menu entry),
                         and the release notes
bin/                     The native core's libraries, and the .gdextension that loads them
                         (both made by native/build.sh, and git-ignored)
scenes/main_menu/        Title screen (the main scene)
scenes/new_world_menu/   New World screen: name, settings and seed
scenes/load_menu/        List of saved worlds, used by the main and pause menus
scenes/pause_menu/       In-game menu: resume, save, load, settings, quit
scenes/settings_menu/    Settings, used by the main and pause menus
scenes/world/            World scene: terrain and animal drawing, camera, HUD
ui/menu_panel.gd         Base for the overlay menus: open, close, Esc to go back
ui/confirm_button.gd     Button that needs a second press (Delete, Quit unsaved)
ui/theme.tres            Shared UI theme
tests/                   Headless smoke test (run by CI) and benchmark
tools/                   Install, run, export, package and test scripts, and the sprite drawing scripts
.github/                 CI on GitHub Actions (see CI)
.godot-editor/           Pinned Godot editor and export templates (git-ignored)
CONTRIBUTING.md          How to contribute without breaking anything
LICENSE                  The MIT License, for the game's code and art
THIRD-PARTY-NOTICES.md   The licenses of what it's built with: Godot Engine, godot-cpp, MinGW-w64
```

## Tools

Run them from the project folder. They're bash, for macOS and Linux.

| Script | What it does |
| --- | --- |
| `tools/install-godot.sh` | Installs the Godot editor pinned in `.godot-version`, and the export templates, into `.godot-editor/` |
| `tools/godot.sh` | Runs the pinned editor on this project: `-e` opens the editor, no arguments runs the game, and anything else goes to Godot (`--headless`, `--script`, a scene). Set `GODOT` to use another binary of the same version |
| `tools/export.sh` | Exports a release build (`macos`, `linux-x86_64`, `linux-arm64`, `windows-x86_64`) into `build/dist/` |
| `tools/package.sh` | Makes an export's installer: the Windows installer, the macOS disk image, or the Debian package |
| `tools/version.sh` | Prints the game's version, from `project.godot`, which names every build |
| `tools/run-checked.sh` | Runs a command, and fails if it exits with an error or Godot prints one |
| `tools/fast_forward.gd` | Runs a world on for years without drawing it, checking its bookkeeping ([testing.md](testing.md#fast-forward)) |
| `tools/engine_notices.gd` | Writes the engine's license, and its libraries', for each build |
| `tools/draw_*.gd` | Draw the sprite sheets ([art/README.md](../art/README.md)) |
| `tools/make_icons.gd` | Makes the Windows installer's icon from `icon.svg`; run it after changing the icon |
| `native/build.sh` | Builds the native core: for this machine, for Linux in an Ubuntu 22.04 container (`linux-portable`), or for Windows |

## The native core

Parts of the simulation run in C++ for speed: a GDExtension built with
[godot-cpp](https://github.com/godotengine/godot-cpp) (kept in `native/godot-cpp/`,
against Godot's 4.7 API). So far it takes the people's first pass over each day (everyone
idling about camp, going to work, going home or moving camp), and looks for food for those
who ask their town for work; the rest of their turns, the other walks among them (a hunter
on the chase, a reaper taking the harvest to a barn), are the GDScript's (see "Scale" in
[docs/humans-plan.md](humans-plan.md)). Build it with CMake and a C++17 compiler (Xcode's
command line tools on macOS):

```sh
native/build.sh
```

It builds debug and release libraries for this machine into `bin/`, and writes the
`bin/simcore.gdextension` that points Godot to them (`native/` itself is hidden from Godot by
its `.gdignore`). `native/build.sh windows-x86_64` cross-compiles them for 64-bit Windows
instead, with MinGW-w64 (see [Windows](../README.md#windows)), and `native/build.sh
linux-portable` builds them for Linux in an Ubuntu 22.04 container, so they need no newer C
library than glibc 2.35 (see [Build the native core](../README.md#build-the-native-core)).
Nothing in `bin/` is committed: each machine builds its own, and the CI builds the Linux,
Windows and macOS libraries for its runners, so rebuild after changing anything in
`native/src/`, and restart the editor to load the new library.

`native/build.sh` runs one compile per processor. (Unbounded, as `cmake --build --parallel`
is without a number, `make` starts all of godot-cpp's thousand or so at once, which stalls a
machine of few cores and little memory, such as a CI runner.)

Without the library the game runs the same, more slowly, on GDScript alone (Godot logs an
error that the library is missing). The core does exactly what the GDScript does, roll for
roll and path for path, and the smoke test checks it. To run without it, to compare the
two, set `HEARTHWARD_NATIVE=off`:

```sh
HEARTHWARD_NATIVE=off tools/godot.sh --headless res://tests/benchmark.tscn
```

The core and the GDScript it stands in for must do exactly the same, roll for roll and path
for path: change both together, and the smoke test will tell you if they differ
([testing.md](testing.md)). After changing anything in `native/src/`, rebuild with
`native/build.sh` to try it; nothing in `bin/` is committed.

## Upgrading Godot

1. Put the new version in `.godot-version`, for example `4.7.3-stable`.
2. Run `tools/install-godot.sh`, then `tools/godot.sh -e` once so the new editor updates
   `project.godot`.
3. Commit both files. CI downloads the new version on its next run. You can delete the old
   version's folder from `.godot-editor/`.
