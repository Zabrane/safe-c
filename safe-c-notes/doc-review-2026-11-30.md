# Docs review, 2026-11-30: what is left

A skeptical read of the README and safe-c-docs (an agent that checked each claim against the repo). Fixed the same day
(202e5f266152): who tested it, the thread trend, FFmpeg types count, `thread.h`'s trusted code, MSVC and `_Take`,
"open" holes in results.md, Juliet scope in the headline, "frozen".

## Left, for the author to decide

- **Tagline** (README:3, "as strong as Rust"): the rules are modeled on Rust's, but the checker is young, macOS-only
  tested, and every round still finds holes. Suggested: "C checked for memory safety at compile time, with a run-time
  trap where it cannot be proven."
- **Lean wording** (README, overview): ~20 separate small models, no composed theorem, none about clang or C syntax;
  RustBelt is one composed, reviewed model. Say so next to "proved".
- **Release is stale**: safe-c-v0.2.1 (2026-11-29) lacks every fix since; `brew install` gives the old one. Cut a
  release, or say "fixed on main".
- **Checker-only mode** (README:11): a gcc build also loses null traps, zeroed malloc/realloc, float and overflow
  behavior; the rules rely on the zeroing.
- **Embedded** (README "Why"): nothing freestanding is tested; CI is macOS arm64 only. Linux x86_64 is packaged, untested,
  and most libc calls are rejected there (glibc has no annotations).
- **Performance numbers** (overview:208): "0% to 7%" has no source in the repo; 0.58x and 1.28x mix speed and time
  ratios. Replace with a per-port table: puff 1.00x, zlib inflate 0.96-0.99x, deflate 0.77-0.80x, lz4 0.58-0.77x fully
  checked (1.00x with two hot loops unchecked), parson about a third slower parsing.
- **library.md counts** disagree with overview (76 vs 47 errors; duplicates in the list).
- **Unsaved evidence**: the 20,000-seed fuzz summary, the text editor comparison (C and Rust versions), the 4,200-input
  counts: save each run's summary under safe-c-notes and link it.
- **CVE reductions**: whoever wrote each knew the bug and gave buffers their true size; say so.
- **annotations.md**: "most pointers need nothing" vs 0 of 90 Juliet cases compiling unchanged; the annotation table
  lacks `_Empties`, `_Set`, `__single`, `_Capability`, the `safe_c types` pragma; duplicate heading.
- **later.md**: lifetimes "none of the programs needed them", but lz4 and cJSON use `__unsafe` for exactly that.
- **README "runs or it traps"**: name the one known accepted UB (overlapping `memcpy`).
- **Contradictions**: `__unsafe` vs `_Trusted` (one paragraph saying which lifts what); realloc zeroing (overview vs
  rules.md); `_Empties` checked or not (types.md); lock checking (Clang TSA vs Safe C's own); `_Take` from a global;
  results.md prose uses removed marks (`_Drop`, `_Exclusive`); "core" vs "Core" in the Lean column; protection.md is
  stale and unlinked; safe-c-lean/README.md describes 2026-11-23; overview.md:225 link is relative to the README.
- **Questions the docs do not answer**: what is trusted (one list); what a trap looks like (SIGTRAP, no recovery);
  stack overflow; who tested it and for how long; how many Juliet traps fire inside the porter's checked copies; how
  the fork tracks upstream; C++ and Objective-C.
- **Undersold**: each rule has a `need_*` theorem showing a bad program gets through without it; doc examples are
  compiled by a gate; port test counts (zlib 20,000 streams, puff 200,000, lz4 300,000 mutations); the usability
  rounds' adoption-cost numbers.
