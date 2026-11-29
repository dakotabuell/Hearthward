#!/usr/bin/env bash
# Export a release build. Used by CI and for local builds.
#
#   tools/export.sh macos          -> build/dist/Hearthward-<version>-macos.zip
#   tools/export.sh linux-x86_64   -> build/dist/Hearthward-<version>-linux-x86_64.tar.gz
#   tools/export.sh linux-arm64    -> build/dist/Hearthward-<version>-linux-arm64.tar.gz
#   tools/export.sh windows-x86_64 -> build/dist/Hearthward-<version>-windows-x86_64.zip
#
# The version is the game's (tools/version.sh), which Godot also writes into the macOS app and
# the Windows executable. tools/package.sh then makes installers from these exports.
# Each build carries the game's LICENSE, THIRD-PARTY-NOTICES.md and ENGINE-LICENSES.txt (the
# engine's license and those of the libraries built into it: tools/engine_notices.gd), and
# the Windows build the MinGW-w64 runtime's notices, for the native core it's compiled with.
# Linux and Windows builds need the native core built for them first (native/build.sh).
#
# Runs Godot through tools/godot.sh, so install it first with tools/install-godot.sh.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tag="$(tr -d '[:space:]' < "$root/.godot-version")"
godot="$root/tools/godot.sh"
name="Hearthward"
version="$("$root/tools/version.sh")"
target="${1:-}"

case "$target" in
  macos)          preset="macOS";          out="build/dist/$name-$version-macos.zip" ;;
  linux-x86_64)   preset="Linux x86_64";   out="build/linux-x86_64/$name.x86_64" ;;
  linux-arm64)    preset="Linux arm64";    out="build/linux-arm64/$name.arm64" ;;
  windows-x86_64) preset="Windows x86_64"; out="build/windows-x86_64/$name.exe" ;;
  *) echo "usage: $0 macos|linux-x86_64|linux-arm64|windows-x86_64" >&2; exit 2 ;;
esac

# Export templates only work with the exact editor version they were built for.
godot_version="$("$godot" --version)"
if [[ "$godot_version" != "${tag/-/.}."* ]]; then
  echo "This project is pinned to Godot $tag (.godot-version), but found $godot_version." >&2
  exit 1
fi

cd "$root"
rm -f "$out"
if [[ "$target" != macos ]]; then
  rm -rf "$(dirname "$out")"  # Everything in it goes in the archive.
fi
mkdir -p "$(dirname "$out")" build/dist
touch build/.gdignore  # Keep Godot from scanning build output as project files.

"$godot" --headless --import
"$godot" --headless --export-release "$preset" "$out"
if [[ ! -s "$out" ]]; then
  echo "Export failed: $out was not created." >&2
  exit 1
fi

# The licenses that travel with the game.
notices="build/notices"
rm -rf "$notices" && mkdir -p "$notices"
cp LICENSE THIRD-PARTY-NOTICES.md "$notices/"
"$godot" --headless --script tools/engine_notices.gd -- "$notices/ENGINE-LICENSES.txt"
licenses=(LICENSE THIRD-PARTY-NOTICES.md ENGINE-LICENSES.txt)
if [[ "$target" == windows-* ]]; then
  cp native/COPYING.MinGW-w64-runtime.txt "$notices/"
  licenses+=(COPYING.MinGW-w64-runtime.txt)
fi

case "$target" in
  linux-*)
    # The executable, with the native core's library that Godot exports beside it, and the
    # licenses. A tarball keeps the executable bit, which zip downloads can lose.
    cp "${licenses[@]/#/$notices/}" "$(dirname "$out")/"
    (cd "$(dirname "$out")" && tar -czf "$root/build/dist/$name-$version-$target.tar.gz" -- *)
    echo "Built build/dist/$name-$version-$target.tar.gz"
    ;;
  windows-*)
    # The game, its console version (the same game, its output shown in a terminal), the
    # native core's library that Godot exports beside them, and the licenses.
    cp "${licenses[@]/#/$notices/}" "$(dirname "$out")/"
    python3 - "build/dist/$name-$version-$target.zip" "$(dirname "$out")" <<'EOF'
import os, sys, zipfile
archive, folder = sys.argv[1], sys.argv[2]
with zipfile.ZipFile(archive, "w", zipfile.ZIP_DEFLATED) as z:
    for name in sorted(os.listdir(folder)):
        z.write(os.path.join(folder, name), name)
EOF
    echo "Built build/dist/$name-$version-$target.zip"
    ;;
  macos)
    # Beside the app in the zip.
    python3 - "$out" "${licenses[@]/#/$notices/}" <<'EOF'
import os, sys, zipfile
with zipfile.ZipFile(sys.argv[1], "a", zipfile.ZIP_DEFLATED) as archive:
    for path in sys.argv[2:]:
        archive.write(path, os.path.basename(path))
EOF
    echo "Built $out"
    if [[ "$(uname)" == Darwin ]]; then
      # Unpack the app next to the zip so it can be launched straight from Finder.
      rm -rf build/macos && mkdir -p build/macos
      ditto -x -k "$out" build/macos
      echo "Unpacked to build/macos/"
    fi
    ;;
esac
