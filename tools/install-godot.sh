#!/usr/bin/env bash
# Install the Godot version pinned in .godot-version into .godot-editor/ (ignored by git),
# with the export templates this project builds with. Works on macOS and on Linux
# (x86_64, arm64), locally and in CI. Downloads are checked against the release's
# SHA512-SUMS.txt, and anything already installed is skipped.
#
# The editor runs in self-contained mode (the ._sc_ file), so its settings and export
# templates stay inside .godot-editor/ and other Godot installs are left alone.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tag="$(tr -d '[:space:]' < "$root/.godot-version")"  # e.g. 4.7.2-stable
dir="$root/.godot-editor/$tag"
templates_dir="$dir/editor_data/export_templates/${tag/-/.}"
templates=(version.txt macos.zip linux_release.x86_64 linux_release.arm64
  windows_release_x86_64.exe windows_release_x86_64_console.exe)
release_url="https://github.com/godotengine/godot/releases/download/$tag"

case "$(uname -s)-$(uname -m)" in
  Darwin-*)
    asset="Godot_v${tag}_macos.universal.zip"
    editor="$dir/Godot.app/Contents/MacOS/Godot" ;;
  Linux-x86_64 | Linux-amd64)
    asset="Godot_v${tag}_linux.x86_64.zip"
    editor="$dir/godot" ;;
  Linux-aarch64 | Linux-arm64)
    asset="Godot_v${tag}_linux.arm64.zip"
    editor="$dir/godot" ;;
  *) echo "Unsupported platform: $(uname -sm)" >&2; exit 1 ;;
esac

if ! command -v curl >/dev/null || ! command -v unzip >/dev/null; then
  if command -v apt-get >/dev/null && ((EUID == 0)); then
    apt-get update -qq
    DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends \
      ca-certificates curl unzip >/dev/null
  else
    echo "Please install curl and unzip first." >&2
    exit 1
  fi
fi

sha512() {
  if command -v sha512sum >/dev/null; then sha512sum "$1"; else shasum -a 512 "$1"; fi | cut -d' ' -f1
}

# Download one release asset into $dir and verify its checksum.
fetch() {
  local asset=$1 progress=(-sS) expected
  [[ -t 2 ]] && progress=(--progress-bar)
  if [[ ! -f "$dir/SHA512-SUMS.txt" ]]; then
    curl -fsSL --retry 3 -o "$dir/SHA512-SUMS.txt" "$release_url/SHA512-SUMS.txt"
  fi
  echo "Downloading $asset"
  curl -fL --retry 3 "${progress[@]}" -o "$dir/$asset" "$release_url/$asset"
  expected="$(awk -v f="$asset" '$2 == f { print $1 }' "$dir/SHA512-SUMS.txt")"
  if [[ -z "$expected" || "$(sha512 "$dir/$asset")" != "$expected" ]]; then
    rm -f "$dir/$asset"
    echo "Checksum mismatch for $asset; download removed." >&2
    exit 1
  fi
}

mkdir -p "$dir"
touch "$root/.godot-editor/.gdignore" "$dir/._sc_"

if [[ ! -f "$editor" ]]; then
  fetch "$asset"
  if [[ "$(uname -s)" == Darwin ]]; then
    ditto -x -k "$dir/$asset" "$dir"
  else
    unzip -q -o "$dir/$asset" -d "$dir"
    mv "$dir/${asset%.zip}" "$editor"
    chmod +x "$editor"
  fi
  rm "$dir/$asset"
fi

for template in "${templates[@]}"; do
  if [[ ! -f "$templates_dir/$template" ]]; then
    tpz="Godot_v${tag}_export_templates.tpz"
    fetch "$tpz"
    mkdir -p "$templates_dir"
    unzip -q -o -j "$dir/$tpz" "${templates[@]/#/templates/}" -d "$templates_dir"
    rm "$dir/$tpz"
    break
  fi
done

echo "Godot $("$editor" --version) is installed in .godot-editor/$tag"
