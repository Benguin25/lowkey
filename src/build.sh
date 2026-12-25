#!/bin/sh
# Needs mingw-w64 (Linux/WSL: apt install g++-mingw-w64-x86-64; Windows: MSYS2)
set -e
cd "$(dirname "$0")"
P=x86_64-w64-mingw32-
command -v ${P}windres >/dev/null || P=
${P}windres lowkey.rc -O coff -o lowkey.res
${P}g++ -std=c++17 -DUNICODE -Os -s -municode -mwindows -static -fno-exceptions -fno-rtti -ffunction-sections -fdata-sections -Wl,--gc-sections -Wall -Wno-cast-function-type \
  lowkey.cpp lowkey.res -o ../Lowkey.exe \
  -ld2d1 -ldwrite -ld3d11 -ldxgi -lmfplat -lmfreadwrite -lmfuuid -lwindowscodecs -lole32 -loleaut32 -luuid -lpropsys -lshell32 -lcomdlg32 -ldwmapi -lwtsapi32 -lksuser -ladvapi32 -lgdi32 -luser32
rm lowkey.res
ls -l ../Lowkey.exe
