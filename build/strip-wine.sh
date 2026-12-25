#!/bin/bash
# Removes debug data from Wine's Windows libraries (about 1 GB). usage: strip-wine.sh <rootfs>
D=$1/usr/lib/x86_64-linux-gnu/wine
find $D/x86_64-windows -type f -print0 | xargs -0 -P2 -n40 x86_64-w64-mingw32-strip 2>/dev/null
find $D/i386-windows -type f -print0 | xargs -0 -P2 -n40 i686-w64-mingw32-strip 2>/dev/null
true
