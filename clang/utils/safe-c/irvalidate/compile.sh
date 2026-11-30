#!/bin/bash
# compile.sh SRC OUTDIR : -O0 -g Safe C IR with $SAFEC (default build.noindex)
src=$1; out=$2/$(echo "$src" | sed "s|$HOME/git/||; s|/|__|g").ll
${SAFEC:-$(cd "$(dirname "$0")/../../../.." && pwd)/build.noindex/bin/clang} -fsafe-c -isysroot "$SDK" -I "$(cd "$(dirname "$0")/../../../.." && pwd)/safe-c-std" -O0 -g -S -emit-llvm "$src" -o "$out" 2>/dev/null || echo "COMPILEFAIL $src"
