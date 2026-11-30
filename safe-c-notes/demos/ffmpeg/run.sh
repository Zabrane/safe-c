#!/bin/bash
# Builds and runs the FFmpeg demo under Safe C and plain clang, checks both
# give identical output, and checks every mistakes/*.c is stopped by Safe C
# (a compile error, or a run-time stop for a file whose first line is
# "// stops:") while plain clang builds it. Exits non-zero on any failure.
#   bash run.sh        (SAFEC= the Safe C compiler, default ~/git/llvm-safe-c/build.noindex/bin/clang)
D=$(cd "$(dirname "$0")" && pwd); S=$(dirname "$D")
R=$(cd "$(dirname "$0")/../../.." && pwd)
SAFEC=${SAFEC:-$R/build.noindex/bin/clang}
PLAIN=${PLAIN_CC:-/usr/bin/clang}
FF=${FFMPEG_PREFIX:-/opt/homebrew}
SDK=$(xcrun --show-sdk-path)
LIBS="-L$FF/lib -lavformat -lavcodec -lavutil"
# FFmpeg's headers go in with -isystem: as user headers (-I) Safe C would
# check FFmpeg's own inline code, and only the types files give contracts.
SAFE_FLAGS="-fsafe-c -isysroot $SDK -I $R/safe-c-types -isystem $FF/include"
PLAIN_FLAGS="-include $R/safe-c-std/safec.h -I $FF/include"
. "$R/clang/utils/safe-c/trapped.sh"
T=$(mktemp -d); bad=0
cd "$D" || exit 1

[ -f test.mp4 ] || ffmpeg -loglevel error -y -f lavfi \
  -i testsrc=duration=2:size=320x240:rate=25 \
  -vf fade=in:0:20,fade=out:30:20 -pix_fmt yuv420p test.mp4 || exit 1

echo "== demo"
$SAFEC $SAFE_FLAGS thumbs.c $LIBS -o "$T/thumbs.safe" || { echo "FAIL: thumbs.c does not build under Safe C"; exit 1; }
$PLAIN $PLAIN_FLAGS thumbs.c $LIBS -o "$T/thumbs.plain" || { echo "FAIL: thumbs.c does not build with plain clang"; exit 1; }
rm -rf out out.plain; mkdir -p out out.plain
"$T/thumbs.safe" test.mp4 10 out >"$T/safe.txt" || { echo "FAIL: Safe C build exited $?"; bad=1; }
"$T/thumbs.plain" test.mp4 10 out.plain >"$T/plain.txt" || { echo "FAIL: plain build exited $?"; bad=1; }
cat "$T/safe.txt"
nthumbs=$(ls out/*.pgm 2>/dev/null | wc -l | tr -d ' ')
grep -q "^50 frames decoded$" "$T/safe.txt" || { echo "FAIL: expected 50 frames"; bad=1; }
[ "$nthumbs" = 5 ] || { echo "FAIL: expected 5 thumbnails, got $nthumbs"; bad=1; }
cmp -s "$T/safe.txt" "$T/plain.txt" || { echo "FAIL: Safe C and plain output differ"; bad=1; }
for f in out/*.pgm; do
  cmp -s "$f" "out.plain/$(basename "$f")" || { echo "FAIL: $f differs from plain build"; bad=1; }
done
echo "thumbnails: $nthumbs in out/, identical to the plain build's: $([ $bad = 0 ] && echo yes || echo no)"

echo "== mistakes"
n=0
for f in mistakes/*.c; do
  n=$((n + 1)); m=$(basename "$f" .c)
  $PLAIN $PLAIN_FLAGS "$f" $LIBS -o "$T/$m.plain" 2>/dev/null || { echo "FAIL $m: plain clang does not build it"; bad=1; }
  if $SAFEC $SAFE_FLAGS "$f" $LIBS -o "$T/$m.safe" 2>"$T/$m.err"; then
    if head -1 "$f" | grep -q '^// stops:'; then
      "$T/$m.safe" test.mp4 >/dev/null 2>"$T/$m.err"; st=$?
      if trapped $st "$T/$m.err"; then
        echo "ok   $m: stopped at run time: $(grep -m1 -A1 '^panicked' "$T/$m.err" | tail -1)"
      else
        echo "FAIL $m: built and ran (exit $st) without a Safe C stop"; bad=1
      fi
    else
      echo "FAIL $m: compiles under Safe C"; bad=1
    fi
  else
    echo "ok   $m: $(grep -m1 'error:' "$T/$m.err" | sed 's/^.*error: //')"
  fi
done
# A glob that matches nothing would check nothing.
[ $n -ge 6 ] || { echo "FAIL: only $n mistakes found"; bad=1; }
rm -rf "$T"
[ $bad = 0 ] && echo "all good: demo matches plain build, $n of $n mistakes stopped" || echo "FAILED"
exit $bad
