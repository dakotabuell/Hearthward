# CI (GitHub Actions)

[`.github/workflows/ci.yml`](../.github/workflows/ci.yml) runs on every push, to any branch
or tag, on pull requests from forks, and when started by hand (**Actions > CI > Run
workflow**). It tests the game, then builds it for every platform, portable and as an
installer, and tests each build the way a player would use it. For a version tag, it then
publishes them as a release.

| Job | Runner | What it does |
| --- | --- | --- |
| `smoke-test (native)` | `ubuntu-24.04` | Builds the native core, runs `tests/smoke_test.tscn` headless |
| `smoke-test (gdscript)` | `ubuntu-24.04` | The same, on GDScript alone (`HEARTHWARD_NATIVE=off`) |
| `linux-x86_64` | `ubuntu-24.04` | Exports the game and starts it; makes the Debian package, installs it, starts the installed game, and removes it |
| `linux-arm64` | `ubuntu-24.04-arm` | The same, on arm64 |
| `windows-x86_64` | `ubuntu-24.04` | Cross-compiles the native core with MinGW-w64, exports the game, and makes its installer with NSIS |
| `windows-test` | `windows-2025` | On Windows: starts the portable build; installs the game silently, checks its shortcuts and its entry in Settings > Apps, starts the installed game, and uninstalls it |
| `macos` | `macos-26` | On a Mac: builds the native core, then exports the universal macOS app as a zip |
| `macos-dmg` | `macos-26` | On a Mac: makes the disk image, opens it, checks the app's signature, and starts the game from it |
| `release` | `ubuntu-24.04` | For a version tag only: publishes the builds as a GitHub release (below) |

The builds run only if both smoke tests pass. Every Linux build of the native core, the smoke
tests' included, is made in an Ubuntu 22.04 container (`native/build.sh linux-portable`), so
what's tested is what ships, and it loads on Linux from 2022 on. Download a run's builds from
its **Artifacts**, on the repository's [Actions](https://github.com/dakotabuell/Hearthward/actions)
page; they're kept for 30 days. A newer push to the same branch cancels the run before it.

Each job that runs Godot sets up with
[`.github/actions/setup`](../.github/actions/setup/action.yml): it installs any missing build
tools, then runs `tools/install-godot.sh`, with `.godot-editor/` (about 550 MB) cached per
runner architecture, so Godot is downloaded again only when `.godot-version`, or the
templates the script installs, change. GitHub's hosted runners, the arm64, Windows and macOS
ones included, are free for public repositories; a private repository's runs use its
account's Actions minutes.

The workflow's steps call the same scripts you run locally (`native/build.sh`,
`tools/export.sh`, `tools/package.sh`, `tools/run-checked.sh`), so a build that works on your
machine works there; see [development.md](development.md#tools).

## Making a release

1. Set the new version, three numbers such as `0.2.0`, in **Project > Project Settings >
   Application > Config > Version** (it's `application/config/version` in `project.godot`),
   and commit it. Godot writes it into the macOS app and the Windows executable, and every
   build is named by it.
2. Tag that commit `v` and the version, and push the tag:

   ```sh
   git tag v0.2.0
   git push origin v0.2.0
   ```

3. CI builds and tests everything as on any push; a tag that doesn't match the version fails
   at once. Once every build has passed, the `release` job publishes a release on the
   repository's [Releases](https://github.com/dakotabuell/Hearthward/releases) page, named
   "Hearthward 0.2.0", with:
   - `Hearthward-<version>-windows-x86_64-setup.exe`, the Windows installer;
   - `Hearthward-<version>-macos.dmg`, the macOS disk image;
   - `hearthward_<version>_amd64.deb` and `_arm64.deb`, the Debian and Ubuntu packages;
   - `Hearthward-<version>-windows-x86_64.zip` and `Hearthward-<version>-linux-<arch>.tar.gz`,
     to run without installing;
   - `SHA256SUMS.txt`, each file's checksum.

   Its notes are [packaging/release-notes.md](../packaging/release-notes.md) (what to download,
   and how to install it), then GitHub's list of the changes since the last release.

Releases stay up for good, and anyone can download them without signing in. If a release
job fails partway, run it again (**Re-run failed jobs**): it replaces the files of a release
that's already there. To take a release back, delete it, and its tag, on GitHub.

## Signing

The builds aren't signed, so Windows SmartScreen and macOS Gatekeeper ask players whether to
trust them the first time (the release notes say how). Signing needs a Windows code-signing
certificate, and for macOS an Apple Developer ID and notarization, which Godot supports; CI
would take them as repository secrets.
