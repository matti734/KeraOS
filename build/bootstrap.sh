#!/bin/bash
# KeraOS Horizon: create the Debian 14 (testing) base root filesystem.  usage: bootstrap.sh <rootfs>
set -e
cd "$(dirname "$0")"; R=$1
KEY=${KEY:-/usr/share/keyrings/debian-archive-keyring.gpg}
MOZ=$(mktemp --suffix=.gpg); gpg --dearmor < mozilla.asc > $MOZ; chmod 644 $MOZ
PK=$(tr ' \n' ',,' < packages.txt | sed 's/,,*/,/g;s/,$//')
C="main contrib non-free non-free-firmware"; M=https://deb.debian.org/debian
rm -rf "$R"
mmdebstrap --architectures=amd64 --variant=apt --keyring=$KEY \
  --aptopt='Apt::Install-Recommends "false"' --aptopt='Acquire::Retries "4"' ${https_proxy:+--aptopt="Acquire::https::Proxy \"$https_proxy\""} \
  --dpkgopt='path-exclude=/usr/share/doc/*' --dpkgopt='path-include=/usr/share/doc/*/copyright' --dpkgopt='path-exclude=/usr/share/man/*' --dpkgopt='path-exclude=/usr/share/help/*' \
  --setup-hook='mkdir -p "$1/etc/apt/preferences.d"; printf "Package: firefox*\nPin: origin packages.mozilla.org\nPin-Priority: 1000\n" > "$1/etc/apt/preferences.d/mozilla"' \
  --include="$PK" forky "$R" - <<S
deb [arch=amd64] $M forky $C
deb [arch=amd64] https://security.debian.org/debian-security forky-security $C
deb [arch=amd64 signed-by=$MOZ] https://packages.mozilla.org/apt mozilla main
S
rm -f "$R"/etc/apt/apt.conf.d/99mmdebstrap
cat > "$R/etc/apt/sources.list" <<S
deb $M forky $C
deb https://security.debian.org/debian-security forky-security $C
S
rm -f "$R"/etc/apt/sources.list.d/0*
install -Dm644 $MOZ "$R/etc/apt/keyrings/mozilla.gpg"
echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/mozilla.gpg] https://packages.mozilla.org/apt mozilla main" > "$R/etc/apt/sources.list.d/mozilla.list"
