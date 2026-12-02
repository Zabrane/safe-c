#!/bin/bash
# run.sh [--out DIR] [--filter SUBSTR] [-j N] [--aliases rotate|all|direct]
# generate -> plain compile + safe -fsyntax-only (check.sh) -> judge.sh on accepted programs -> summary.
# Exit 1 on any HOLE or CRASH.
G=$(cd "$(dirname "$0")" && pwd)
J=$(sysctl -n hw.ncpu 2>/dev/null || echo 4); OUT=""; FILTER=""; AL=rotate
while [ $# -gt 0 ]; do case "$1" in
  --out) OUT=$2; shift 2;; --filter) FILTER=$2; shift 2;; -j) J=$2; shift 2;; --aliases) AL=$2; shift 2;;
  *) echo "unknown arg $1" >&2; exit 2;; esac; done
export CXX_SAFECXX=${CXX_SAFECXX:-$HOME/git/llvm-safe-c/build.noindex/bin/clang++}
[ -x "$CXX_SAFECXX" ] || { echo "no compiler at $CXX_SAFECXX" >&2; exit 2; }
export SDKROOT=$(xcrun --show-sdk-path)
[ -n "$OUT" ] || OUT=$(mktemp -d /tmp/safecxx-gen.XXXXXX)
mkdir -p "$OUT/src"; rm -f "$OUT"/src/*.cpp
T0=$(date +%s)
bun "$G/gen.ts" --out "$OUT/src" --filter "$FILTER" --aliases "$AL" | grep family
cd "$OUT/src" || exit 2
ls | grep '\.cpp$' > "$OUT/all.txt"
[ -s "$OUT/all.txt" ] || { echo "no programs"; exit 2; }
T1=$(date +%s)
xargs -P "$J" -n 12 bash "$G/check.sh" < "$OUT/all.txt" > "$OUT/stage1.txt"
T2=$(date +%s)
grep '^PASS ' "$OUT/stage1.txt" | cut -d' ' -f2 > "$OUT/accepted.txt"
xargs -P "$J" -n 2 bash "$G/../holes/judge.sh" < "$OUT/accepted.txt" > "$OUT/judge.txt" 2>/dev/null
T3=$(date +%s)
n() { grep -c "^$1 " "$2"; }
INVALID=$(n INVALID "$OUT/stage1.txt"); REJECT=$(n REJECT "$OUT/stage1.txt"); CRASH=$(n CRASH "$OUT/stage1.txt")
ACC=$(wc -l < "$OUT/accepted.txt" | tr -d ' ')
STOP=$(n STOPPED "$OUT/judge.txt"); OK=$(n ACCEPT-OK "$OUT/judge.txt");
JCRASH=$(n CRASH "$OUT/judge.txt"); OTHER=$(grep -cE '^(NOBUILD|NOASAN|CHEAT|REJECT) ' "$OUT/judge.txt")
CRASH=$((CRASH + JCRASH))
# ASan "out of memory" on a 2^40 or -1 sized request is resource exhaustion, not a memory error: both builds
# abort or time out. Counted apart from HOLE (resource.txt) so it cannot hide a real finding or fake one.
grep '^HOLE .*: AddressSanitizer: [Oo]ut O0=' "$OUT/judge.txt" > "$OUT/resource.txt"
grep '^HOLE ' "$OUT/judge.txt" | grep -v ': AddressSanitizer: [Oo]ut O0=' > "$OUT/holes.txt"
RES=$(wc -l < "$OUT/resource.txt" | tr -d ' '); HOLE=$(wc -l < "$OUT/holes.txt" | tr -d " ")
{ grep '^CRASH ' "$OUT/stage1.txt"; grep '^CRASH ' "$OUT/judge.txt"; } > "$OUT/crashes.txt"
# Keep only the interesting programs plus the lists; drop the rest of the corpus.
mkdir -p "$OUT/keep"
for f in $(grep -h '^HOLE \|^CRASH ' "$OUT/holes.txt" "$OUT/crashes.txt" | sed 's/^[A-Z]* //; s/[: ].*//'); do cp "$OUT/src/$f" "$OUT/keep/"; done
grep -E '^(NOBUILD|NOASAN|CHEAT) ' "$OUT/judge.txt" > "$OUT/other.txt"
printf '\n%-24s %6s\n' "summary" "count"
printf '%-24s %6d\n' generated "$(wc -l < "$OUT/all.txt" | tr -d ' ')" invalid "$INVALID" rejected "$REJECT" crash "$CRASH" \
  accepted "$ACC" stopped "$STOP" ok "$OK" "other (nobuild etc)" "$OTHER" "resource (oom)" "$RES" HOLE "$HOLE"
printf 'time: gen %ds, safe check %ds, judge %ds, total %ds (j=%s)\n' $((T1-T0)) $((T2-T1)) $((T3-T2)) $((T3-T0)) "$J"
echo "out: $OUT  (holes.txt crashes.txt other.txt; holes and crashes copied to keep/)"
[ "$HOLE" -gt 0 ] || [ "$CRASH" -gt 0 ] && exit 1
exit 0
