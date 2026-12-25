#!/bin/bash
# usage: build.sh <dlib source> <out file>. dlib is built in, so nothing else has to be installed.
set -e; cd "$(dirname "$0")"
g++ -std=c++17 -O2 -mtune=generic -ffunction-sections -fdata-sections -DDLIB_NO_GUI_SUPPORT -DDLIB_DISABLE_ASSERTS -I"$1" kera-face.cpp "$1/dlib/all/source.cpp" -Wl,--gc-sections -s -lpthread -o "$2"
