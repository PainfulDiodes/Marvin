#!/usr/bin/env bash

# Build one firmware image. Run from the repo root.
# Usage: ./build.sh <target> [basic|minimal]   (basic if not given)
#   e.g. ./build.sh beanzee
#        ./build.sh beanzee minimal
#
# The style is "basic" (with BBC Z80 BASIC) or "minimal" (monitor only). 
# manifests/<style>/<target>.lst gives the sources in link order; 
# what goes into each target's firmware is in asm/targets/<target>/marvin.asm. 
# Output goes in build/<style>/<target>.bin (the image to burn, checked in). 
# Working files go in build/tmp/<style>/<target>/
#
# Requires: z88dk (z88dk-z80asm), and the submodules:
#   git submodule update --init

set -e

# The welcome message includes the version
echo "defm \"$(cat docs/VERSION.txt)\"" > asm/core/version.inc

# BBC BASIC sources are generated from the upstream sources
if [ ! -f BBCZ80-repo/src/MAIN.asm ]; then
    (cd BBCZ80-repo && ./convert.sh)
fi

style=${2:-basic}
out=build/$style
z88dk-z80asm -b -l -m -I. -Ira8875-z80-repo -Obuild/tmp/$style/$1 -o$1.bin @manifests/$style/$1.lst
mkdir -p $out
mv build/tmp/$style/$1/$1.bin $out/$1.bin
