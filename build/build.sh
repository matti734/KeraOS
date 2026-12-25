#!/bin/bash
# Full build. usage: build.sh <build number>   needs: $KW/root (bootstrap.sh), $KW/bin (compiled), $SB (signed boot files)
set -e
D=$(cd "$(dirname "$0")" && pwd); N=$1; W=${KW:-/work/h}
umount -R $W/img 2>/dev/null || true; rm -rf $W/iu $W/iw; mkdir -p $W/iu $W/iw $W/img
mount -t overlay overlay -o lowerdir=$W/root,upperdir=$W/iu,workdir=$W/iw $W/img
[ -d $W/proton ] && cp -a $W/proton $W/img/usr/lib/proton # fetch-proton.sh
"$D/customize.sh" $W/img $W/bin $N
if [ -n "$DEBUG" ]; then # test copies only: root shell on the serial port
  printf '[Unit]\nDescription=debug\n[Service]\nExecStart=/bin/bash\nStandardInput=tty\nStandardOutput=tty\nStandardError=tty\nTTYPath=/dev/ttyS0\nRestart=always\nEnvironment=HOME=/root PS1=#\n[Install]\nWantedBy=multi-user.target\n' > $W/img/etc/systemd/system/kera-debug.service
  ln -s ../kera-debug.service $W/img/etc/systemd/system/multi-user.target.wants/kera-debug.service
fi
"$D/mkiso.sh" $W/img $N $W/KeraOS-2-Horizon-build$N.iso
