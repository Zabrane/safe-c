# Rules covered 2026-11-30, second pass: the last 7 dashes

Rows covered before: 39 of 46. After: 46 of 46. `bash check.sh` passes (`Build completed successfully
(98 jobs).`, no `sorry`/`admit`/`axiom`, every file imported). `#print axioms` on every main theorem,
accepted example and hole lists only `propext`, `Classical.choice`, `Quot.sound` (or a subset).

New files (all imported from `SafeC.lean`): `SafeC/GlobalOwn.lean`, `SafeC/Atomic.lean`,
`SafeC/LibVar.lean`, `SafeC/Private.lean`, `SafeC/Signal.lean`. Each is self-contained (no other
model is changed). Each has a checker with one switch per rule, a main theorem, an accepted program
proved accepted (`decide`) with the main theorem applied to it, and a hole: a program accepted with
the switch off and run in the kernel to UB (or, for globals, to a lost block).

## Section 4, row 2

> A global holds no owner and no borrow

New Lean value: `GlobalOwn (globalOwn_sound), Own (noRefFields)`

- `SafeC.GlobalOwn.globalOwn_sound`: if every function passes the per-function leak checker with no
  owner global, then for any sequence of calls from `main`, the run has no double free and no use
  after free, and after each call returns no block is allocated. `globalOwn_no_ub` is the same from
  the start state, stated as "never UB".
- Accepted: `okFn_accepted`, `ok_sound` (an owner moved, used, and freed on both branches, called any
  number of times).
- Hole: `leakFn_rejected`, `leakFn_accepted_without`, `need_noOwnerGlobal`:
  `int *_Owned g; void f(void) { int *_Owned x = malloc(4); g = _Take(x); }` passes the per-function
  check with the rule off (the owner is handed on to `g`, as to an owning field, but `g`'s state at
  entry is unknown so the store cannot be checked), and two calls leave block 0 allocated with no
  global or local holding it. `takeFn_accepted_without` (`x = _Take(g); free(_Take(x));`) is accepted
  too and is safe, since the take nulls `g`: the hole is the leak, not a double free.
- The borrow half stays `Own`'s `noRefFields` (`need_noRefFields_global`).
- Gap: functions take no arguments and return nothing, so owners do not cross calls through
  parameters; that is `Leak`'s and `Core`'s ground.

## Section 7, row 4

> A global lock starts as `MUTEX_INIT`, and its address goes only to a function that takes, gives back or requires a lock

New Lean value: `Atomic (atomic_sound)`

- `SafeC.Atomic.atomic_sound`: if every thread passes the checker, no schedule produces a data race
  (two threads, same cell, one writes, not both atomic) or a write to `const` data. A lock's word is a
  cell reached atomically by `mtx_lock`/`mtx_unlock`; `mtx_init` at run time is a non-atomic write,
  and the lock's address handed to a function that is not a lock function counts as one (that
  function may do anything with it).
- Accepted: `good_accepted`, `good_sound` (two threads lock, add atomically, read a `const`, copy a
  `const` struct, load, unlock).
- Holes: `need_staticInit` (`mtx_init(&m, ...)` while another thread locks `m`), `need_lockAddr`
  (`log_lock(&m)` while another thread locks `m`); each accepted with its switch off and UB under the
  schedule `[0, 1]`.
- Gap: the lock is only its word; what the lock protects is `Thread.lean` and `Lock.lean`.

## Section 7, row 5

> An `_Atomic` object is reached only by atomic operations: not `atomic_init`, and not as `void *` except to `free`

New Lean value: `Atomic (atomic_sound); not modeled: free`

- `SafeC.Atomic.atomic_sound` as above: the model adds the non-atomic accesses `Thread.lean` lacks.
- Holes: `need_atomicOnly` (`atomic_init(&hits, 0)` while another thread does
  `atomic_fetch_add(&hits, 1)`), `need_atomicOnly_void` (a `memcpy` read through `void *`).
- Gap: `free` of an owned `_Atomic` block is not modeled (cells are globals; heap ownership is
  `Thread.lean`'s), and nothing orders two threads' accesses (no join, no lock guarding these cells),
  which is conservative: the rule bans these accesses whatever orders them.

## Section 7, row 6

> A struct or union holding an `_Atomic` or a lock is not copied, assigned or cleared whole

New Lean value: `Atomic (atomic_sound)`

- `SafeC.Atomic.atomic_sound` as above: a whole copy reads every cell of the struct non-atomically,
  an assignment or `memset` writes every cell.
- Holes: `need_noWhole_copy` (`struct stats mine = stats;` while another thread adds to `stats.n`),
  `need_noWhole_clear` (`memset(&stats, 0, sizeof stats)` likewise).
- Gap: unions are structs whose cells overlap, not modeled separately.

## Section 7, row 8

> A variable of the C library that any thread may change (`optind`, `timezone`, `h_errno`) is used only in `__unsafe`

New Lean value: `LibVar (libvar_sound)`

- `SafeC.LibVar.libvar_sound`: if the checker accepts every thread, no access outside `__unsafe` races
  with a library write (`getopt` writing `optind`) or with another thread's access, under every
  schedule. The library's writes among themselves are the library's contract, and `__unsafe` code is
  the programmer's (one thread runs), so neither is counted.
- Accepted: `good_accepted`, `good_sound` (`main` reads `optind` in `__unsafe`, both threads call the
  library).
- Hole: `need_libUnsafe` (`x = optind;` in one thread while another calls `getopt`).
- Gap: the theorem says only that checked code takes no part in a race on these variables, which is
  what the rule gives; it does not prove `__unsafe` uses are single-threaded.

## Section 7, row 9

> A `_Private` struct's fields are used only by `_Trusted` functions (`thread.h`'s handles)

New Lean value: `Private (private_sound)`

- `SafeC.Private.private_sound`: `thread_t` holds an id and a "not yet joined" flag; `thread_spawn`
  and `thread_join` keep "a set flag names a running thread, and no two set flags name the same one".
  A program that touches the fields only through them never joins a thread twice or joins one that
  never started (UB in POSIX); joining a handle whose flag is clear traps.
- Accepted: `good_accepted`, `good_sound` (two spawns, two joins, and a third join that traps).
- Hole: `need_privateOnly` (`t = spawn; join(t); t.joinable = true; join(t);` joins twice).
- Gap: one thread runs the handles (spawned threads' bodies are not modeled), and a whole copy of a
  handle is not modeled (that is the owner rule's).

## Section 7, row 10

> A signal handler calls nothing but `write` and `_exit`

New Lean value: `Signal (signal_sound)`

- `SafeC.Signal.signal_sound`: a signal may arrive before any step of `main`, any number of times,
  and runs the handler to its end. If the handler calls only `write` and `_exit`, no arrival pattern
  makes the run UB; calling a function that is not async-signal-safe while `main` is inside a library
  call is UB.
- Accepted: `goodH_accepted`, `good_sound` (`write` then `_exit`, while `main` calls `printf` twice).
- Hole: `need_onlySafe` (`printf` in the handler, the signal arriving inside `main`'s `printf`).
- Gap: the library is one piece of state (in a call or not); the handler's own memory accesses to
  program data are not modeled.

## Not finished

Nothing left unfinished. Considered and not done: extending `ThreadSound.lean` itself with the
non-atomic accesses (the brief's first suggestion) instead of a separate `Atomic` model; the separate
model proves the rule's content in about 200 lines, and merging it into `Thread.lean`'s 900-line
proof, so one theorem covers guarded, atomic and owned data together, is the follow-up.
