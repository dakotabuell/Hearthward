# CI (GitHub Actions)

[`.github/workflows/ci.yml`](../.github/workflows/ci.yml) runs on every push, to any branch
or tag, on pull requests from forks, and when started by hand (**Actions > CI > Run
workflow**):

| Job              | Runner             | What it does                                                            |
| ---------------- | ------------------ | ----------------------------------------------------------------------- |
| `smoke-test`     | `ubuntu-24.04`     | Builds the native core, runs `tests/smoke_test.tscn` headless           |
| `linux-x86_64`   | `ubuntu-24.04`     | Exports the game, boots it headless, keeps the tarball                  |
| `linux-arm64`    | `ubuntu-24.04-arm` | Same as above, on arm64                                                 |
| `windows-x86_64` | `ubuntu-24.04`     | Cross-compiles the native core with MinGW-w64, exports the game as a zip |
| `windows-boot`   | `windows-2025`     | Boots that build on Windows, headless, through its console version      |
| `macos`          | `ubuntu-24.04`     | Exports the universal macOS app as a zip (Godot exports it from Linux)  |

The build jobs only run if the smoke test passes. Download the builds from the run's
**Artifacts**, on the repository's [Actions](https://github.com/dakotabuell/Hearthward/actions)
page; they're kept for 30 days. A newer push to the same branch cancels the run
before it.

Each job sets up with [`.github/actions/setup`](../.github/actions/setup/action.yml): it
installs any missing build tools, then runs `tools/install-godot.sh`, with `.godot-editor/`
(about 550 MB) cached per runner architecture, so Godot is downloaded again only when
`.godot-version`, or the templates the script installs, change. GitHub's hosted runners, the
arm64 and Windows ones included, are free for public repositories; a private repository's
runs use its account's Actions minutes.

The workflow's steps call the same scripts you run locally (`native/build.sh`,
`tools/export.sh`, `tools/run-checked.sh`), so a build that works on your machine works
there; see [development.md](development.md#tools).
