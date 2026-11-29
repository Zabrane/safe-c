# Threads in safe-c-lean

A Lean model of Safe C's rules for threads: `thread_spawn` moves an owner
into the new thread, a spawned function's parameter owns everything it points
to, and `_Guarded_by` data is only touched with its lock held:

```c
struct job { int *_Owned data; size_t n; };     /* owns everything it points to */
int work(struct job *_Owned j);                   /* the thread frees j */
thread_spawn(&h, work, _Take(j));                 /* j moves into the thread */
int r = thread_join(&h);

struct mutex lock;  int hits _Guarded_by(lock);   /* only with lock held */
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
theorem thread_sound (P : List Fn) (h : check Rules.full P = true) (sched : Nat → Nat)
    (fuel : Nat) : (run P sched fuel).isUB = false
```

`sched k` is the thread that runs at step `k`, so every interleaving of the
threads is some `sched`. If every body in `P` passes the checker under the
full rules, no run of `main` (function 0, no parameters) reaches UB, whatever
the schedule and however many steps it takes. The UB kinds are
`useAfterFree`, `doubleFree` and `race`. What is left is `ok` or `trap` (a
null dereference, a join of a handle that was never set, an unlock of a lock
the thread does not hold). `#print axioms` lists only `propext`,
`Classical.choice` and `Quot.sound`.

### Semantics

The state is a pool of threads `0 .. n-1`, each with the function it runs, its
locals and the statements it has left; a heap of one-cell blocks; a holder for
each lock. One step runs one statement of the thread the schedule picks. A
thread that has finished, does not exist, or is blocked (on `lock` of a held
lock, or `join` of a running thread) does nothing that step.

Types of locals: `int *_Owned` (`own`, which also stands for a `struct job
*_Owned` that owns everything it points to), `int *` (`bor`), `struct view
*_Owned` whose block holds an `int *` (`box`, the type S2 forbids sending),
and `thread_t` (`hnd`). Statements: `x = malloc(...)`, `free(_Take(x))`, `p =
&*x`, `p = q`, `*p` and `*p = 0`, `j->p = p`, `p = j->p`, `hits` and
`hits++` for guarded cell `g`, `p = &hits`, `lock`, `unlock`,
`thread_spawn(&h, f, _Take(x))` and `thread_join(&h)`.

The race UB is ghost state, as in a data race detector:

- Every heap block belongs to one thread: the one that allocated it, until a
  spawn moves it. A thread that reads, writes or frees a block that belongs
  to another thread races with it.
- Guarded cell `g` is guarded by lock `g`. A thread that reads, writes or
  dereferences a pointer to it without holding lock `g` races with any
  thread that does.

This counts more as UB than C does (two reads are not a race in C, and a
thread touching another's block when that thread is idle is not either), so
the theorem is stronger than it needs to be. Each counterexample below comes
with a schedule in which the other access really is a conflicting one: the
other thread writes or frees.

`thread_spawn(&h, f, _Take(x))` starts thread `n` running `f` with `x`'s value
as its parameter, leaves null in `x`, and hands the block `x` owned to thread
`n`. For a borrow parameter (allowed only with S2 off) the value is copied and
nothing moves. Blocks the moved block points to (a `box`'s borrow) do not
move; that is what S2 is for.

### Proof idea

The checker keeps, per local, the loans a borrow may come from (for a `box`,
what its block holds): `own x`, what owner `x` owns now; `guard g`, cell `g`;
`par`, what the parameter brought. It also keeps the locks held.

The invariant, per thread: its remaining statements check from some abstract
state; it holds exactly the locks that state lists; its owners are null or
point at live blocks that belong to it; and every borrow it may still use is
null, points at the block one of its owners owns now, or at a guarded cell
whose lock it holds. Across threads: no two owners anywhere point at the same
block, and only existing threads hold locks.

Each step keeps the invariant. A spawn moves exactly the block `x` owned;
S1 ends every borrow of it in the spawner, S2 means the new thread starts
with no borrows at all, and every other thread is untouched because none of
their owners or borrows reach that block. A free ends the loans of one owner.
An unlock ends the `guard` loans of that lock (S4). A guarded access needs
the lock (S3), and the invariant says the thread then holds it.

## Rules, and what each counterexample shows

`hole R P s k`: `P` is accepted by `R`, rejected by `Rules.full`, and reaches
UB `k` under schedule `s`.

| Rule | What it says | Counterexamples | UB |
|---|---|---|---|
| S1 `move` | A spawn ends every borrow of what the moved owner owns | `need_move` (the thread writes and frees `j`, then the spawner reads through `b = &*j`), `need_move_race` (the spawner reads while the thread has `j`) | use after free, race |
| S2 `send` | A spawned function's parameter owns everything it points to | `need_send` (`j->p = &*x`, spawn `j`, the spawner frees `x`, the thread reads `*j->p`), `need_send_borrow` (a plain `int *` parameter, read while the spawner writes) | use after free, race |
| S3 `guarded` | A guarded cell is named (read, written, or its address taken) only with its lock held | `need_guarded` (`hits++` without the lock), `need_guarded_addr` (`p = &hits; *p = 1;` without the lock) | race |
| S4 `unlockEnds` | An unlock ends every borrow of the cells that lock guards | `need_unlockEnds` (`p = &hits; unlock; *p = 1;`), `need_unlockEnds_box` (the borrow kept in a box) | race |

The proof needed no rule beyond these four. Two things it showed about them:

- S3 has to cover taking the address, not only reads and writes:
  `need_guarded_addr` passes S4 because the borrow is never alive across an
  unlock.
- S2 is needed even when nothing moves: with a borrow parameter
  (`need_send_borrow`) S1 has nothing to end, and the new thread borrows the
  spawner's heap directly.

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

Idioms accepted under the full rules, each with the theorem applied to it:
`spawn_join_ok` (spawn, the thread frees the job, join), `counter_ok` (two
threads and `main` increment `hits` under its lock), `reuse_ok` (the spawner
keeps using a borrow of its other owner after the spawn). `moved_traps`: using
`j` itself after `_Take(j)` is a null dereference, which traps.

## What the model does not cover

- **Plain globals.** The compiler rejects a global any thread could change
  unless it is `_Thread_local`, `_Atomic`, guarded, `const` or `__unsafe`
  (safe-c-docs/rules.md, section 7). That rule is not modeled here: the model
  has only guarded cells.
- **One lock per cell.** Cell `g` is guarded by lock `g`. Several cells under
  one lock, and locks passed around as values, are not modeled.
- **One level of ownership.** `own` stands for a struct that owns everything
  it points to, and the thread frees it with one `free`. Nested owners and
  `_Static` pointers are not modeled; a sendable type here is exactly `own`.
- **Nothing comes back through `join`.** The thread's `int` result is not
  modeled, nor are pointers returned to the joiner.
- **No branches, loops or calls** inside a body; a body is a list of
  statements. Threads are started only by `thread_spawn`.
- **Sequentially consistent interleaving.** Each step is atomic. Programs the
  rules accept have no data races in this model, so under the C memory
  model they behave as some interleaving; atomics, condition variables and
  detached threads are not modeled.
- **Deadlock and leaks are not UB.** A thread blocked forever, a thread that
  ends holding a lock, and a job that is never freed all pass.
- **The checker is not the compiler.** It is rewritten here from the rules.
  The theorem says nothing about the C++ code.
