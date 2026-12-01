#!/bin/bash
# Multi-file programs where a file sees a struct only declared and passes it
# between symbols built with different layouts (review S1). Each case
# directory is linked with common/op_impl.c (struct handle, layout A) and
# common/evil_b.c (evil(), built with layout B) unless it has its own evil.c.
# 'expect' says trap: every file compiles, and the startup check panics before
# main (SIGTRAP and the panic message, nothing main prints); or ok N: the
# program runs and prints N; or reject F: F does not compile, since it has a
# constructor, which could run before the startup check. Each case runs at -O0 and at -O2, where the
# optimizer could fold a node it wrongly thought nothing writes. Fails if a
# case is missing or fewer than 16 ran.
H=$(cd "$(dirname "$0")" && pwd); R=$(cd "$H/../../../../.." && pwd)
CC=${SC:-${SAFEC:-$R/build.noindex/bin/clang}}
SDK=${SDKROOT:-$(xcrun --show-sdk-path 2>/dev/null)}
T=$(mktemp -d); ran=0; bad=0
for o in -O0 -O2; do
for d in "$H"/*/; do
  c=$(basename "$d"); [ "$c" = common ] && continue; c="$c $o"
  [ -f "$d/expect" ] || { echo "$c: no expect file"; bad=$((bad + 1)); continue; }
  read -r want n < "$d/expect"
  mkdir "$T/$c" && cd "$T/$c" || exit 1
  srcs=("$d"/*.c "$H/common/op_impl.c")
  [ -f "$d/evil.c" ] || srcs+=("$H/common/evil_b.c")
  ok=1
  for s in "${srcs[@]}"; do
    if [ "$want" = reject ] && [ "$(basename "$s")" = "$n" ]; then
      "$CC" -fsafe-c $o ${SDK:+-isysroot "$SDK"} -I "$H/common" -I "$R/safe-c-std" -c "$s" -o /dev/null 2>err &&
        { echo "$c: $n compiles, but its constructor could run before the startup check"; ok=0; }
      grep -q "before or after 'main'" err || { echo "$c: $n is not rejected for its constructor"; ok=0; }
      continue
    fi
    "$CC" -fsafe-c $o ${SDK:+-isysroot "$SDK"} -I "$H/common" -I "$R/safe-c-std" -c "$s" -o "$(basename "$s" .c).o" 2>err ||
      { echo "$c: $(basename "$s") does not compile:"; grep error err | head -3; ok=0; }
  done
  [ "$want" = reject ] && { ran=$((ran + 1)); [ $ok = 1 ] || bad=$((bad + 1)); continue; }
  [ $ok = 1 ] && { "$CC" ${SDK:+-isysroot "$SDK"} *.o -o prog 2>err || { echo "$c: does not link:"; grep -E 'error|safec' err | head -3; ok=0; }; }
  if [ $ok = 1 ]; then
    { ./prog >out 2>err; } 2>/dev/null; rc=$?
    case "$want" in
    trap) [ $rc = 133 ] && grep -q "panicked in 'struct handle'" err && [ ! -s out ] ||
            { echo "$c: expected the startup check to stop it, got exit $rc: $(head -c 200 err out)"; ok=0; } ;;
    ok) [ $rc = 0 ] && [ "$(cat out)" = "$n" ] ||
          { echo "$c: expected exit 0 printing $n, got exit $rc: $(head -c 200 err out)"; ok=0; } ;;
    *) echo "$c: bad expect '$want'"; ok=0 ;;
    esac
  fi
  ran=$((ran + 1)); [ $ok = 1 ] || bad=$((bad + 1))
done
done
rm -rf "$T"
echo "link: $ran programs, $bad wrong"
[ $ran -ge 16 ] && [ $bad = 0 ]
