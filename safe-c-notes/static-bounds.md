# Static bounds: no inserted checks

Decided 2026-12-03 (user): under `-fsafe-c` the default is compile-time bounds
only. The compiler inserts no bounds check. Every access it cannot prove in
bounds is an error that says which check to write. Runtime checks are opt-in:
`-fsafe-c-bounds=runtime` (today's behaviour). Reason: no hidden control flow.

## Model

- Every place CodeGen emits a bounds check today (about 30 call sites of
  `EmitBoundsSafety{Trap,Bounds,Range}Check` in CGExpr.cpp, CGExprAgg.cpp,
  CGExprScalar.cpp, plus Safe C's own: ctype range, libc call sizes) is a
  proof obligation in static mode.
- A front-end analysis (Sema, over the Clang CFG, run from
  AnalysisBasedWarnings so `-fsyntax-only` runs it) finds each obligation and
  tries to prove it. Proven: recorded so CodeGen emits no check. Not proven:
  error with a note showing the check to add.
- Backstop: in static mode, CodeGen reaching a check site that the analysis did
  not record as proven is a hard error ("unproven bounds check reached code
  generation", a compiler bug). Coverage gaps fail loudly, never become hidden
  control flow.
- Independent of optimization level and LLVM version: proofs come from the
  source only.

## Prover (phase 1)

Flow-sensitive over the CFG. Facts: linear inequalities between integer
locals/params and constants (difference constraints `x - y <= c`, `x <= c`,
`x >= c`).

- Sources: integer constants, `unsigned`/`size_t` gives `>= 0`, local array
  `T a[N]` has N elements, `__counted_by(n)` / `__sized_by(n)` gives the count,
  branch conditions on the edge taken (`i < n`, `i >= n` then return/break,
  `&&`), loop conditions (`for (i = 0; i < n; i++)`), `x % n` in `[0, n)` for
  n > 0, `x & m` in `[0, m]` for unsigned/non-negative m, casts to
  `unsigned char` in `[0, 255]`.
- A variable-length array `T a[n]` holds the `n` it had when declared (at
  least 1). A flexible array member `d[] __counted_by(n)` read through `p`
  holds `p->n` elements; facts on `p->n` hold until a store that may write it
  or a call that may write through `p`.
- Kills: assignment to a variable drops facts on it (except recognised
  `i++`/`i += c` updates, shifted); address-taken or escaped variables carry no
  facts; a call kills facts on globals and on counts reachable through
  pointers.
- Loops: facts at the head are those stable across the back edge (one widening
  step: drop what changed).
- Pointers: an indexable pointer local tracks (object, offset, count) when
  assigned from a known object plus a provable offset; unknown means unproven.
- Signed arithmetic: Safe C already traps signed overflow, so `i + 1` is exact
  in facts. Unsigned: only facts on the exact variable, no derived arithmetic
  that could wrap.

## Obligation kinds

Each row is one kind of check CodeGen would emit in runtime mode. The prover
(clang/lib/Sema/SemaSafeCBounds.cpp) finds them where CodeGen decides them,
and CodeGen keys each check on the innermost expression it is emitting.

| Kind | Where | Must prove | Error key |
|---|---|---|---|
| Subscript | `v[i]` on an indexable pointer or array | `0 <= off + i*size` and `off + (i+1)*size <= count` | `bounds-subscript` |
| Deref | `*p` on an indexable pointer | the element at `p` is inside the bounds | `bounds-deref` |
| Member | `p->f` on an indexable pointer, `&p->f` | the whole struct at `p` is inside the bounds | `bounds-member` |
| ToSingle | indexable to `__single` (argument, assignment, return) | one whole element at the pointer is inside | `bounds-single` |
| ToIndexable | indexable to `__indexable` | the pointer is not below its lower bound | `bounds-indexable` |
| IndexableArith | arithmetic on an `__indexable` pointer | the result is not below the lower bound | `bounds-indexable` |
| BoundsCheck | Sema-built checks: call with `__counted_by`/`__sized_by` parameters, libc size arguments, count assignment | the buffer holds the size or count given with it | `bounds-call`, `bounds-count-assign` |
| FlexCount | assignment to the count of a flexible array member | the new count fits the allocation | `bounds-flex` |
| Ctype | argument of `isalpha` and the rest of `<ctype.h>` | `-1 <= c <= 255` | `bounds-ctype` |
| TermStep | `p++` on a `__null_terminated` pointer | `*p` is not the terminator | `bounds-term-step` |
| TermAssign | write through a `__null_terminated` pointer | the terminator is not overwritten | `bounds-term-assign` |
| TermFromIndexable | indexable to `__null_terminated` (a char array passed as a string) | a terminator lies inside the bounds | `bounds-term-from` |

Phase 1 proves the first nine kinds except FlexCount, and TermFromIndexable
for a string literal (it holds its terminator; printf's format on glibc).
FlexCount and the other terminated-pointer cases are reported in static
mode: proving them needs facts about the size of an allocation or the contents of memory, not only
about indices. Reading a flexible array member (`p->d[i]` with
`__counted_by(n)`) is a Subscript and is proven from facts on `p->n`.

## Errors

```
error: Safe C cannot prove 'i < n' for 'v[i]' ('v' holds 'n' elements)
note: check it before the access, for example: if (i >= n) return -1;
```

Each obligation kind has its own wording (subscript, dereference, conversion to
a single pointer, passing to a `__counted_by` parameter, count assignment,
ctype argument range, libc size argument).

## Contracts (phase 1, after the core prover)

Three annotations, macros in safec.h that expand to a clang attribute under
`-fsafe-c` and to nothing for other compilers (names follow C++26 contracts):

- `_Pre(cond)` on a function declaration: each caller proves `cond` at the
  call; the body starts with it as a fact.
- `_Post(cond)`, where `return` names the result: the body proves it at each
  return; callers get it as a fact after the call. safec.h uses it for library
  return facts where sound (`read` returns at most its count).
- `_Invariant(cond)` on a struct: each write to a field it names proves it
  still holds; a function taking a pointer to the struct starts with it as a
  fact. A call that can write the struct through a pointer gives it back only
  if the callee proves it too.

Conditions: comparisons, `&&`, `+` and `-` of variables, parameters, fields
and constants, and `return` in `_Post`; anything else is an error. Error notes
for an index that is a parameter suggest an explicit `if` in the callee or
`_Pre(i < n)`; for a struct field, `_Invariant`.

## Phase 2

- The same rule for Safe C++: container sizes, with libc++ hardening off.
- The same rule for the other inserted traps: signed overflow, division by
  zero, shift range.

## Gates

- corpus: verdicts flip to rejected (tightening needs no sign-off); holes stays
  at 0; the ASan audit of accepted programs is what catches a prover bug.
- ports, std, docs examples: run with `-fsafe-c-bounds=runtime` until ported;
  the number of unproven sites per port is the progress number.

## Progress

Unproven sites per port in static mode (2026-12-03, `-fsyntax-only
-ferror-limit=0 -mllvm -safe-c-ownership=false`, the port's library sources
only: no tests, harnesses or benchmarks). The ports gate still builds them with
`-fsafe-c-bounds=runtime`; a port moves to static mode when its count is 0.

| Port | Unproven | Other errors |
|---|---|---|
| cjson | 324 | 0 |
| heatshrink | 22 | 0 |
| inih | 41 | 0 |
| jsmn | (header only, not counted) | |
| lwrb | 17 | 6 (atomics, unchanged from runtime mode) |
| lz4 | 13 | 0 |
| minmea | 10 | 0 |
| parson | 300 | 0 |
| puff | 30 | 0 |
| stb_image | 669 | 0 |
| zlib | 1659 | 105 (not fully ported, unchanged from runtime mode) |

Libc gates: under static bounds a program that macOS now rejects must be
rejected against glibc, musl and picolibc too. That exposed strftime, which
Safe C exempts by name and which glibc and musl declare with no bounds: their
builds read any format and wrote past the buffer (in runtime mode as well).
Fixed: its buffer is sized from safec-libc.apinotes, and its format must be
a string literal or terminated. Open: five ctype programs (spatial/p/w9/i113
to i118) are accepted against musl, whose isalpha, isdigit and isupper are
arithmetic macros and isspace an inline compare, so no table is indexed. They
need a maintainer's line in libc-accepted.txt.
