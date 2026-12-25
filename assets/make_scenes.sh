#!/bin/bash
# Draws every 3D wallpaper (12 hours, desktop and lock screen views) and the flat ones. usage: make_scenes.sh [out dir]
set -e
cd "$(dirname "$0")"; O=${1:-../rootfs/usr/share/keraos/wallpapers}; T=$(mktemp -d); W=${W:-2560}; H=${H:-1600}
g++ -O3 -march=native -ffast-math -pthread wallpapers3d.cpp -o $T/w
put() { python3 -I -c "from PIL import Image; import sys; Image.open(sys.argv[1]).save(sys.argv[2],quality=84,method=5)" $T/f.ppm "$1"; }
mkdir -p $O/scenes ../shell/shaders
# 1. the terrain
for s in desert mountain volcano canyon islands hills moon; do $T/w terrain $s $T/t.pgm; python3 -I -c "import cv2; cv2.imwrite('$O/scenes/$s-height.png',cv2.imread('$T/t.pgm',-1),[16,9])"; done
$T/w lava $T/t.pgm; python3 -I -c "import cv2; cv2.imwrite('$O/scenes/volcano-lava.png',cv2.imread('$T/t.pgm',-1),[16,9])"
$T/w cover hills $T/t.pgm; python3 -I -c "import cv2; cv2.imwrite('$O/scenes/hills-lava.png',cv2.imread('$T/t.pgm',-1),[16,9])"
# 2. the ready-made pictures, for PCs without a capable graphics chip. Needs kera-scene (compiled from shell/) and the
# terrain from step 1 in /usr/share/keraos/wallpapers/scenes.
kera-scene --looks > ../shell/qml/looks.js
i=0; for h in 0 5.55 6.15 6.6 7.6 9.6 12 14.4 16.4 17.4 17.85 18.45; do for s in desert mountain volcano aurora canyon islands hills moon; do
  [ $s = aurora ] && [ $i != 0 ] && continue
  for k in 1 0; do SS=2 kera-scene --slot $s $h $k $W $H $T/f.png; python3 -I -c "from PIL import Image; Image.open('$T/f.png').save('$O/scenes/$s-$k-$i.webp',quality=82,method=5)"; done; done; i=$((i+1)); done
for s in orbit planet paper-light paper-dark ribbon; do $T/w $s $T/f.ppm $W $H 2; python3 -I -c "from PIL import Image; Image.open('$T/f.ppm').save('$O/$s.jpg',quality=92)"; done
rm -rf $T
