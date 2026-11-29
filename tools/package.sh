#!/usr/bin/env bash
# Package an exported build (tools/export.sh) as an installer, in build/dist/:
#
#   tools/package.sh windows-x86_64 -> Hearthward-<version>-windows-x86_64-setup.exe, an installer
#                                      (needs NSIS's makensis: apt install nsis, brew install makensis)
#   tools/package.sh linux-x86_64   -> hearthward_<version>_amd64.deb, a Debian/Ubuntu package
#   tools/package.sh linux-arm64    -> hearthward_<version>_arm64.deb (both need Linux: dpkg-deb, readelf)
#   tools/package.sh macos          -> Hearthward-<version>-macos.dmg, a disk image to drag the
#                                      app from to Applications (needs macOS: hdiutil)
#
# The version is the game's (tools/version.sh). Each installs the same files as the export's
# archive holds, licenses included. Packaging needs no Godot, so CI packages the macOS build on
# a Mac from the archive it exported on Linux (docs/ci.md).
set -euo pipefail
umask 022

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
version="$("$root/tools/version.sh")"
name="Hearthward"
package="hearthward"
homepage="https://github.com/dakotabuell/Hearthward"
target="${1:-}"

need() {
  if ! command -v "$1" >/dev/null; then
    echo "Packaging $target needs $1 ($2)." >&2
    exit 1
  fi
}

exported() {
  if [[ ! -e "$1" ]]; then
    echo "No export to package: $1 is missing. Run tools/export.sh $target first." >&2
    exit 1
  fi
}

