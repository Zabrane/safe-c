# Usability round 2, 2026-11-30

51 correct programs of other kinds (command-line tools, embedded-style code, data formats, algorithms with ownership),
written from the docs by an agent that never saw the compiler's source, on build.snap22. All 51 final versions compile,
run and match the ASan build's output. `programs/` holds them, `probe/` the minimal examples.

| | Programs |
|---|---|
| Accepted on the first try | 11 |
| Accepted after fixes, still natural C | 34 in all |
| Accepted, same design, no longer natural | 8 |
| Redesigned (natural form not accepted) | 9 |
| Needed `__unsafe` or `_Trusted` for ordinary code | 6 (qsort comparators, callbacks with a context pointer, own printf-style function) |
| Needed `__unsafe` only for single-thread global state | 3 (embedded) |

Embedded-style code did best (5 of 13 first try: protocols, CRC, fixed point, COBS, bit packing); command-line tools
worst (1 of 13), mostly over passing tables of strings.

## Top findings

1. **The suggested string conversion compiles, then traps** (`probe/z1.c`, `z2.c`): `__null_terminated_to_indexable(s)`
   leaves the terminator out of the bounds, so `memcpy(dst, s, strlen(s) + 1)` and `b[strlen(s)]` stop at run time.
   The subscript error on a string parameter gives no way forward.
2. **Bit-fields cannot be read or written** (`probe/b1.c`, `b2.c`): "the operation 'set_bitfield' has no ownership
   rule". Not in rules.md or later.md.
3. **A table of strings cannot be passed to a function**, and a `const` global pointer to a literal cannot be used
   (`probe/t1.c`, `t2.c`, `g1.c`, `r1.c`); only `static const char text[]` works.
4. **Copying a string into the caller's buffer** with `snprintf(out, n, "%s", r->name)` or `strlcpy` is rejected,
   and appending at `out + used` is rejected even from a local array (`probe/s1.c`, `s2.c`, `s3.c`).
5. **Messages that name the wrong fix**: `strdup` into `_Owned` without `__null_terminated` (`o1.c`); `strncmp`
   pointed at snprintf (`m1.c`); a fix-it that counts the output buffer by the input length (`k1.c`); `a ? a : b` on
   owners reported as a borrow (`q1.c`); a pointer to an owner link (`l1.c`).

Smaller: `pool.h` ids cannot be named inside the node (`p1.c`); every piece of single-thread driver state needs
`__unsafe` (a file-level "one thread" mark would fit embedded code); null narrowing in `while ((p = next(p)) != NULL)`
and inside loops (`w1.c`, `n1.c`); callbacks with a context pointer need `_Trusted`, `__unsafe` and `_Unchecked`.
