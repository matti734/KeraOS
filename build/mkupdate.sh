#!/bin/bash
# Makes a signed KeraOS update from two finished system trees.
# usage: mkupdate.sh <version> <build number> <old tree> <new tree> <secret key> <out dir>
# The trees are KeraOS images after customize.sh (unsquashfs the ISO's live/filesystem.squashfs to get one).
# Upload both files it makes to the GitHub release: installed systems find them by name.
set -e
V=$1; N=$2; A=$3; Z=$4; K=$5; O=$6; T=$(mktemp -d); trap 'rm -rf $T' EXIT; mkdir -p $T/files "$O"
cp "$Z/usr/share/keraos/build.json" $T/build.json
# only KeraOS's own files: everything else comes from Debian through apt
P="usr/bin/kera-shell usr/bin/kera-app usr/bin/kera-scene usr/bin/kera-session usr/bin/kfetch usr/lib/keraos usr/lib/os-release usr/share/keraos usr/share/doc/keraos usr/share/kwin/effects/kera_motion usr/share/kxmlgui5 usr/share/color-schemes usr/share/konsole usr/share/fonts/truetype/keraos usr/share/icons/KeraCursor usr/share/plymouth/themes/keraos usr/lib/x86_64-linux-gnu/qt6/plugins/org.kde.kdecoration3/org.keraos.decoration.so usr/share/initramfs-tools/scripts/local-premount/kera-undo usr/share/initramfs-tools/hooks/kera-undo etc/grub.d/41_keraos etc/systemd/system/kera-check.service etc/systemd/system/kera-check.timer etc/xdg/kwinrc etc/xdg/mimeapps.list etc/tmpfiles.d/keraos-memory.conf etc/systemd/system/kera-memory.service etc/systemd/journald.conf.d etc/sysctl.d/90-keraos.conf"
for p in $P $(cd "$Z" && ls usr/share/applications/kera-*.desktop); do
  case $p in *kera-install*) continue;; esac
  [ -e "$Z/$p" ] || continue
  if [ -d "$Z/$p" ]; then (cd "$Z" && find $p -type f -o -type l); else echo $p; fi
done | sort -u | while read -r f; do case $f in *keraos/kera-install|*keraos/installer/*) continue;; esac; cmp -s "$A/$f" "$Z/$f" || (cd "$Z" && cp -a --parents "$f" $T/files/); done
(cd "$A" && for p in $P; do [ -d $p ] && find $p -type f; done) | while read -r f; do [ -e "$Z/$f" ] || echo "/$f"; done > $T/remove
comm -13 <(awk '/^Package:/{print $2}' "$A/var/lib/dpkg/status" | sort -u) <(awk '/^Package:/{print $2}' "$Z/var/lib/dpkg/status" | sort -u) | grep -v '^calamares\|^live-boot\|^linux-image-[0-9]' > $T/packages || true
grep -q plymouth <(cd $T/files && find . -type f) && printf '#!/bin/sh\nupdate-initramfs -u\n' > $T/post && chmod 755 $T/post
F="$O/KeraOS-$V-update-$N.kup"; tar -C $T --zstd --owner=0 --group=0 -cf "$F" .
minisign -Sm "$F" -s "$K" -t "KeraOS $V build $N" -c "KeraOS update"
ls -la "$F" "$F.minisig"
