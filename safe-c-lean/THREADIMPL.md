# thread.h in safe-c-lean

`thread_sound` (THREADS.md) takes `spawn`, `join`, `lock` and `unlock` as
primitives with a fixed meaning. In C they are the `_Trusted` / `__unsafe`
functions of `safe-c-std/thread.h`, whose bodies the compiler does not check.
These files model that code and prove, for every schedule, that it is memory
safe and does what the abstract statements say, so the soundness theorem no
longer has to trust thread.h's code. What stays trusted is the meaning of
pthread, calloc and free (and the C compiler).

```
lake build      # green, no sorry, no warnings
bash check.sh   # every file imported, no sorry/axiom/admit/native_decide
```

## Files

| File | What |
|---|---|
| `SafeC/ThreadImpl.lean` | The language, thread.h's code in it, the client, the semantics, the abstract program |
| `SafeC/ThreadImplInv.lean` | The invariant (`Good`): where the caller is in spawn/join, what each handle holds, the abstract state it maps to |
| `SafeC/ThreadImplStep.lean` | Frame lemmas, the abstract steps, every step of a spawned thread |
| `SafeC/ThreadImplMain.lean` | Every step of the calling thread |
| `SafeC/ThreadImplSound.lean` | The theorems, the mutex lemmas, three concrete runs checked by `decide`, `#print axioms` |

## The model

State: run blocks (`struct NAME_run`, from calloc: alive, owner, the three
fields `fn`, `job`, `result`), job blocks (alive, owner), threads `0 .. n-1`
with their code and locals, which pthreads were joined, and mutex holders.
One step runs one instruction of the thread the schedule picks. `run F prog
sched fail k` is the state after `k` steps, where `sched k` picks the thread
and `fail k` says whether a calloc or pthread_create at step `k` fails, so
every interleaving and every pattern of failures is some pair.

Instructions: `x = NULL`, `x = y`, `x = calloc(...)` (null when `fail`),
`free(x)`, `x->f = y`, `x->f = NULL`, `y = x->f`, `if (x == 0) ... else ...`,
`ok = pthread_create(&id, NULL, start, x)` (returns 1 when `fail`, else starts
a thread running `start` with `arg = x`), `pthread_join(id, NULL)` (blocks
until that thread has no code left), `y = fn(x)`, `pthread_mutex_lock`,
`pthread_mutex_unlock`, the client's `malloc` of a job, and two ghost steps
that record which job a handle got and what join returned.

UB: use after free, double free, a race, a bad `pthread_join` (not a
created thread, joined twice, or the caller itself), and mutex misuse (relock
by the holder, unlock by a non-holder). Races are found by ownership, as in
Thread.lean: every block has a ghost owner thread, and touching a block
another thread owns is a race. Ownership moves only along the two
happens-before edges pthread gives: `pthread_create` gives the new thread the
argument block and the job it points to, and `pthread_join` gives the joiner
everything the joined thread owned. So every access that is not UB is
ordered after every earlier access to the same block.

The client is thread 0, a list of `x = malloc(...)`, `NAME_spawn(&h, fn,
_Take(x))` and `d = NAME_join(&h)` on any number of job variables and handles.
`WF` is what the compiler guarantees about it: a spawn takes a job variable
that holds a job and a handle not yet spawned; a join takes a spawned handle;
at the end every job was handed off and every handle joined. The job function
`fn` is one step: it needs the job alive and owned by the calling thread,
frees it, counts the call (ghost `calls`), and returns `F j`.

### thread.h, line by line

| thread.h | Model (`ThreadImpl.lean`) |
|---|---|
| call `NAME_spawn(&h, fn, _Take(x))` | `mov J (job x)`, `setNull (job x)` (spawnCode) |
| `t->run = NULL; t->id = NULL;` | `setNull (run h)`, `setNull (id h)` |
| `r = calloc(1, sizeof *r);` | `calloc R` |
| `if (!r) { t->result = fn(job); return; }` | `br R (inlCode h) ...`, inlCode = `call (res h) J` |
| `r->fn = fn; r->job = job;` | `setFn FN`, `store R fn FN`, `store R job J` |
| `if (pthread_create(&id, NULL, start, r) != 0)` | `create OK ID R`, `br OK (okCode h) (badCode h)` |
| `t->result = fn(_Take(r->job)); free(r); return;` | badCode: `load J R job`, `storeNull R job`, `call (res h) J`, `free R` |
| `t->id = id;` ... `t->run = r;` | okCode: `mov (id h) ID`, `mov (run h) R` |
| `NAME_start`: `r->result = r->fn(_Take(r->job))` | startCode: `load FN A fn`, `load J A job`, `storeNull A job`, `call Y J`, `store A result Y` |
| `NAME_join`: `r = _Take(t->run); if (!r)` | `mov R (run h)`, `setNull (run h)`, `br R (jinCode h d) (jthCode h d)` |
| `return t->result;` | jinCode: `mov (out d) (res h)` |
| `pthread_join(t->id, NULL); t->id = NULL;` | jthCode: `join (id h)`, `setNull (id h)` |
| `int result = r->result; free(r); return result;` | `load (out d) R result`, `free R` |
| `mutex_lock(l)`: `pthread_mutex_lock(&l->m)` | `lock l` |
| `mutex_unlock(l)`: `pthread_mutex_unlock(&l->m)` | `unlock l` |

