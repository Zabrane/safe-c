#!/bin/bash
# Builds stock zlib (Z_PREFIX, with the pristine inflate and deflate in orig/)
# and the port (inflate.c, inftrees.c, inffast.c, deflate.c, trees.c) into one
# program, then runs test/diff.c, api.c, deflate.c and cve.c: run.sh [cases]
# (default 5000), run.sh bench FILE (inflate) or run.sh bench-deflate FILE.
# CONFIG picks the build: safec (the port under Safe C, the default), system
# (everything with /usr/bin/clang, the marks compiled away) or asan (the same
# with ASan and UBSan). SAFEC picks the Safe C compiler, SEED the fuzz seed
# (default 1).
set -e
here=$(cd "$(dirname "$0")/.." && pwd); cd "$here"
export SDKROOT=${SDKROOT:-$(xcrun --show-sdk-path)}
case ${CONFIG:-safec} in
  safec) cc=${SAFEC:-$here/../../../build.noindex/bin/clang}
         port="$cc -fsafe-c -fsafe-c-bounds=runtime -mllvm -safe-c-ownership=false" ;;
  system) cc=/usr/bin/clang; port=$cc ;;
  asan) cc="/usr/bin/clang -fsanitize=address,undefined -fno-sanitize-recover=all"; port=$cc ;;
  *) echo "CONFIG: safec, system or asan"; exit 2 ;;
esac
out=$(mktemp -d); mkdir -p "$out/stock" "$out/safe"
trap 'rm -rf "$out"' EXIT
w="-O2 -DZLIB_CONST -Wno-nullability-completeness"
# shellcheck disable=SC2086
for f in adler32 crc32 zutil compress uncompr; do
  $cc $w -DZ_PREFIX -c $f.c -o "$out/stock/$f.o"
done
# shellcheck disable=SC2086
for f in inflate inftrees inffast deflate trees; do
  $cc $w -DZ_PREFIX -I. -c orig/$f.c -o "$out/stock/$f.o"
done
# (z_errmsg is not renamed by Z_PREFIX)
# shellcheck disable=SC2086
for f in adler32 crc32 zutil; do
  $cc $w -Dz_errmsg=safe_z_errmsg -c $f.c -o "$out/safe/$f.o"
done
# shellcheck disable=SC2086
for f in inflate inftrees inffast deflate trees; do
  $port $w -Dz_errmsg=safe_z_errmsg -c $f.c -o "$out/safe/$f.o"
done
# shellcheck disable=SC2086
$cc -O2 -w -I. test/diff.c "$out"/stock/*.o "$out"/safe/*.o -o "$out/diff"
# shellcheck disable=SC2086
$cc -O2 -w -I. test/deflate.c "$out"/stock/*.o "$out"/safe/*.o -o "$out/deflate"
if [ "${1:-}" = bench ]; then "$out/diff" bench "$2"; exit; fi
if [ "${1:-}" = bench-deflate ]; then "$out/deflate" bench "$2"; exit; fi
"$out/diff" "${1:-5000}" "${SEED:-1}"
# the rest of inflate's API (headers, dictionaries, inflateCopy, inflateSync)
# shellcheck disable=SC2086
$cc -O2 -w -I. test/api.c "$out"/stock/*.o "$out"/safe/*.o -o "$out/api"
"$out/api"
# deflate: round trips and its API against stock zlib
"$out/deflate"
# under Safe C, a gzip header field that runs past its given size must stop
# the program (SIGTRAP, exit 133)
if [ "${CONFIG:-safec}" = safec ]; then
  for what in extra name; do
    s=$( ("$out/deflate" trap $what >"$out/trap.txt" 2>&1); echo $? )
    [ $s = 133 ] && grep -q "Bounds check failed" "$out/trap.txt" || { echo "deflate trap $what: exit $s, not stopped by a bounds check"; exit 1; }
  done
  echo "deflate: a gzip extra field and a name past their given sizes both trap"
fi
# CVE-2022-37434 (test/cve.c) against the port alone
# shellcheck disable=SC2086
$cc -O2 -w -I. test/cve.c "$out"/safe/*.o -o "$out/cve"
"$out/cve"
