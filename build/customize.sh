#!/bin/bash
# Turns the Debian base into KeraOS.  usage: customize.sh <rootfs> <bin dir> <build number>
set -e
cd "$(dirname "$0")/.."; R=$1; B=$2; N=$3
# CHANNEL=alpha|beta|rc|release and STAGE=1 (for Beta 1) set the label under the name on the boot screen, and About
CH=${CHANNEL:-beta}; ST=${STAGE-1}; case $CH in alpha) CHN=" Alpha";; beta) CHN=" Beta";; rc) CHN=" Release Candidate";; *) CH=release; CHN=""; ST="";; esac
[ -n "$ST" ] && CHN="$CHN $ST"
cp -a rootfs/. "$R/"
PT="$R/usr/share/plymouth/themes/keraos"; [ -f "$PT/label-$CH.png" ] && mv "$PT/label-$CH.png" "$PT/label.png"; rm -f "$PT"/label-*.png
install -m755 $B/kera-face "$R/usr/lib/keraos/kera-face"; install -Dm644 -t "$R/usr/share/keraos/face" face/models/*
chown -R root:root "$R"/etc/{sysctl.d,sudoers.d,polkit-1,pam.d,systemd,xdg,udev,NetworkManager,plymouth,calamares,tmpfiles.d} "$R"/usr/share/{keraos,doc/keraos,konsole,color-schemes,plymouth/themes/keraos,fonts/truetype/keraos,kwin/effects/kera_motion,kxmlgui5/konsole,initramfs-tools} "$R/etc/grub.d" "$R/usr/lib/keraos" "$R/usr/bin/kera-session"
find "$R/usr/lib/keraos" -name __pycache__ -exec rm -rf {} +
chown root:root "$R" "$R"/{etc,usr,usr/bin,usr/lib,usr/share,usr/share/applications} "$R"/usr/share/applications/kera-*
chmod 755 "$R"; chmod 440 "$R/etc/sudoers.d/keraos-live"
install -m755 $B/kera-shell $B/kera-app $B/kera-scene "$R/usr/bin/"
install -Dm644 $B/org.keraos.decoration.so "$R/usr/lib/x86_64-linux-gnu/qt6/plugins/org.kde.kdecoration3/org.keraos.decoration.so"
install -Dm644 $B/kera_glass.so "$R/usr/lib/x86_64-linux-gnu/qt6/plugins/kwin/effects/plugins/kera_glass.so"; C0="chroot $R"; $C0 readlink -f /usr/lib/x86_64-linux-gnu/libkwin.so.6 > "$R/usr/share/keraos/glass-kwin"
echo "{\"version\":\"2\",\"build\":$N,\"codename\":\"Horizon\",\"channel\":\"$CH\",\"stage\":\"$ST\"}" > "$R/usr/share/keraos/build.json"
ln -sfn /usr/sbin/rmt-tar "$R/etc/alternatives/rmt" 2>/dev/null || true
# identity
rm -f "$R/etc/os-release"; cat > "$R/usr/lib/os-release" <<O
PRETTY_NAME="KeraOS 2 (Horizon)$CHN"
NAME="KeraOS"
VERSION_ID="2"
VERSION="2 (Horizon)$CHN"
VERSION_CODENAME=forky
KERAOS_CODENAME=horizon
BUILD_ID=$N
ID=keraos
ID_LIKE=debian
LOGO=keraos
O
ln -s ../usr/lib/os-release "$R/etc/os-release"
echo keraos > "$R/etc/hostname"; printf '127.0.0.1 localhost\n127.0.1.1 keraos\n::1 localhost ip6-localhost ip6-loopback\n' > "$R/etc/hosts"
printf 'KeraOS 2 Horizon \\n \\l\n' > "$R/etc/issue"; : > "$R/etc/motd"
rm -f "$R"/usr/share/applications/display-im*.desktop "$R"/usr/share/applications/{calamares,calamares-install-debian,install-debian}.desktop* "$R"/etc/xdg/autostart/calamares-desktop-icon.desktop
for f in "$R"/usr/share/applications/org.kde.kwrite.desktop; do [ -f "$f" ] && sed -i '0,/^\[Desktop Entry\]/s//[Desktop Entry]\nNoDisplay=true/' "$f"; done
rm -f "$R"/etc/kera-installed; rm -rf "$R/etc/keraos"
for c in fastfetch neofetch; do ln -sf kfetch "$R/usr/bin/$c"; done
echo 'en_US.UTF-8 UTF-8
it_IT.UTF-8 UTF-8' > "$R/etc/locale.gen"; echo 'LANG=en_US.UTF-8' > "$R/etc/default/locale"
ln -sfn /usr/share/zoneinfo/Europe/Rome "$R/etc/localtime"; echo Europe/Rome > "$R/etc/timezone"
printf 'XKBMODEL="pc105"\nXKBLAYOUT="it"\nXKBVARIANT=""\nXKBOPTIONS=""\nBACKSPACE="guess"\n' > "$R/etc/default/keyboard"
rm -f "$R/etc/resolv.conf"; : > "$R/etc/resolv.conf"; : > "$R/etc/machine-id"; rm -f "$R/var/lib/dbus/machine-id"
printf 'vmd\ni915\namdgpu\nvirtio_gpu\nbochs\nvmwgfx\n' >> "$R/etc/initramfs-tools/modules"; sort -u -o "$R/etc/initramfs-tools/modules" "$R/etc/initramfs-tools/modules"
sed -i 's/^MODULES=.*/MODULES=most/; s/^COMPRESS=.*/COMPRESS=zstd/' "$R/etc/initramfs-tools/initramfs.conf"
C="env -i HOME=/root PATH=/usr/sbin:/usr/bin:/sbin:/bin LANG=C.UTF-8 DEBIAN_FRONTEND=noninteractive chroot $R"
mount --bind /proc "$R/proc"; mount --rbind /dev "$R/dev"; mount -t sysfs sys "$R/sys"
trap 'umount "$R/proc" "$R/sys"; umount -Rl "$R/dev"' EXIT
$C locale-gen >/dev/null
$C id kera >/dev/null 2>&1 || $C useradd -m -s /bin/bash -c "" kera
for g in sudo video audio render input netdev bluetooth plugdev lp lpadmin dialout; do $C getent group $g >/dev/null && $C usermod -aG $g kera; done
$C passwd -d kera >/dev/null; $C passwd -l root >/dev/null
$C systemctl set-default graphical.target >/dev/null 2>&1; $C systemctl enable keraos-session NetworkManager bluetooth power-profiles-daemon systemd-timesyncd >/dev/null 2>&1
# printing starts when something is printed; printers on the network and on USB are found by themselves
$C systemctl disable cups.service >/dev/null 2>&1; $C systemctl enable cups.socket cups.path avahi-daemon.socket >/dev/null 2>&1
$C systemctl mask getty@tty1 NetworkManager-wait-online systemd-networkd-wait-online apt-daily.timer apt-daily-upgrade.timer man-db.timer >/dev/null 2>&1
$C systemctl enable kera-memory.service >/dev/null 2>&1; $C systemctl --global disable filter-chain.service >/dev/null 2>&1 # a second PipeWire that does nothing here
$C /usr/lib/keraos/after-update kera >/dev/null 2>&1; rm -rf "$R"/var/lib/clamav/*
$C systemctl --global enable pipewire.socket pipewire-pulse.socket wireplumber >/dev/null 2>&1
$C fc-cache -f; $C update-desktop-database -q; $C update-mime-database /usr/share/mime
$C sudo -u kera env HOME=/home/kera xdg-user-dirs-update; $C sudo -u kera kbuildsycoca6 >/dev/null 2>&1 || true
# keep everything the shell links against, even if someone runs apt autoremove
$C sh -c 'for b in /usr/bin/kera-shell /usr/bin/kera-app /usr/bin/kera-scene; do ldd $b; done | awk "/=> \\//{print \$3}" | sort -u | xargs -r readlink -f | xargs -r dpkg -S 2>/dev/null | cut -d: -f1 | sort -u | xargs -r apt-mark manual' >/dev/null; $C apt-mark manual libkf6config-bin >/dev/null
$C plymouth-set-default-theme keraos; $C update-initramfs -u 2>&1 | grep -v 'Possible missing' | tail -2
# a base-files update would put the Debian name back
$C apt-mark hold base-files >/dev/null
install -Dm644 build/update.pub "$R/usr/share/keraos/update.pub"; install -Dm644 build/news.json "$R/usr/share/keraos/news.json"; install -Dm644 LICENSE "$R/usr/share/doc/keraos/LICENSE"
# every source package in this build, with its exact download page
{ echo "Source code of the open source software in KeraOS 2, build $N"; echo; echo "package | source package | source version | download page"
  $C dpkg-query -W -f='${binary:Package}|${source:Package}|${source:Version}|${Maintainer}\n' | sort -u | awk -F'|' '{ v=$3; gsub(/\+/,"%2B",v); s=$2; gsub(/\+/,"%2B",s); u=(tolower($4) ~ /mozilla/ || $2 ~ /^firefox$/) ? "https://archive.mozilla.org/pub/firefox/releases/" : "https://snapshot.debian.org/package/" s "/" v "/"; print $1" | "$2" | "$3" | "u; if ($2=="linux-signed-amd64") { k=$3; sub(/\+[0-9]+$/,"",k); r=$3; sub(/^.*\+/,"",r); print $1" | linux | "k"-"r" | https://snapshot.debian.org/package/linux/"k"-"r"/" } }'
  [ -f "$R/usr/lib/proton/version" ] && { v=$(cut -d" " -f2 "$R/usr/lib/proton/version"); echo; echo "proton | $v | not a Debian package | https://github.com/GloriousEggroll/proton-ge-custom/tree/$v"; }
} > "$R/usr/share/doc/keraos/SOURCES.txt"
# trim what a desktop PC never needs
rm -rf "$R"/usr/share/{wallpapers,breeze-wallpaper,mime/packages/*.bak} "$R"/usr/share/icons/Breeze_Light "$R"/var/cache/apt/*.bin "$R"/var/lib/apt/lists/* "$R"/var/log/*.log "$R"/var/log/apt "$R"/tmp/* "$R"/usr/share/man/*
find "$R/usr/share/locale" -mindepth 1 -maxdepth 1 -type d ! -name 'en*' ! -name 'it*' ! -name 'de*' ! -name 'fr*' ! -name 'es*' ! -name 'pt*' -exec rm -rf {} +
