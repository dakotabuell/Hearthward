#!/usr/bin/env bash
# Builds the simulation's native core (a GDExtension), debug and release, into bin/, where the
# game loads it from. Needs CMake and a C++17 compiler.
#
#   native/build.sh                   for this machine
#   native/build.sh windows-x86_64    for 64-bit Windows, cross-compiled with MinGW-w64
#                                     (cmake/windows-x86_64.cmake; CI builds Windows this way)
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
case "${1:-}" in
  "")
    build="$here/build"
    cross=() ;;
  windows-x86_64)
    build="$here/build/windows-x86_64"
    cross=(-DCMAKE_TOOLCHAIN_FILE="$here/cmake/windows-x86_64.cmake") ;;
  *) echo "usage: $0 [windows-x86_64]" >&2; exit 2 ;;
esac

for target in template_debug template_release; do
  cmake -S "$here" -B "$build/$target" -DGODOTCPP_TARGET="$target" -DCMAKE_BUILD_TYPE=Release ${cross[@]+"${cross[@]}"}
  cmake --build "$build/$target" --parallel
done
