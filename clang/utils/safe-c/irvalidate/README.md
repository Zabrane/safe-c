# IR bounds validator (prototype, 2026-11-30)

Checks Safe C's output instead of trusting the compiler: in the `-O0` LLVM IR, every load, store and memory intrinsic
must be at a constant in-range offset into a stack or global object, or be dominated by branches to `safec.panic` that
prove `lb <= addr` and `addr + size <= ub` for the wide pointer it came from. Anything it cannot classify is UNKNOWN.

Written after blind round 7 found `(p + k)->f` with no range check (an upstream codegen fast path dropped it). On the
compiler before that fix it flags the access; after, it passes (`check-cases.sh`: 15 known-good and known-bad cases).

Over 1,206 accepted programs (corpus, blind2, safe-c-std programs) on 2026-11-30: 42,863 accesses at constant offsets,
1,126 checked, 0 flagged, 0 unknown. Not yet a gate, because:

- deleting checks one at a time (`mutate.ts`, 286 mutants) was caught for 84 of 191 bounds checks; most survivors are
  redundant checks on constant indices, but pointers to one element (`__single`, 5,550 accesses) are trusted, not
  validated, and checks at conversions (a wide pointer passed on as a raw one) are only counted;
- it does not work at `-O1` and above, where wide pointers are optimized away; the compiler would need to record each
  bound's source in metadata.

Usage: `bash compile.sh file.c outdir`, then `bun validate.ts outdir/*.ll`; `bash check-cases.sh` for the known cases.
