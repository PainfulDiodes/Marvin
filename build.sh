#!/usr/bin/env bash

# Build one firmware image. Run from the repo root.
# Usage: ./build.sh <target> [basic|minimal] [ram]   (basic if not given)
#   e.g. ./build.sh beanzee
#        ./build.sh beanzee minimal
#        ./build.sh beanzee minimal ram
#
# The style is "basic" (with BBC Z80 BASIC) or "minimal" (monitor only). 
# manifests/<style>/<target>.lst gives the sources in link order; 
# what goes into each target's firmware is in asm/targets/<target>/marvin.asm. 
# Output goes in build/<style>/<target>.bin (the image to burn, checked in). 
# Working files go in build/tmp/<style>/<target>/
#
# With "ram", the image is built to load into RAM at 0x9000 and run with x9000, for
# testing without burning a ROM. Output is build/<style>/<target>.ihx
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
tmp=build/tmp/$style/$1
mkdir -p $out

if [ "$3" = ram ]; then
    org=0x9000
    z88dk-z80asm -b -l -m -DRAM_ORG=$org -I. -Ira8875-z80-repo -O$tmp -o$1.bin @manifests/$style/$1.lst
    z88dk-appmake +hex --org $org -b $tmp/$1.bin -o $out/$1.ihx
else
    z88dk-z80asm -b -l -m -I. -Ira8875-z80-repo -O$tmp -o$1.bin @manifests/$style/$1.lst
    mv $tmp/$1.bin $out/$1.bin
fi