The fields of the client's `struct NAME` handle (`t->run`, `t->id`,
`t->result`) are locals of the thread that owns the handle: the checker keeps
a `thread_t` from being sent, so only that thread touches it.

## The theorems

All in `ThreadImplSound.lean`, all for every `F`, every client with `WF`,
every `sched`, every `fail` and every `k`. `#print axioms` lists only
`propext`, `Classical.choice` and `Quot.sound` for each.

| Theorem | Statement |
|---|---|
| `thread_impl_safe` | `∃ c, run F prog sched fail k = .ok c`: no step is UB (no use after free or double free of a run block or a job, on any path; no race, so the thread's write of `r->result` is ordered before join's read by `pthread_join`; no bad join) and none traps |
| `thread_impl_once` | `c.calls j ≤ 1` at every reachable state: fn runs at most once per job |
| `thread_impl_join_result` | `c.got j = some v → v = F j`: every join returns fn's result for the job its handle was given |
| `thread_impl_end` | once the client has finished (`c.code 0 = []`): no run block is alive (no leak), every job `j < c.jnext` was run by fn exactly once and is gone, and every pthread was joined |
| `thread_impl_refines` | some abstract schedule takes Thread.lean's program to a state with the same live jobs, and to a finished main thread when the client has finished |
| `mutex_lock_refines` | for any thread not holding the mutex, in any state: takes it when free and blocks when held, as abstract `lock` does, with equal holders after |
| `mutex_unlock_refines` | the holder's unlock releases it, as abstract `unlock` does |
| `mutex_misuse` | relock by the holder and unlock by a non-holder (undefined for a default POSIX mutex) are exactly the uses `chk1` rejects |

### The refinement

The abstract program (`absProg`) is the same client in Thread.lean's
language: `x = malloc` is `new`, spawn is `thread_spawn(&h, worker, _Take(x))`,
join is `thread_join(&h)`, and the worker frees its parameter (fn consumes
its job). Thread.lean's `spawn` starts a new thread; it has no way to say
"ran inline". The refinement is a step simulation, carried by the invariant
`Good`, in which each implementation step is zero or one abstract steps:

- the abstract spawn happens where the job leaves the calling thread: at a
  successful `pthread_create` (the job and run block now belong to the new
  pthread, the job to the new abstract thread);
- when calloc or pthread_create fails, the inline `fn(job)` is two abstract
  steps: the abstract spawn, then the new abstract thread's whole run
  (`free(job)`). So inline execution is the schedule of the abstract spawn
  in which the new thread runs to completion at once;
- the abstract worker's `free(job)` happens at start's call of fn;
- the abstract join happens at `pthread_join` (thread path) or where join
  reads `t->result` (inline path); the abstract thread has finished by then;
- every other step is a stutter.

Thread.lean's `join` returns no value, so "join returns that call's result"
is stated on the implementation side, through the ghost `got`
(`thread_impl_join_result`).

The concrete runs in `ThreadImplSound.lean` (`demo`, checked by `decide`)
show the hypotheses are not vacuous: a client with `WF`, run down each of
spawn's three paths (thread, calloc failing, pthread_create failing), ends
with fn run once, its result returned and no run block alive.

## What stays trusted

- The meaning of the pthread primitives as modeled: `pthread_create` either
  fails and starts nothing, or starts a thread running `start(arg)` with
  everything the creator wrote visible to it; `pthread_join` returns once that
  thread has returned, with everything it wrote visible to the joiner, and is
  UB on a thread that is not joinable; `pthread_mutex_lock`/`unlock` on a
  default mutex take, block and release as POSIX says.
- calloc returns null or a fresh zeroed block; free ends a block.
- The C compiler compiles thread.h's code to what the model says, and C11's
  data-race-free guarantee: since no modeled access races, sequentially
  consistent interleaving describes the program.
- That the client's code is what Thread.lean's checker accepts, that `fn`
  consumes its job (ThreadSound covers fn's body), and `WF`.

## What is not covered

- The client is one thread running a straight-line list of malloc, spawn and
  join. Spawned threads run only start; fn is one atomic step that does not
  itself spawn, join or lock. A client with branches or loops, or several
  threads that spawn, is not modeled.
- Mutexes are proved one step at a time for any thread, not inside the
  client: they touch only the holder, which nothing in the invariant reads
  (`Good.holder`).
- `fn` returns `F j`, a function of the job; its own memory effects other
  than freeing the job are ThreadSound's business.
- Memory is interleaved one instruction at a time; weak-memory behaviour is
  covered only through the trusted data-race-free guarantee above.
- The refinement relates states (live jobs, a finished main thread) along a
  step simulation; it is not stated as trace inclusion.

## Bugs found

None. Every path, including both failure paths, is memory safe, frees the
run block exactly once, runs fn exactly once, and returns its result.
