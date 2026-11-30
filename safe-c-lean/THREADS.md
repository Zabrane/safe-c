# Threads in safe-c-lean

A Lean model of Safe C's rules for threads: `thread_spawn` moves an owner
into the new thread, a spawned function's parameter owns everything it points
to, `_Guarded_by` data is only touched with its lock held, and a global any
thread could change is guarded, `_Atomic`, `_Thread_local` or `const`:

```c
struct job { int *_Owned data; size_t n; };     /* owns everything it points to */
int work(struct job *_Owned j);                   /* the thread frees j */
thread_spawn(&h, work, _Take(j));                 /* j moves into the thread */
int r = thread_join(&h);

struct mutex lock;
int hits _Guarded_by(lock);                       /* only with lock held */
int misses _Guarded_by(lock);                     /* same lock */
_Atomic int count;                                /* atomic_fetch_add(&count, 1), no lock */
_Thread_local int mine;                           /* one per thread, no lock */
const int limit = 8;                              /* read only */
int bad;                                          /* rejected (S5) */
```

Programs are lists of functions, and each thread runs one of them. The
checker looks at one body at a time and reads only the signature of a
function that is spawned, as the compiler does. There is a soundness theorem
for the full rule set that holds for every schedule, and for every rule a
program that passes the checker without that rule and reaches UB under some
schedule.

```
lake build      # green, no sorry, no warnings
```

## Files

- `SafeC/Thread.lean`: syntax, the interleaving semantics, the `Rules`
  switches and the checker (`chk1` for one statement, `chkList`, `chkFn`,
  `check`).
- `SafeC/ThreadSound.lean`: the invariant, the proof, the main theorem, and
  `#print axioms thread_sound`.
- `SafeC/ThreadHoles.lean`: the counterexamples, each with the schedule that
  reaches UB, and the accepted idioms, all checked by `decide` in the kernel.

## The theorem

```lean
theorem thread_sound (G : List GK) (P : List Fn) (h : check Rules.full G P = true)
    (sched : Nat → Nat) (fuel : Nat) : (run G P sched fuel).isUB = false
```

`G` gives the kind of each global (`GK`: `guarded l`, `atomic`, `tls`,
`const`, `plain`; an undeclared global counts as `plain`). `sched k` is the
thread that runs at step `k`, so every interleaving of the threads is some
`sched`. If every body in `P` passes the checker under the full rules, no run
of `main` (function 0, no parameters) reaches UB, whatever the schedule and
however many steps it takes. The UB kinds are `useAfterFree`, `doubleFree`,
`race` and `constWrite`. What is left is `ok` or `trap` (a null dereference,
including an atomic op through a null pointer; a join of a handle that was
never set; an unlock of a lock the thread does not hold). `#print axioms`
lists only `propext`, `Classical.choice` and `Quot.sound`.

### Semantics

The state is a pool of threads `0 .. n-1`, each with the function it runs, its
locals and the statements it has left; a heap of one-cell blocks; a holder for
each lock; and a ghost history of accesses to each plain global. One step runs
one statement of the thread the schedule picks. A thread that has finished,
does not exist, or is blocked (on `lock` of a held lock, or `join` of a
running thread) does nothing that step.

Types of locals: `int *_Owned` (`own`, which also stands for a `struct job
*_Owned` that owns everything it points to), `int *` (`bor`), `struct view
*_Owned` whose block holds an `int *` (`box`, the type S2 forbids sending),
and `thread_t` (`hnd`). Statements: `x = malloc(...)`, `free(_Take(x))`, `p =
&*x`, `p = q`, `*p` and `*p = 0`, `j->p = p`, `p = j->p`, a read or write of
global `g` by name (`gacc g w`: `hits++`, `atomic_fetch_add(&count, 1)`,
`mine++`, `limit`), `p = &g`, `lock`, `unlock`, `thread_spawn(&h, f,
_Take(x))` and `thread_join(&h)`. On an `_Atomic` global, `gacc` and `*p`
are the atomic ops (`atomic_load`, `atomic_store`, `atomic_fetch_add`): they
reach memory through their pointer as `*p` does, so a null pointer traps.

The race UB is ghost state, as in a data race detector:

- Every heap block belongs to one thread: the one that allocated it, until a
  spawn moves it. A thread that reads, writes or frees a block that belongs
  to another thread races with it.
- A global guarded by lock `l` (several globals may name the same `l`): a
  thread that reads, writes or dereferences a pointer to it without holding
  `l` races with any thread that does.
- An `_Atomic` global never races (C11 7.17).
- A `_Thread_local` global is one cell per thread. Naming it reaches the
  running thread's copy; `p = &mine` points at that copy, and a different
  thread that dereferences `p` races with the owner of the copy.
