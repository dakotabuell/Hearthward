# Hearthward

[![CI](https://github.com/dakotabuell/Hearthward/actions/workflows/ci.yml/badge.svg)](https://github.com/dakotabuell/Hearthward/actions/workflows/ci.yml)

A 2D top-down sandbox where civilizations rise and fall: a grounded, historical god-game
sandbox, without fantasy. You watch bands of hunter-gatherers round their campfires grow
into villages, kingdoms and seafaring peoples, and the chronicle tells their story.

Built with **Godot 4.7.2** (GDScript), with the simulation's busiest loops in a C++ native
core. Released under the [MIT License](LICENSE).

- **Play it:** download it from [Releases](https://github.com/dakotabuell/Hearthward/releases):
  an installer for Windows, a disk image for macOS, and packages for Ubuntu and Debian, or
  portable archives. Every [CI run](https://github.com/dakotabuell/Hearthward/actions/workflows/ci.yml)
  builds them too, to test (from the run's **Artifacts**, signed in to GitHub). The controls,
  and everything the game does: [docs/game.md](docs/game.md).
- **Work on it:** [set up](#set-up-a-development-environment),
  [build from source](#build-from-source) and [debug](#debug), below. Everything else for
  developers is in [docs/](docs/README.md), and how to contribute without breaking anything
  in [CONTRIBUTING.md](CONTRIBUTING.md).

## The game

You don't play it; you watch. Make a world, and see what its peoples make of it:

- **Worlds** of hexagonal tiles, generated from a seed: grassland, coasts, continents or
  islands, with hills, mountains, forests, rivers and lakes, seasons and weather.
- **A living land**: plants that grow, ripen and spread, woods that age, soil that tires and
  recovers, and wild animals that graze, breed and hunt.
- **People** in bands round a fire, who forage, fish and hunt, learn by doing (from spears to
  sailing ships), settle, farm and herd, and build villages that grow into planned towns and
  cities, in their people's own style.
- **Societies**: languages, leaders and ruling houses, faiths and festivals, sickness and
  famine, work and unrest, trade and tribute, through the Ancient, Classical and Medieval
  eras.
- **Conflict**: raids and feuds, realms and kingdoms with borders, and armies that march and
  besiege walls and keeps.
- **Watching**: point at anyone to see who they are and what they're doing, open any band's
  panel, read the chronicle and the history, fast-forward a century, save and load.

## Set up a development environment

### Requirements

The project's scripts are bash, for macOS and Linux.

| For | macOS | Linux (Debian, Ubuntu) |
| --- | --- | --- |
| Basics | git, curl and unzip, from Xcode's Command Line Tools (`xcode-select --install`) | `sudo apt install git curl unzip` |
| Native core | The Command Line Tools (a C++17 compiler and Python 3), and CMake 3.17 or newer (`brew install cmake`) | `sudo apt install cmake g++ make python3` |
| Windows builds | Docker, to cross-compile in a Linux container (optional) | `sudo apt install g++-mingw-w64-x86-64-win32` (optional) |
| Installers | `brew install makensis`, for the Windows installer; the disk image needs nothing more (optional) | `sudo apt install nsis`, for the Windows installer; the Debian package needs nothing more (optional) |
| Portable Linux builds | Docker (optional) | Docker (optional) |
| Disk | About 2 GB, for Godot and its export templates | The same |

On Windows, the closest route is WSL 2 with Ubuntu, following the Linux steps. It hasn't
been tried yet, so please report how it goes.

### Get the code and Godot

```sh
git clone https://github.com/dakotabuell/Hearthward.git
cd Hearthward
tools/install-godot.sh
```

`tools/install-godot.sh` downloads the Godot editor pinned in
[`.godot-version`](.godot-version), plus the export templates the builds need, into
`.godot-editor/`, which git ignores. Downloads are checked against the release's SHA-512
sums, and anything already installed is skipped; the first run downloads about 1.4 GB. The
editor runs in self-contained mode, so its settings and templates stay in that folder and
don't affect any other Godot install. To use a Godot binary of your own instead, of the same
version, set `GODOT=/path/to/Godot` for all the scripts.

### Build the native core

```sh
native/build.sh
```

This builds the native core (a GDExtension, in [native/](native/)) for this machine, debug
and release, into `bin/`, and writes the `bin/simcore.gdextension` that tells Godot it's
there. Nothing in `bin/` is committed, so build it after cloning, and again after changing
`native/src/`, then restart the editor. Without it the game runs the same on GDScript alone,
more slowly, and Godot logs an error that the library is missing. How the core works, and its
rules: [docs/development.md](docs/development.md#the-native-core).

A library built on Linux needs a C library as new as that system's, so one built on a new
system won't load on an older one. For builds to give to others, build it in an Ubuntu 22.04
container instead, as CI does, so it loads on Linux from 2022 on (glibc 2.35):
`native/build.sh linux-portable` (it needs Docker, and works on a Mac too).

### Open and run the project

```sh
tools/godot.sh --headless --import   # once, so Godot imports the project
tools/godot.sh -e                    # open the editor, then press Run (F5, or ⌘B on macOS)
tools/godot.sh                       # or run the game without the editor
```

The game starts fullscreen in its own window, including when you press Run in the editor
(Godot only shows games that start in a window inside its Game tab). To work in a window,
switch **Fullscreen** off in the game's Settings, which it remembers, or start it with
`tools/godot.sh -- --windowed`.

## Build from source

`tools/export.sh` exports a release build with the pinned editor into `build/dist/`, and
refuses to run with any other Godot version; `tools/package.sh` then makes its installer.
Every build is named by the game's version (`application/config/version` in
`project.godot`; `tools/version.sh` prints it), and carries the game's license and the
third-party notices (see [License](#license)). CI builds and tests them all on every push,
and publishes them for each version tag ([docs/ci.md](docs/ci.md)).

| Platform | Commands | Makes, in `build/dist/` |
| --- | --- | --- |
| Windows | `native/build.sh windows-x86_64`, `tools/export.sh windows-x86_64`, `tools/package.sh windows-x86_64` | `Hearthward-<version>-windows-x86_64.zip`: `Hearthward.exe`, `Hearthward.console.exe` (the same game, its output shown in a terminal) and the native core; and `Hearthward-<version>-windows-x86_64-setup.exe`, the installer |
| macOS | `native/build.sh`, `tools/export.sh macos`, `tools/package.sh macos` | `Hearthward-<version>-macos.zip`, a universal app (also unpacked to `build/macos/Hearthward.app`); and `Hearthward-<version>-macos.dmg`, a disk image to drag it to Applications from |
| Linux | `native/build.sh linux-portable`, `tools/export.sh linux-x86_64` (or `linux-arm64`), `tools/package.sh linux-x86_64` (or `linux-arm64`) | `Hearthward-<version>-linux-<arch>.tar.gz`: the executable, with the game data embedded, and the native core beside it; and `hearthward_<version>_<amd64 or arm64>.deb`, a Debian and Ubuntu package |

Exports work on macOS and Linux alike, for any platform; of the installers, the disk image
needs macOS, the Debian package Linux, and the Windows installer NSIS, on either.

### macOS

The disk image holds the app, an alias of Applications to drag it to, and a Licenses
folder. The app is ad-hoc signed, not notarized. A copy you build yourself opens normally. A
copy downloaded is blocked by Gatekeeper the first time: allow it under
**System Settings > Privacy & Security > Open Anyway**, or run
`xattr -dr com.apple.quarantine "Hearthward.app"`. Shipping to players needs an Apple
Developer ID certificate and notarization, which Godot supports. The native core's macOS
library is built for Apple Silicon only, so on an Intel Mac the game runs on GDScript alone.

### Linux

The export needs the native core built for Linux first, and packs it beside the
executable: `native/build.sh linux-portable` for a build to give to others (see
[Build the native core](#build-the-native-core)), or `native/build.sh` on Linux for your own.

The Debian package installs the game in `/opt/hearthward`, with the command `hearthward`, a
menu entry and icon, and the licenses in `/usr/share/doc/hearthward`. It needs glibc as new
as the native core does, and installs what Godot uses for graphics, sound and input with it.
Install it with `sudo apt install ./hearthward_<version>_amd64.deb`; remove it with
`sudo apt remove hearthward`.

### Windows

The native core is cross-compiled for Windows with MinGW-w64: on Linux with it installed
(on Debian or Ubuntu, `apt install g++-mingw-w64-x86-64-win32`), as CI does, or from a Mac
in a Linux container:

```sh
docker run --rm -v "$PWD":/src -w /src debian:trixie-slim bash -c \
  'apt-get update && apt-get install -y cmake make python3 g++-mingw-w64-x86-64-win32 && native/build.sh windows-x86_64'
```

MinGW is GCC, with the same C++ library as the Linux build, so the native core does its sums
the same way on both; and its runtime is linked in, so the DLL needs nothing else beside it.

The installer ([packaging/windows/hearthward.nsi](packaging/windows/hearthward.nsi), made
with NSIS) installs the game for everyone in Program Files, with a shortcut in the Start
menu and, unless unticked, on the desktop, and an entry in **Settings > Apps** to uninstall
it from. Uninstalling leaves the player's worlds and settings. `/S` installs it silently.

The game isn't code-signed, so the first time it runs Windows SmartScreen warns about it:
choose **More info > Run anyway**. Shipping to players widely needs a code-signing
certificate, which Godot supports.

## Debug

### Errors and logs

In the editor, the **Output** panel shows what the game prints, and the **Debugger**
panel's **Errors** tab lists every error and warning with where it came from (what
`push_error()` and `push_warning()` report lands there too). A script error stops the game
at its line in the script editor.

The game also writes its log to `logs/godot.log` in its user data folder (in the editor,
**Project > Open User Data Folder**), which holds its `saves/` and `settings.cfg` too:

| System | User data folder |
| --- | --- |
| macOS | `~/Library/Application Support/Godot/app_userdata/Hearthward/` |
| Linux | `~/.local/share/godot/app_userdata/Hearthward/` |
| Windows | `%APPDATA%\Godot\app_userdata\Hearthward\` |

To see an exported build's output, run it from a terminal:
`build/macos/Hearthward.app/Contents/MacOS/Hearthward`, the Linux executable, or on Windows
`Hearthward.console.exe`.

### Breakpoints and the editor's debugger

Run the game from the editor (F5). Click left of a line number in the script editor to set a
breakpoint, or write `breakpoint` in the code. When the game reaches it, it stops there, and
the Debugger panel shows the call stack and its variables, with buttons to step through and
carry on. While the game runs, the Scene dock's **Remote** tab shows its live node tree, and
the Inspector what's in each node; the world itself is the `World` node's `data`, a
`WorldData`. The Debugger's **Profiler** and **Monitors** tabs show where a frame's time
goes.

The simulation steps on a worker thread while the game draws its frames (`World._process`).
To follow a day through the code, it's easiest to reproduce it headless (below), where it
runs on the main thread.

### Reproduce a world

A world unfolds the same way every time from its seed (shown in the HUD), so a problem seen
once can be found again:

```sh
tools/godot.sh --headless --script tools/fast_forward.gd -- --seed 1234 --size medium --years 60 --save
```

This runs a new world on for 60 years without drawing it, checks its bookkeeping once a year
(`WorldChecks`: a town counting more people than it has, a store gone negative, someone in a
town that's gone) and prints any problem with the day it was found. With `--save` it saves
the world at the end, to load from the main menu and look around in; `--load NAME` carries on
a saved world, and `--chronicle` prints its history as it's written. All its options:
[docs/testing.md](docs/testing.md#fast-forward). In the game, **Skip ahead** fast-forwards
1 to 100 years with the same checks, and writes anything wrong to the log.

### Debug the native core

To find out whether a problem is in the native core, run without it:
`HEARTHWARD_NATIVE=off tools/godot.sh`. If the problem goes away, look in `native/src/`, or
at where the core and the GDScript it stands in for disagree, which the smoke test should
catch ([docs/testing.md](docs/testing.md)).

To step through the C++, build the debug library with symbols and no optimisation, then run
the game under a debugger:

```sh
cmake -S native -B native/build/symbols -DGODOTCPP_TARGET=template_debug -DCMAKE_BUILD_TYPE=Debug
cmake --build native/build/symbols --parallel
lldb -- .godot-editor/4.7.2-stable/Godot.app/Contents/MacOS/Godot --path .   # macOS
gdb --args .godot-editor/4.7.2-stable/godot --path .                         # Linux
```

That replaces the debug library in `bin/`, which the editor and the games it runs load. Run
`native/build.sh` again afterwards to put the normal build back; nothing in `bin/` is
committed.

On macOS, the official Godot editor is notarized with the hardened runtime, which turns
debuggers away ("Not allowed to attach to process"). Give your copy an ad-hoc signature
first, which lets them in:

```sh
codesign --force --deep --sign - .godot-editor/4.7.2-stable/Godot.app
```

To get the original back, delete `.godot-editor/4.7.2-stable/` and run
`tools/install-godot.sh` again.

### Check your change

Before you push, run the smoke test, as CI does, and once more on GDScript alone:

```sh
tools/run-checked.sh tools/godot.sh --headless --quit-after 9000 res://tests/smoke_test.tscn
HEARTHWARD_NATIVE=off tools/run-checked.sh tools/godot.sh --headless --quit-after 9000 res://tests/smoke_test.tscn
```

The smoke test, fast-forwarding and the benchmark: [docs/testing.md](docs/testing.md). What
else counts as not breaking anything: [CONTRIBUTING.md](CONTRIBUTING.md).

## Contributing

Contributions are welcome, as long as they don't break anything: see
[CONTRIBUTING.md](CONTRIBUTING.md).

## License

Hearthward's code and art are released under the [MIT License](LICENSE): anyone may use,
copy, change, share and sell them, as long as the copyright and license notice stays with
them.

It's built with [Godot Engine](https://godotengine.org) and
[godot-cpp](https://github.com/godotengine/godot-cpp), both also under the MIT License, and
its Windows build with the MinGW-w64 runtime; see
[THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md). Every build `tools/export.sh` makes carries
the game's LICENSE, those notices, and `ENGINE-LICENSES.txt`: the engine's license and those
of the libraries built into it, written by `tools/engine_notices.gd` from the pinned engine
itself.