# --- Windows: an NSIS installer (packaging/windows/hearthward.nsi) ------------------------------
windows() {
  local src="build/windows-x86_64" out="build/dist/$name-$version-windows-x86_64-setup.exe"
  exported "$src/$name.exe"
  need makensis "NSIS: apt install nsis, or brew install makensis"
  # The files to install, and to remove again when uninstalling, listed for the script.
  local lists="build/nsis"
  rm -rf "$lists" && mkdir -p "$lists"
  : > "$lists/install.nsh"
  : > "$lists/uninstall.nsh"
  local path file
  for path in "$src"/*; do
    file="$(basename "$path")"
    printf 'File "%s"\n' "$root/$path" >> "$lists/install.nsh"
    printf 'Delete "$INSTDIR\\%s"\n' "$file" >> "$lists/uninstall.nsh"
  done
  sed 's/$/\r/' "$src/LICENSE" > "$lists/LICENSE.txt"  # Windows line endings, for its license page.
  rm -f "$out"
  makensis -V2 -DVERSION="$version" -DOUTFILE="$root/$out" -DICON="$root/packaging/windows/hearthward.ico" \
    -DLISTS="$root/$lists" packaging/windows/hearthward.nsi
  echo "Built $out"
}

# --- Linux: a Debian package ---------------------------------------------------------------------
# The game goes in /opt/hearthward, beside the native core's library, as it's exported, with the
# command hearthward to run it, a menu entry and icon, and the licenses in
# /usr/share/doc/hearthward. It needs the version of the C library its executables were built
# against, and recommends what Godot loads as it runs, for graphics, sound and input.
linux() {
  local arch="${target#linux-}" deb_arch
  case "$arch" in
    x86_64) deb_arch=amd64 ;;
    arm64) deb_arch=arm64 ;;
  esac
  local src="build/$target" exe="$name.$arch" out="build/dist/${package}_${version}_${deb_arch}.deb"
  exported "$src/$exe"
  need dpkg-deb "Debian's packaging tool: build on Debian or Ubuntu"
  need readelf "binutils: apt install binutils"
  local stage="build/deb/$target"
  rm -rf "$stage"
  local opt="$stage/opt/$package" doc="$stage/usr/share/doc/$package"
  install -d "$stage/DEBIAN" "$opt" "$stage/usr/bin" "$stage/usr/share/applications" \
    "$stage/usr/share/icons/hicolor/scalable/apps" "$doc"
  install -m 755 "$src/$exe" "$opt/$exe"
  local libraries=("$src"/*.so)
  install -m 644 "${libraries[@]}" "$opt/"
  ln -s "/opt/$package/$exe" "$stage/usr/bin/$package"
  install -m 644 packaging/linux/hearthward.desktop "$stage/usr/share/applications/$package.desktop"
  install -m 644 icon.svg "$stage/usr/share/icons/hicolor/scalable/apps/$package.svg"
  install -m 644 "$src/THIRD-PARTY-NOTICES.md" "$src/ENGINE-LICENSES.txt" "$doc/"
  {
    echo "Hearthward"
    echo "Source: $homepage"
    echo
    echo "The game is released under the MIT License, below. It's built with Godot Engine and"
    echo "godot-cpp, under the MIT License too: see THIRD-PARTY-NOTICES.md here, and"
    echo "ENGINE-LICENSES.txt for the libraries built into the engine."
    echo
    cat "$src/LICENSE"
  } > "$doc/copyright"
  chmod 644 "$doc/copyright"
  # The newest C library version any of the executables asks for.
  local glibc
  glibc="$(readelf -V "$src/$exe" "${libraries[@]}" | grep -o 'GLIBC_[0-9.]*' | sed 's/GLIBC_//' | sort -uV | tail -1)"
  cat > "$stage/DEBIAN/control" <<EOF
Package: $package
Version: $version
Architecture: $deb_arch
Maintainer: The Hearthward contributors <$homepage>
Installed-Size: $(du -sk --exclude=DEBIAN "$stage" | cut -f1)
Depends: libc6 (>= $glibc)
Recommends: libgl1, libx11-6, libxcursor1, libxext6, libxi6, libxinerama1, libxrandr2, libxrender1, libxkbcommon0, libwayland-client0, libwayland-cursor0, libwayland-egl1, libasound2t64 | libasound2, libpulse0, libfontconfig1, libdbus-1-3, libudev1
Section: games
Priority: optional
Homepage: $homepage
Description: sandbox where civilizations rise and fall, to watch
 Hearthward is a 2D sandbox about the long story of the land and its peoples.
 Bands of hunter-gatherers round their campfires forage, hunt and fish, learn
 new ways, settle, farm and herd, and grow into villages, kingdoms and
 seafaring peoples on a world made from a seed, while a chronicle tells their
 story. You don't play it; you watch, follow anyone, and look into any town.
EOF
  rm -f "$out"
  dpkg-deb --build --root-owner-group "$stage" "$out"
  echo "Built $out"
}

# --- macOS: a disk image -------------------------------------------------------------------------
# The app, an alias of Applications to drag it to, and the licenses in a folder of their own.
macos() {
  local zip="build/dist/$name-$version-macos.zip" out="build/dist/$name-$version-macos.dmg"
  exported "$zip"
  need hdiutil "macOS"
  local stage="build/dmg"
  rm -rf "$stage" && mkdir -p "$stage/unpacked" "$stage/image/Licenses"
  ditto -x -k "$zip" "$stage/unpacked"
  mv "$stage/unpacked/$name.app" "$stage/image/"
  mv "$stage/unpacked/"* "$stage/image/Licenses/"
  ln -s /Applications "$stage/image/Applications"
  rm -f "$out"
  # hdiutil now and then fails for a moment with "Resource busy", on CI runners above all.
  local attempt
  for attempt in 1 2 3 4 5; do
    if hdiutil create -volname "$name" -srcfolder "$stage/image" -fs HFS+ -format UDZO -ov "$out"; then
      break
    fi
    if ((attempt == 5)); then
      echo "hdiutil couldn't make the disk image." >&2
      exit 1
    fi
    sleep 5
  done
  hdiutil verify -quiet "$out"
  echo "Built $out"
}

cd "$root"
mkdir -p build/dist
case "$target" in
  windows-x86_64) windows ;;
  linux-x86_64 | linux-arm64) linux ;;
  macos) macos ;;
  *) echo "usage: $0 windows-x86_64|linux-x86_64|linux-arm64|macos" >&2; exit 2 ;;
esac
