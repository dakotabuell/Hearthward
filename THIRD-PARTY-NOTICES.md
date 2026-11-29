# Third-party notices

Hearthward is released under the MIT License (see [LICENSE](LICENSE)). It's built on the
two projects below, both also under the MIT License, and its Windows build with the
MinGW-w64 runtime. Their notices must stay with any copy of them: the source keeps them here
and in `native/`, and every build (`tools/export.sh`) carries this file, the game's
LICENSE, and `ENGINE-LICENSES.txt`; the Windows build also carries
`COPYING.MinGW-w64-runtime.txt`.

## Godot Engine

The game runs on the [Godot Engine](https://godotengine.org), which every build includes.

    Copyright (c) 2014-present Godot Engine contributors (see AUTHORS.md).
    Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.

Godot is released under the MIT License (below). The engine is itself built with
third-party libraries (FreeType, ENet, mbed TLS and others), each under its own license.
`tools/export.sh` writes the engine's license and all of theirs, as the pinned engine
reports them, into every build as `ENGINE-LICENSES.txt` (by `tools/engine_notices.gd`).
They're also listed at <https://godotengine.org/license>.

## godot-cpp

The simulation's native core (`native/`) is built with
[godot-cpp](https://github.com/godotengine/godot-cpp), kept in `native/godot-cpp/` with its
license, `native/godot-cpp/LICENSE.md`:

    Copyright (c) 2017-present Godot Engine contributors.

## MinGW-w64 runtime (the Windows build)

The Windows build's native core (`libsimcore.windows.*.dll`) is compiled with
[MinGW-w64](https://www.mingw-w64.org) (`native/cmake/windows-x86_64.cmake`), with its
runtime linked in. Parts of that runtime require their copyright and license notices to go
with the binary: they're in
[native/COPYING.MinGW-w64-runtime.txt](native/COPYING.MinGW-w64-runtime.txt), which the
Windows build carries. GCC's own runtime libraries, linked in too, are under the GCC Runtime
Library Exception, which asks nothing of the game.

## NSIS (the Windows installer)

The Windows installer is made with [NSIS](https://nsis.sourceforge.io)
(`packaging/windows/hearthward.nsi`), whose code in it, zlib compression included, is under
the zlib/libpng License, which asks nothing of the installers it makes. (NSIS's LZMA
compression, under the Common Public License, isn't used.) The installer installs this file
and the other notices with the game.

## The MIT License, as Godot Engine and godot-cpp use it

    Permission is hereby granted, free of charge, to any person obtaining a copy
    of this software and associated documentation files (the "Software"), to deal
    in the Software without restriction, including without limitation the rights
    to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
    copies of the Software, and to permit persons to whom the Software is
    furnished to do so, subject to the following conditions:

    The above copyright notice and this permission notice shall be included in all
    copies or substantial portions of the Software.

    THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
    IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
    FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
    AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
    LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
    OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
    SOFTWARE.
