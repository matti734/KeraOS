#!/bin/bash
# SPDX-License-Identifier: GPL-3.0-only
# Downloads GE-Proton from Flathub and trims it for a system without 32-bit libraries. usage: fetch-proton.sh <out dir>
set -e
O=$1; T=$(mktemp -d); trap 'rm -rf "$T"' EXIT; N=com.valvesoftware.Steam.CompatibilityTool.Proton-GE
export XDG_DATA_HOME=$T; flatpak --user remote-add flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak --user install -y --noninteractive --no-related --no-deps flathub runtime/$N/x86_64/stable
rm -rf "$O"; mkdir -p "$O"; cp -a "$T"/flatpak/runtime/$N/x86_64/stable/active/files/. "$O/"; cd "$O"
rm -rf files/lib/i386-linux-gnu files/lib/wine/i386-unix files/lib/pkgconfig files/lib/cmake files/lib/*-w64-mingw32 share .ref proton_3.7_tracked_files
# 32-bit programs run in Wine's WoW64 mode, but Proton still looks for its 64-bit loader in this folder
mkdir files/lib/wine/i386-unix; ln -s ../x86_64-unix/wine64 ../x86_64-unix/wine64-preloader files/lib/wine/i386-unix/
find files/lib -path '*x86_64-windows*' -type f -print0 | xargs -0 -P2 -n40 x86_64-w64-mingw32-strip 2>/dev/null || true
find files/lib -path '*i386-windows*' -type f -print0 | xargs -0 -P2 -n40 i686-w64-mingw32-strip 2>/dev/null || true
chmod -R u+w,go-w .; chown -R root:root .
