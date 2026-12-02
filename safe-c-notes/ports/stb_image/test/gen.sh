#!/bin/bash
# Rebuilds test/images/ (checked in, so the gate needs none of this):
# gen.c with Homebrew's libpng, libjpeg-turbo and giflib, then cjpeg for the
# baseline and progressive JPEGs.
set -e
here=$(cd "$(dirname "$0")" && pwd)
b=/opt/homebrew
out=$(mktemp -d); trap 'rm -rf "$out"' EXIT
/usr/bin/clang -O1 -w -I$b/include -I$b/opt/jpeg-turbo/include "$here/gen.c" -o "$out/gen" \
  -L$b/lib -L$b/opt/jpeg-turbo/lib -lpng -ljpeg -lgif
rm -rf "$here/images"; mkdir -p "$here/images"
"$out/gen" "$here/images"
cd "$here/images"
cj=$b/opt/jpeg-turbo/bin/cjpeg
j() { name=$1; in=$2; shift 2; "$cj" "$@" -outfile "jpg-$name.jpg" "$in"; }
j 444 in-rgb.ppm -sample 1x1
j 420 in-rgb.ppm -sample 2x2
j 422 in-rgb.ppm -sample 2x1
j 440 in-rgb.ppm -sample 1x2
j 411 in-rgb.ppm -sample 4x1
j 420-q20 in-rgb.ppm -sample 2x2 -quality 20
j 444-q100 in-rgb.ppm -sample 1x1 -quality 100
j 420-opt in-rgb.ppm -optimize
j 420-restart in-rgb.ppm -restart 1
j 420-restart-b in-rgb.ppm -restart 3B
j gray in-gray.pgm
j gray-prog in-gray.pgm -progressive
j prog-444 in-rgb.ppm -progressive -sample 1x1
j prog-420 in-rgb.ppm -progressive
j prog-422 in-rgb.ppm -progressive -sample 2x1
j prog-restart in-rgb.ppm -progressive -restart 2
j rgb in-rgb.ppm -rgb
j big-420 in-rgb-big.ppm
j big-prog in-rgb-big.ppm -progressive
j 1x1 in-1x1.ppm
j odd-420 in-odd.ppm
j odd-prog in-odd.ppm -progressive -sample 2x2
j 16bit-tables in-rgb.ppm -quality 5
rm -f in-*.ppm in-*.pgm
ls | wc -l
