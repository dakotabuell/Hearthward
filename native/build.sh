#!/usr/bin/env bash
# Builds the simulation's native core (a GDExtension), debug and release, into bin/, where the
# game loads it from, and writes the bin/simcore.gdextension that tells Godot it's there.
# Needs CMake and a C++17 compiler.
#
#   native/build.sh                   for this machine
#   native/build.sh linux-portable    for Linux, in an Ubuntu 22.04 container (needs Docker), so
#                                     it needs no newer C library than 22.04's (glibc 2.35) and
#                                     loads on Linux systems from 2022 on, not only ones as new
#                                     as this; CI builds Linux this way, for its tests and builds
#   native/build.sh windows-x86_64    for 64-bit Windows, cross-compiled with MinGW-w64
#                                     (cmake/windows-x86_64.cmake; CI builds Windows this way)
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
case "${1:-}" in
  "")
    build="$here/build"
    cross=() ;;
  linux-portable)
    # The tools are installed as root, then the build runs as whoever ran this, so what it makes
    # is theirs.
    exec docker run --rm -v "$here/..:/src" -w /src -e HOME=/tmp ubuntu:22.04 bash -c "
      set -e
      export DEBIAN_FRONTEND=noninteractive
      apt-get update -qq
      apt-get install -y -qq --no-install-recommends cmake g++ make python3 >/dev/null
      setpriv --reuid=$(id -u) --regid=$(id -g) --clear-groups native/build.sh in-container" ;;
  in-container)
    # (linux-portable, inside its container.)
    build="$here/build/linux-portable"
    cross=() ;;
  windows-x86_64)
    build="$here/build/windows-x86_64"
    cross=(-DCMAKE_TOOLCHAIN_FILE="$here/cmake/windows-x86_64.cmake") ;;
  *) echo "usage: $0 [linux-portable|windows-x86_64]" >&2; exit 2 ;;
esac

# One compile per processor. (Without a number, make starts all of godot-cpp's thousand or
# so at once, which swamps a machine of few cores and little memory, such as a CI runner.)
jobs="$(nproc 2>/dev/null || getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)"

for target in template_debug template_release; do
  cmake -S "$here" -B "$build/$target" -DGODOTCPP_TARGET="$target" -DCMAKE_BUILD_TYPE=Release ${cross[@]+"${cross[@]}"}
  cmake --build "$build/$target" --parallel "$jobs"
done

# The file that tells Godot the core is here and where each platform's library is; Godot loads
# the one for this machine's. Written with the build, not committed.
mkdir -p "$here/../bin"
cat > "$here/../bin/simcore.gdextension" <<'EOF'
[configuration]

entry_symbol = "simcore_library_init"
compatibility_minimum = "4.4"
reloadable = false

[libraries]

macos.debug.arm64 = "res://bin/libsimcore.macos.template_debug.arm64.dylib"
macos.release.arm64 = "res://bin/libsimcore.macos.template_release.arm64.dylib"
linux.debug.x86_64 = "res://bin/libsimcore.linux.template_debug.x86_64.so"
linux.release.x86_64 = "res://bin/libsimcore.linux.template_release.x86_64.so"
linux.debug.arm64 = "res://bin/libsimcore.linux.template_debug.arm64.so"
linux.release.arm64 = "res://bin/libsimcore.linux.template_release.arm64.so"
windows.debug.x86_64 = "res://bin/libsimcore.windows.template_debug.x86_64.dll"
windows.release.x86_64 = "res://bin/libsimcore.windows.template_release.x86_64.dll"
EOF
