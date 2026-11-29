#!/usr/bin/env bash
# Run this project with its pinned Godot editor (installed by tools/install-godot.sh).
#
#   tools/godot.sh -e                     open the project in the Godot editor
#   tools/godot.sh                        run the game
#   tools/godot.sh --headless --import    import the project without opening a window
#
# Set GODOT to use another Godot binary of the same version instead.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tag="$(tr -d '[:space:]' < "$root/.godot-version")"
dir="$root/.godot-editor/$tag"

if [[ -n "${GODOT:-}" ]]; then
  editor="$GODOT"
elif [[ "$(uname -s)" == Darwin ]]; then
  editor="$dir/Godot.app/Contents/MacOS/Godot"
else
  editor="$dir/godot"
fi

if [[ ! -x "$editor" ]]; then
  echo "Godot $tag is not installed. Run tools/install-godot.sh first." >&2
  exit 1
fi

exec "$editor" --path "$root" "$@"
