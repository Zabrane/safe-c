#!/bin/bash
# glibc's headers (Ubuntu 24.04, arm64), for checking Safe C against a libc whose headers carry no bounds
# annotations, on macOS: clang -target aarch64-linux-gnu --sysroot=DIR. Prints DIR; fetches it once.
# Pinned by checksum: a header change is a change to what the gate checks.
set -euo pipefail
R=$(cd "$(dirname "$0")/../../.." && pwd)
D=${GLIBC_SYSROOT:-$R/build.noindex/glibc-sysroot}
if [ ! -f "$D/usr/include/stdio.h" ]; then
  mkdir -p "$D/debs"
  base=http://ports.ubuntu.com/ubuntu-ports/pool/main
  while read -r sum path; do
    f="$D/debs/$(basename "$path")"
    [ -f "$f" ] || curl -sfL -o "$f" "$base/$path"
    echo "$sum  $f" | shasum -a 256 -c --quiet - >&2
    x=$(mktemp -d)
    (cd "$x" && ar x "$f" && tar xf data.tar.* -C "$D")
    rm -rf "$x"
  done <<'DEBS'
b8411b504a468c19a2acf4ff38a2015997853d078138afac76ff89c9599794b2 g/glibc/libc6-dev_2.39-0ubuntu8.12_arm64.deb
e9fe154b8357bfdba61fe4f95690be4aaccdc8fe14e08571dc396633185a170f l/linux/linux-libc-dev_6.8.0-151.151_arm64.deb
DEBS
fi
echo "$D"
