# Building KeraOS 2 "Horizon"

- `shell/src` C++ backend and the `kera-shell` and `kera-app` programs
- `shell/qml` the whole interface
- `shell/shaders` the 3D wallpapers
- `shell/src/scene.cpp` `kera-scene`, which draws them with the real sun and moon
- `shell/deco` window frame plugin
- `rootfs/` everything copied into the system
- `rootfs/usr/lib/keraos` system scripts: updates, undo, Windows apps, installer steps
- `assets/` programs that draw the wallpapers, icons, cursor and boot screen
- `build/` ISO and update scripts

## Building

As root, on Debian or Ubuntu, with `mmdebstrap`, `squashfs-tools`, `xorriso`, `grub-common`, `grub-pc-bin`, `mtools`, `minisign` and `binutils-mingw-w64`:

1. `export KW=/work/h SB=/work/sb`
2. `build/bootstrap.sh $KW/root` downloads the Debian 14 base
3. `build/strip-wine.sh $KW/root` removes about 1 GB of debug data, and `build/fetch-proton.sh $KW/proton` downloads Proton from Flathub (needs `flatpak`)
4. Compile `shell/` with CMake inside a Debian 14 system, and put `kera-shell`, `kera-app`, `kera-scene` and `org.keraos.decoration.so` in `$KW/bin`
5. Unpack Debian's `shim-signed`, `shim-helpers-amd64-signed` and `grub-efi-amd64-signed` into `$SB`
6. `build/build.sh <build number>`

`CHANNEL=alpha|beta|rc|release` sets the label on the boot screen. `DEBUG=1` makes a test copy with an open root shell on the serial port: never publish one.

`assets/make_scenes.sh` redraws the 3D wallpapers and makes the terrain. It takes about an hour. `assets/make_clock_font.py` makes the clock fonts from Google Sans Flex.

## Updates

`build/mkupdate.sh` compares two builds and makes a signed `KeraOS-<version>-update-<build>.kup`. Attach it and its `.minisig` file to a GitHub release, and installed systems find it by themselves. They only accept files signed with the key that matches `build/update.pub`. If you make your own version, use your own key and change the address in `rootfs/usr/lib/keraos/kera-check`.
