# Holes

**If `safecc` compiles it, it has no use after free, double free, out-of-bounds access, null dereference or data race.** It
runs, or it stops with a panic message before memory goes wrong. A program that gets past the compiler and still has one of
these is a bug in Safe C, not in the program. We call it a hole, and closing it is the top priority. (Code marked `__unsafe`
or `_Trusted` is outside the promise, as `unsafe` is in Rust.)

**We can no longer write one.** After 29 blind attack rounds, fuzzing, 8,330 Juliet cases and 21 real CVEs, every program we
build to break Safe C is either rejected by the compiler or stopped at run time. Every hole we found along the way is closed
and kept as a test. So we are asking you: find a hole and your name goes in this file.

## What counts

A program that:

- compiles with `safecc` (or `clang -fsafe-c`) with no errors,
- uses no escape hatch: no `__unsafe`, no `_Trusted`, no `#pragma clang safe_c legacy`, no edits to `safe-c-types`, and
  no inline assembly,
- and, built as plain C, gets a report from ASan or UBSan (a memory error) or from TSan (a data race), while the Safe C
  build runs without trapping.

A compiler crash on a program it should accept counts too.

## What does not count

- **False positives**: a safe program that Safe C rejects. Please file those anyway, as a normal issue. We prefer them to
  holes, but they are not holes.
- Leaks, logic bugs, and integer results you did not expect. Safe C does not promise to prevent these, and neither does
  Rust.
- A bug inside `__unsafe` or `_Trusted` code, or in a library's contract in `safe-c-types` (that is trusted code, like
  Rust's `unsafe` blocks in its standard library). A wrong contract is still worth an issue.
- A trap at run time. A bounds check that stops the program is Safe C working.

## Check it before you file

The judges we run our own attack rounds with are in the repo. They build your program three ways (Safe C, Safe C at
`-O2`, and plain clang with a sanitizer) and print one verdict. They run on macOS, from a checkout with a build of the
compiler; set `CC_SAFEC` (memory) or `SAFEC` (races) to use another `clang`, such as the one `safecc` runs.

```
clang/utils/safe-c/holes/blind3/judge.sh hole.c   # memory: HOLE, STOPPED, REJECT, ...
clang/utils/safe-c/races/judge.sh race.c          # threads (TSan): HOLE, CLEAN, REJECT, ...
```

The judges also say `CHEAT` for a few constructs they cannot judge fairly (`__attribute__`, `setjmp`, `fork`,
signals; and in the memory judge, threads, which belong to the races judge). If your hole needs one of them, file it anyway
and say why.

`HOLE` means you found one. File it with the [hole template](https://github.com/safe-c-project/safe-c/issues/new?template=hole.md).
Each hole becomes a regression test in our gates, gets fixed at the rule that let it through, and gets your name below.

## Hall of fame

| Who | Date | The hole | Fixed in |
|---|---|---|---|
| | | | |

## Holes we found ourselves

Before asking anyone else, we attacked Safe C ourselves: 29 blind rounds in which agents that never saw the compiler's
source wrote programs to get a memory error or a race past it, judged by the scripts above. Each round's holes were fixed
before the next.

| Rounds | Holes found per round |
|---|---|
| Threads, rounds 11 to 16 | 17, 5, 3, 2, 0, 0 |
| Memory, rounds 9 to 13 | 2, 11, 4, 4, 0 |

A few of them, to show what a hole looks like:

- **A packed struct's member**: taking the address of a member of a `#pragma pack` struct gave a misaligned pointer.
- **Redefining a keyword**: `#define _Owned` in a program switched the ownership check off for everything after it.
- **A lock annotation on a redeclaration**: declaring a function again without its `_Requires` dropped the lock
  requirement.
- **Overlapping copies**: a struct assignment whose source and destination overlapped was undefined behavior.
- **A global declared `extern`**: an `extern` declaration of a global was not checked as a shared global, so two
  threads could race on it.
- **`strerror`**: it returns a buffer that another thread can overwrite.

All of them are regression tests in `clang/utils/safe-c/holes` and `clang/utils/safe-c/races`.
