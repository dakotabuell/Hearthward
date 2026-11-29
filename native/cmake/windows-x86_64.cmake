# Cross-compiles the native core for 64-bit Windows with MinGW-w64, from Linux:
#
#   native/build.sh windows-x86_64
#
# On Debian or Ubuntu: apt install g++-mingw-w64-x86-64-win32. It's GCC and libstdc++, as the
# Linux build is, so the core does its sums the same way on both. godot-cpp links the C++
# runtime in statically (GODOTCPP_USE_STATIC_CPP), so the library needs no MinGW DLLs beside
# it. The win32 thread model is enough: the core starts no threads.
set(CMAKE_SYSTEM_NAME Windows)
set(CMAKE_SYSTEM_PROCESSOR x86_64)

find_program(CMAKE_CXX_COMPILER NAMES x86_64-w64-mingw32-g++-win32 x86_64-w64-mingw32-g++ REQUIRED)
find_program(CMAKE_C_COMPILER NAMES x86_64-w64-mingw32-gcc-win32 x86_64-w64-mingw32-gcc REQUIRED)
find_program(CMAKE_RC_COMPILER NAMES x86_64-w64-mingw32-windres)