- A `const` global may be read by anyone; a write, by name or through a
  pointer, is `constWrite` UB (C11 6.7.3p6).
- A plain global races when another thread touched it before and one of the
  two accesses is a write. The history ignores the order `spawn` and `join`
  give, so a write before a spawn and a read in the new thread count too.

This counts more as UB than C does (two reads of a guarded cell are not a
race in C, a thread touching another's block when that thread is idle is not
either, nor are plain accesses ordered by spawn or join), so the theorem is
stronger than it needs to be. Each counterexample below comes with a schedule
in which the other access really is a conflicting one: the other thread
writes or frees, and is running.

`thread_spawn(&h, f, _Take(x))` starts thread `n` running `f` with `x`'s value
as its parameter, leaves null in `x`, and hands the block `x` owned to thread
`n`. For a borrow parameter (allowed only with S2 off) the value is copied and
nothing moves. Blocks the moved block points to (a `box`'s borrow) do not
move; that is what S2 is for.

### Proof idea

The checker keeps, per local, the loans a borrow may come from (for a `box`,
what its block holds): `own x`, what owner `x` owns now; `guard l`, a cell
lock `l` guards; `atom`, an `_Atomic` global; `ro`, a `const` global; `tls`,
this thread's copy of a `_Thread_local`; `par`, what the parameter brought.
It also keeps the locks held.

The invariant, per thread: its remaining statements check from some abstract
state; it holds exactly the locks that state lists; its owners are null or
point at live blocks that belong to it; and every borrow it may still use is
null, points at the block one of its owners owns now, at a cell guarded by a
lock it holds, at an `_Atomic` or `const` global, or at its own copy of a
`_Thread_local`. Across threads: no two owners anywhere point at the same
block, and only existing threads hold locks. Plain globals need nothing in
the invariant: S5 means no thread names one, so no pointer to one exists.

Each step keeps the invariant. A spawn moves exactly the block `x` owned;
S1 ends every borrow of it in the spawner, S2 means the new thread starts
with no borrows at all, and every other thread is untouched because none of
their owners or borrows reach that block. A free ends the loans of one owner.
An unlock ends the `guard` loans of that lock (S4), which covers every cell
it guards. A guarded access needs the lock (S3), and the invariant says the
thread then holds it. An atomic access is safe in any state. A
`_Thread_local` access by name reaches the thread's own copy; a `tls` loan
never ends, and S2 keeps it from reaching another thread (a sent value is an
owner, and the new thread starts with no borrows). A write through a borrow
whose loans include `ro` is rejected (S6), so a write never reaches a
`const` global.

## Rules, and what each counterexample shows

`hole R P s k`: `P` is accepted by `R`, rejected by `Rules.full`, and reaches
UB `k` under schedule `s`.

| Rule | What it says | Counterexamples | UB |
|---|---|---|---|
| S1 `move` | A spawn ends every borrow of what the moved owner owns | `need_move` (the thread writes and frees `j`, then the spawner reads through `b = &*j`), `need_move_race` (the spawner reads while the thread has `j`) | use after free, race |
| S2 `send` | A spawned function's parameter owns everything it points to | `need_send` (`j->p = &*x`, spawn `j`, the spawner frees `x`, the thread reads `*j->p`), `need_send_borrow` (a plain `int *` parameter, read while the spawner writes), `need_send_tls` (`p = &mine` sent as an `int *`, read while the spawner writes `mine`) | use after free, race |
| S3 `guarded` | A guarded cell is named (read, written, or its address taken) only with its lock held | `need_guarded` (`hits++` without the lock), `need_guarded_addr` (`p = &hits; *p = 1;` without the lock) | race |
| S4 `unlockEnds` | An unlock ends every borrow of every cell that lock guards | `need_unlockEnds` (`p = &hits; unlock; *p = 1;`), `need_unlockEnds_box` (the borrow kept in a box), `need_unlockEnds_shared` (`p = &misses`, the second cell under the same lock) | race |
| S5 `noPlain` | A plain mutable global is rejected: a global any thread could change is guarded, `_Atomic`, `_Thread_local` or `const` | `need_noPlain` (two threads write `bad`), `need_noPlain_addr` (`p = &bad; *p = 2;` while the thread writes `bad`) | race |
| S6 `constRO` | A `const` global is not written, by name or through a pointer | `need_constRO` (`limit = 1;`), `need_constRO_ptr` (`p = &limit; *p = 1;`) | write to const |

Each switch has a counterexample, so none can be dropped. The proof needed no
rule beyond these six; atomics and `_Thread_local` needed no switch of their
own (an atomic op never races, and the only way a `_Thread_local` address
reaches another thread is through a spawn, which S2 closes). Things the proof
showed about the rules:

- S3 has to cover taking the address, not only reads and writes:
  `need_guarded_addr` passes S4 because the borrow is never alive across an
  unlock.
- S2 is needed even when nothing moves: with a borrow parameter
  (`need_send_borrow`) S1 has nothing to end, and the new thread borrows the
  spawner's heap directly.
- S4 has to end loans by lock, not by cell: with several cells under one lock
  (`need_unlockEnds_shared`) the borrow of `misses` must end at the unlock of
  `m` as the borrow of `hits` does. The loan names the lock, so one unlock
  ends them all.
- The compiler rejects keeping a `_Thread_local`'s address at all
  (`int *p = &mine;` stored). The model accepts it inside the thread and
  shows that is safe; sending it is what races, and S2 rejects that.

In this model S4 could be replaced by checking the lock set at every
dereference of a pointer that may point at guarded data. The compiler checks
S3 by the global's name, so S4 is what covers pointers to it.

Conditions built into the checker rather than rules with a switch:

- The argument's type equals the spawned function's one parameter type. The
  theorem needs this: a borrow passed for an owner parameter would hand the
  spawner's block to the thread, which frees it while the spawner's owner
  still points at it. The compiler gets this from C's type rules.
- `unlock` of a lock the body does not hold, and `lock` of one it already
  holds, are rejected. At run time these abort or deadlock; neither is UB
  here.
- `main` has no parameters.

- A write through a pointer to `const` is rejected because the `ro` loan is
  among the pointer's loans. The compiler gets this from C's `const int *`
  type; the loan stands in for the type.

Idioms accepted under the full rules, each with the theorem applied to it:
`spawn_join_ok` (spawn, the thread frees the job, join), `counter_ok` (two
threads and `main` increment `hits` under its lock), `reuse_ok` (the spawner
keeps using a borrow of its other owner after the spawn), `atomics_ok` (two
threads and `main` `atomic_fetch_add` the same `count` with no lock, one by
name and one through `p = &count`, and read `limit`), `tls_ok` (each thread
bumps its own `mine`, by name and through `&mine`), `two_cells_ok` (`hits`
and `misses` under one lock in two threads). `moved_traps`: using `j` itself
after `_Take(j)` is a null dereference, which traps. `atomic_null_traps`:
`atomic_fetch_add(p, 1)` with `p` null traps, as `*p` does.

## What the model does not cover

- **`__unsafe` globals.** A plain global marked `__unsafe` (one thread sets
  it before the others start) is outside the theorem, as all `__unsafe` code
  is. Static locals are not modeled separately; they follow the same rule as
  globals.
- **Locks are fixed.** Each guarded global names one global lock in `G`.
  Locks passed around as values, locks inside structs, and `_Guarded_by` on a
  struct field are not modeled.
- **Globals hold one `int`.** Guarded arrays and structs (`&table[1]`,
  `&one.w[0]`) are one cell here; the compiler's rule that no pointer into
  guarded data is kept is modeled by S3 and S4 on that cell. `_Atomic`
  objects on the heap or in a struct, `_Atomic` pointers, and
  `atomic_compare_exchange` are not modeled.
- **Pointer types are loans.** `const int *` and `_Atomic int *` are not
  separate types: a borrow's loans say what it may point at, and S6 reads
  them. The compiler gets the same result from C's type rules.
- **One level of ownership.** `own` stands for a struct that owns everything
  it points to, and the thread frees it with one `free`. Nested owners and
  `_Static` pointers are not modeled; a sendable type here is exactly `own`.
- **Nothing comes back through `join`.** The thread's `int` result is not
  modeled, nor are pointers returned to the joiner.
- **No branches, loops or calls** inside a body; a body is a list of
  statements. Threads are started only by `thread_spawn`.
- **Sequentially consistent interleaving.** Each step is atomic. Programs the
  rules accept have no data races in this model, so under the C memory
  model they behave as some interleaving. Atomic ops are modeled as
  `memory_order_seq_cst`, the default for `atomic_load`, `atomic_store` and
  `atomic_fetch_add`; the `_explicit` forms with weaker orders, condition
  variables and detached threads are not modeled. The atomic value is not
  stored, so nothing here says a relaxed load sees a write in time.
- **Deadlock and leaks are not UB.** A thread blocked forever, a thread that
  ends holding a lock, and a job that is never freed all pass.
- **The checker is not the compiler.** It is rewritten here from the rules.
  The theorem says nothing about the C++ code.
