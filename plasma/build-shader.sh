#!/bin/sh
# Compile the living wallpaper's shader (needs qsb, from qt6-shadertools).
# The compiled file is in the repo, so installing does not need this.
set -e
cd "$(dirname "$0")/living-ascii/contents/shaders"
QSB=$(command -v qsb || echo /usr/lib/qt6/bin/qsb)
"$QSB" --glsl "330,300 es" --hlsl 50 --msl 12 -o ascii.frag.qsb ascii.frag
echo "compiled ascii.frag.qsb"
# the sidebar's old TV (panel/shaders/crt.frag)
cd ../../../../panel/shaders
"$QSB" --glsl "330,300 es" --hlsl 50 --msl 12 -o crt.frag.qsb crt.frag
echo "compiled crt.frag.qsb"
