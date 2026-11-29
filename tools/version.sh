#!/usr/bin/env bash
# Prints the game's version: application/config/version in project.godot (Project Settings >
# Application > Config > Version), such as 0.1.0. tools/export.sh and tools/package.sh name
# the builds and installers by it, Godot writes it into them, and a release's tag must match
# it (docs/ci.md). It must be three numbers (major, minor, patch), as Windows and macOS need.
#
#   tools/version.sh
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
version="$(sed -n 's/^config\/version="\(.*\)"$/\1/p' "$root/project.godot")"
if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo "project.godot's application/config/version is \"$version\", not three numbers such as 0.1.0." >&2
  exit 1
fi
echo "$version"
