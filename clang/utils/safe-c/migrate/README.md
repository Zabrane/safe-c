# safec-migrate

Adds Safe C annotations to unmodified C source, from facts found on ClangIR.

```
bun clang/utils/safe-c/migrate/migrate.ts [clang flags] file.c...
```

It edits the files in place (commit or copy them first) and prints each edit.
The annotated code still builds with gcc and plain clang: a 3-line
`#ifndef __counted_by` fallback is added to every edited file.

## What it infers today

`__counted_by(N)` on a pointer parameter that is only indexed by constants
(`p[0] | p[1] << 8 | p[2] << 16 | p[3] << 24` gives `__counted_by(4)`), and on
every parameter that passes it on unchanged, across files.

A parameter is left alone when:

- its function is used as a pointer (its type must not change);
- it is passed to code outside the files given (how much that reads is unknown);
- it is declared as an array (`U32 x[16]`), which has a size already;
- some call cannot pass that many elements. A call passing a smaller array is
  printed as `possible bug:`.

## How it works

1. `clang -fsyntax-only -mllvm -safe-c-infer-bounds` builds ClangIR for the
   plain C file and prints facts (`SafeCInferBounds.cpp`; the format is
   documented at the top of that file).
2. `migrate.ts` solves the facts across all files and writes the annotations.

## Results

| Project | Annotations | Safe C errors | New errors | Plain build |
|---|---|---|---|---|
| BearSSL | 131 | 16,949 → 12,920 | 0 | unchanged |
| lua | 3 | 4,477 → 4,467 | 0 | unchanged |
| zlib, lz4, zstd, sqlite | 0 | unchanged | 0 | unchanged |

## Next

Pointer with its length beside it (`p` with `n`, `b->p` with `b->len`), range
analysis for computed indexes, struct fields.
