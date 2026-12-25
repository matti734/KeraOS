#!/bin/bash
# usage: mkiso.sh <rootfs> <build number> <output.iso>
# Hybrid ISO: legacy BIOS + UEFI, Secure Boot through Debian's signed shim and GRUB (extracted in $SB).
set -e
cd "$(dirname "$0")/.."; R=$1; N=$2; O=$3; SB=${SB:-/work/sb}; T=$(mktemp -d /work/iso.XXXX); I=$T/iso
mkdir -p $I/live $I/boot/grub/fonts $I/EFI/boot
cp $R/boot/vmlinuz-* $I/live/vmlinuz; cp $R/boot/initrd.img-* $I/live/initrd
echo "KeraOS 2 Horizon, build $N" > $I/keraos-build.txt
mksquashfs $R $I/live/filesystem.squashfs -comp ${COMP:-xz} ${COMP_OPTS--Xbcj x86} -b 1M -noappend -quiet -no-progress -wildcards -e 'proc/*' 'sys/*' 'dev/*' 'run/*' 'tmp/*' 'boot/initrd*' 'root/.cache'
cp build/grub.cfg $I/boot/grub/; cp /usr/share/grub/unicode.pf2 $I/boot/grub/fonts/
# BIOS
printf 'search --no-floppy --set=root --file /keraos-build.txt\nset prefix=($root)/boot/grub\nconfigfile $prefix/grub.cfg\n' > $T/early.cfg
mkdir -p $I/boot/grub/i386-pc; cp /usr/lib/grub/i386-pc/*.{mod,lst} $I/boot/grub/i386-pc/
grub-mkimage -O i386-pc -p /boot/grub -c $T/early.cfg -o $T/core.img biosdisk iso9660 part_msdos part_gpt fat ext2 search search_fs_file configfile normal linux
cat /usr/lib/grub/i386-pc/cdboot.img $T/core.img > $I/boot/grub/bios.img
# UEFI
cp $(find $SB -name shimx64.efi.signed) $I/EFI/boot/bootx64.efi; cp $(find $SB -name gcdx64.efi.signed) $I/EFI/boot/grubx64.efi; cp $(find $SB -name mmx64.efi.signed) $I/EFI/boot/mmx64.efi
mkfs.vfat -C -n KERAEFI $T/efi.img 12288 >/dev/null
mmd -i $T/efi.img ::EFI ::EFI/boot ::EFI/debian ::boot ::boot/grub; mcopy -i $T/efi.img $I/EFI/boot/*.efi ::EFI/boot/
for d in EFI/debian boot/grub; do mcopy -i $T/efi.img $T/early.cfg ::$d/grub.cfg; done; mkdir -p $I/EFI/debian; cp $T/early.cfg $I/EFI/debian/grub.cfg
xorriso -as mkisofs -quiet -R -J -joliet-long -l -iso-level 3 -V KERAOS -o "$O" \
  --grub2-mbr /usr/lib/grub/i386-pc/boot_hybrid.img -partition_offset 16 --mbr-force-bootable \
  -append_partition 2 0xef $T/efi.img -b boot/grub/bios.img -no-emul-boot -boot-load-size 4 -boot-info-table --grub2-boot-info \
  -eltorito-alt-boot -e --interval:appended_partition_2:all:: -no-emul-boot $I
rm -rf $T; ls -la "$O"
