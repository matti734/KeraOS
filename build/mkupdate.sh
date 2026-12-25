#!/bin/bash
# Makes a signed KeraOS update from finished system trees.
# usage: mkupdate.sh <file name without .kup> <oldest build it can be installed on> <secret key> <out dir> <new tree> <old tree>...
# It holds every KeraOS file that differs from any of the old trees, so one update fits all of them.
#   KeraOS-2-beta1-4127    seen by kera-check: a fix for people on Beta 1, an offer for people on Alpha
#   KeraOS-2-update-3191   the old name, the only one that build 3172 looks for
# Get a tree from an ISO with: unsquashfs -d <tree> live/filesystem.squashfs. Upload the .kup and .kup.minisig to the release.
set -e
NAME=$1; FROM=$2; K=$3; O=$4; Z=$5; shift 5; T=$(mktemp -d); trap 'rm -rf $T' EXIT; mkdir -p $T/files "$O"
python3 -Ic 'import json,sys; d=json.load(open(sys.argv[1])); d["from"]=int(sys.argv[2]); json.dump(d,open(sys.argv[3],"w"))' "$Z/usr/share/keraos/build.json" $FROM $T/build.json
# only KeraOS's own files: everything else comes from Debian through apt
Q=usr/lib/x86_64-linux-gnu/qt6/plugins
P="usr/bin/kera-shell usr/bin/kera-app usr/bin/kera-scene usr/bin/kera-session usr/bin/kfetch usr/lib/keraos usr/lib/os-release usr/share/keraos usr/share/doc/keraos usr/share/kwin/effects/kera_motion usr/share/kxmlgui5 usr/share/color-schemes usr/share/konsole usr/share/fonts/truetype/keraos usr/share/icons/KeraCursor usr/share/plymouth/themes/keraos $Q/org.kde.kdecoration3/org.keraos.decoration.so $Q/kwin/effects/plugins/kera_glass.so usr/share/initramfs-tools/scripts/local-premount/kera-undo usr/share/initramfs-tools/hooks/kera-undo etc/grub.d/41_keraos etc/xdg/kwinrc etc/xdg/mimeapps.list etc/tmpfiles.d/keraos-memory.conf etc/systemd/journald.conf.d etc/sysctl.d/90-keraos.conf etc/pam.d/keraos-lock etc/pam.d/keraos-session"
list() { (cd "$1" && for p in $P $(ls usr/share/applications/kera-*.desktop etc/systemd/system/{kera,keraos}-*.{service,socket,timer,path} etc/systemd/user/kera-*.{service,path} 2>/dev/null); do [ -d $p ] && find $p -type f -o -type l || { [ -e $p ] && echo $p; } || true; done) | grep -vE 'kera-install|/installer/|kera-debug' | sort -u; }
same() { [ "$(readlink "$1" 2>/dev/null)" = "$(readlink "$2" 2>/dev/null)" ] && cmp -s "$1" "$2"; }
list "$Z" > $T.new
while read -r f; do for A in "$@"; do same "$A/$f" "$Z/$f" || { (cd "$Z" && cp -a --parents "$f" $T/files/); break; }; done; done < $T.new
for A in "$@"; do list "$A"; done | sort -u | comm -23 - $T.new | sed 's#^#/#' > $T/remove; rm $T.new
# packages that are new here and were asked for, not the libraries they bring along
auto() { python3 -Ic 'import re,sys
t=open(sys.argv[1]).read()
print("\n".join(sorted(set(re.findall(r"^Package: (\S+)\n(?:(?!\n).*\n)*?Auto-Installed: 1",t,re.M)))))' "$1/var/lib/apt/extended_states" 2>/dev/null; }
pk() { awk '/^Package:/{p=$2}/^Status: install ok installed/{print p}' "$1/var/lib/dpkg/status" | sort -u; }
for A in "$@"; do comm -13 <(pk "$A") <(pk "$Z"); done | sort -u | comm -23 - <(auto "$Z") | grep -vE '^(calamares|live-boot|linux-image-[0-9])' > $T/packages || true
grep -qE 'plymouth|initramfs' <(cd $T/files && find . -type f) && I=1 || I=
printf '#!/bin/sh\nKERA_INITRD=%s exec /usr/lib/keraos/after-update\n' "$I" > $T/post; chmod 755 $T/post
F="$O/$NAME.kup"; tar -C $T --use-compress-program='zstd -19 -T0' --sort=name --owner=0 --group=0 -cf "$F" .
minisign -Sm "$F" -s "$K" -t "$NAME" -c "KeraOS update"
echo "packages: $(tr '\n' ' ' < $T/packages)"; echo "removed: $(tr '\n' ' ' < $T/remove)"; tar --zstd -tvf "$F" | awk '{print $3,$6}' | sort -rn | head -${SHOW:-8}; ls -la "$F" "$F.minisig"
