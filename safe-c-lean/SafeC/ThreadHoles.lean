-- Thread rules: for each of S1-S6, a program that passes the checker with
-- only that rule off and reaches UB under one schedule; then accepted idioms
-- under the full rules. All checked by evaluation in the kernel.
import SafeC.ThreadSound

namespace SafeC.Thr

open Stmt

/-- The globals every example uses, with `struct mutex m;` as lock 0:
`int hits _Guarded_by(m);` (0), `int misses _Guarded_by(m);` (1),
`_Atomic int count;` (2), `_Thread_local int mine;` (3),
`const int limit = 8;` (4), `int bad;` (5). -/
def globs : List GK := [.guarded 0, .guarded 0, .atomic, .tls, .const, .plain]

def ubOf : Out → Option UB
  | .ub k => some k
  | _ => none

/-- Run with schedule `s` (thread 0 once it runs out). -/
def ubR (P : List Fn) (s : List Nat) : Option UB := ubOf (run globs P (fun k => s.getD k 0) (s.length + 1))

/-- Accepted with the rules `R`, rejected with all of them, and UB under
schedule `s`. -/
def hole (R : Rules) (P : List Fn) (s : List Nat) (k : UB) : Prop :=
  check R globs P = true ∧ ubR P s = some k ∧ check Rules.full globs P = false

instance (R : Rules) (P : List Fn) (s : List Nat) (k : UB) : Decidable (hole R P s k) := by
  unfold hole; infer_instance

def mainFn (locals : List Ty) (b : List Stmt) : Fn := ⟨[], locals, b⟩

/-- `int work(struct job *_Owned j) { *j = 1; free(_Take(j)); }` -/
def work : Fn := ⟨[.own], [], [deref 0 true, free 0]⟩

/-- `int inc(struct job *_Owned j) { lock(&m); hits++; unlock(&m); free(_Take(j)); }` -/
def inc : Fn := ⟨[.own], [], [lock 0, gacc 0 true, unlock 0, free 0]⟩

/-! ## Each rule is necessary -/

/-- S1. `b = &*j; thread_spawn(&h, work, _Take(j)); *b;` (variables `j`, `b`,
`h`). The thread writes `*j` and frees it, then the spawner reads it. -/
theorem need_move :
    hole { Rules.full with move := false }
      [mainFn [.own, .bor, .hnd] [new 0, borrow 1 0, spawn 1 0 2, deref 1 false], work]
      [0, 0, 0, 1, 1, 0] .useAfterFree := by decide

/-- The same, run so that the spawner reads while the thread still has `j`. -/
theorem need_move_race :
    hole { Rules.full with move := false }
      [mainFn [.own, .bor, .hnd] [new 0, borrow 1 0, spawn 1 0 2, deref 1 false], work]
      [0, 0, 0, 0] .race := by decide

/-- S2. `struct view { int *p; }`: `j->p = &*x; thread_spawn(&h, work, _Take(j));
free(_Take(x));` and the thread reads `*j->p` (variables `x`, `j`, `b`, `h`). -/
theorem need_send :
    hole { Rules.full with send := false }
      [mainFn [.own, .box, .bor, .hnd]
        [new 0, new 1, borrow 2 0, setp 1 2, spawn 1 1 3, free 0],
       ⟨[.box], [.bor], [getp 1 0, deref 1 false, free 0]⟩]
      [0, 0, 0, 0, 0, 0, 1, 1] .useAfterFree := by decide

/-- S2 for a plain borrow parameter: `int work(int *p)`, `thread_spawn(&h,
work, &*x); *x = 1;` while the thread reads `*p`. -/
theorem need_send_borrow :
    hole { Rules.full with send := false }
      [mainFn [.own, .bor, .hnd] [new 0, borrow 1 0, spawn 1 1 2, deref 0 true, join 2, free 0],
       ⟨[.bor], [], [deref 0 false]⟩]
      [0, 0, 0, 1] .race := by decide

/-- S3. `hits++` without the lock while `inc` holds it. -/
theorem need_guarded :
    hole { Rules.full with guarded := false }
      [mainFn [.own, .hnd] [new 0, spawn 1 0 1, gacc 0 true], inc]
      [0, 0, 1, 1, 0] .race := by decide

/-- S3 covers taking the address: `p = &hits; *p = 1;` without the lock. -/
theorem need_guarded_addr :
    hole { Rules.full with guarded := false }
      [mainFn [.own, .bor, .hnd] [new 0, spawn 1 0 2, gaddr 1 0, deref 1 true], inc]
      [0, 0, 1, 1, 0, 0] .race := by decide

/-- S4. `lock(&m); p = &hits; unlock(&m); *p = 1;` while `inc` holds the lock. -/
theorem need_unlockEnds :
    hole { Rules.full with unlockEnds := false }
      [mainFn [.own, .bor, .hnd] [new 0, spawn 1 0 2, lock 0, gaddr 1 0, unlock 0, deref 1 true],
       inc]
      [0, 0, 0, 0, 0, 1, 1, 0] .race := by decide

/-- S4 also ends a borrow stored in a box: `j->p = &hits; unlock(&m);
q = j->p; *q = 1;` -/
theorem need_unlockEnds_box :
    hole { Rules.full with unlockEnds := false }
      [mainFn [.own, .box, .bor, .hnd]
        [new 0, spawn 1 0 3, new 1, lock 0, gaddr 2 0, setp 1 2, unlock 0, getp 2 1, deref 2 true],
       inc]
      [0, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0] .race := by decide

/-- `int inc2(struct job *_Owned j) { lock(&m); hits++; misses++; unlock(&m);
free(_Take(j)); }`: two cells under one lock. -/
def inc2 : Fn := ⟨[.own], [], [lock 0, gacc 0 true, gacc 1 true, unlock 0, free 0]⟩

/-- S4 ends borrows of every cell the lock guards, not only one:
`lock(&m); p = &misses; unlock(&m); *p = 1;` while `inc2` holds `m` and
writes `misses`. -/
theorem need_unlockEnds_shared :
    hole { Rules.full with unlockEnds := false }
      [mainFn [.own, .bor, .hnd] [new 0, spawn 1 0 2, lock 0, gaddr 1 1, unlock 0, deref 1 true],
       inc2]
      [0, 0, 0, 0, 0, 1, 1, 1, 0] .race := by decide

/-- S2 also keeps a `_Thread_local`'s address in its thread: `int peek(int
*p) { return *p; }`, `p = &mine; thread_spawn(&h, peek, p); mine = 1;` while
the thread reads the spawner's `mine`. -/
theorem need_send_tls :
    hole { Rules.full with send := false }
      [mainFn [.bor, .hnd] [gaddr 0 3, spawn 1 0 1, gacc 3 true, join 1],
       ⟨[.bor], [], [deref 0 false]⟩]
      [0, 0, 0, 1] .race := by decide

/-- `int poke(struct job *_Owned j) { bad = 1; free(_Take(j)); }` -/
def poke : Fn := ⟨[.own], [], [gacc 5 true, free 0]⟩

/-- S5. A plain global `int bad;`: the thread writes it, then `main` does,
with no lock. -/
theorem need_noPlain :
    hole { Rules.full with noPlain := false }
      [mainFn [.own, .hnd] [new 0, spawn 1 0 1, gacc 5 true, join 1], poke]
      [0, 0, 1, 0] .race := by decide

/-- S5 covers the address too: `p = &bad; *p = 2;` -/
theorem need_noPlain_addr :
    hole { Rules.full with noPlain := false }
      [mainFn [.own, .bor, .hnd] [new 0, spawn 1 0 2, gaddr 1 5, deref 1 true, join 2], poke]
      [0, 0, 1, 0, 0] .race := by decide

/-- S6. `limit = 1;` for `const int limit`. -/
theorem need_constRO :
    hole { Rules.full with constRO := false } [mainFn [] [gacc 4 true]] [0] .constWrite := by
  decide

/-- S6 through a pointer: `p = &limit; *p = 1;` (C's `const int *` type is
what rejects this in the compiler). -/
theorem need_constRO_ptr :
    hole { Rules.full with constRO := false } [mainFn [.bor] [gaddr 0 4, deref 0 true]] [0, 0]
      .constWrite := by decide

/-! ## Accepted idioms -/

def fine (P : List Fn) : Prop := check Rules.full globs P = true

instance (P : List Fn) : Decidable (fine P) := by unfold fine; infer_instance

/-- `thread_spawn(&h, work, _Take(j)); r = thread_join(&h);`: the thread frees `j`. -/
def spawnJoin : List Fn := [mainFn [.own, .hnd] [new 0, spawn 1 0 1, join 1], work]

theorem spawn_join_ok : fine spawnJoin := by decide

/-- Two threads and `main` increment `hits` under its lock. -/
def counter : List Fn :=
  [mainFn [.own, .own, .hnd, .hnd]
    [new 0, spawn 1 0 2, new 1, spawn 1 1 3, lock 0, gacc 0 true, unlock 0, join 2, join 3], inc]

theorem counter_ok : fine counter := by decide

/-- The spawner keeps using its other data: `b = &*y; thread_spawn(&h, work,
_Take(x)); *b = 1; free(_Take(y)); thread_join(&h);` -/
def reuse : List Fn :=
  [mainFn [.own, .own, .bor, .hnd]
    [new 0, new 1, borrow 2 1, spawn 1 0 3, deref 2 true, free 1, join 3], work]

theorem reuse_ok : fine reuse := by decide

/-- Moved data is gone: using `j` after the spawn is a null dereference, which
traps rather than racing. -/
theorem moved_traps :
    fine [mainFn [.own, .hnd] [new 0, spawn 1 0 1, deref 0 true], work] ∧
      ubR [mainFn [.own, .hnd] [new 0, spawn 1 0 1, deref 0 true], work] [0, 0, 0] = none := by
  decide

/-- Two threads and `main` bump `count` with no lock: `atomic_fetch_add(&count,
1)` by name in one thread, `p = &count; atomic_fetch_add(p, 1)` in the other,
then `main` adds and reads it and reads `limit`. -/
def atomics : List Fn :=
  [mainFn [.own, .own, .hnd, .hnd]
    [new 0, spawn 1 0 2, new 1, spawn 2 1 3, gacc 2 true, gacc 2 false, gacc 4 false,
     join 2, join 3],
   ⟨[.own], [], [gacc 2 true, free 0]⟩,
   ⟨[.own], [.bor], [gaddr 1 2, deref 1 true, deref 1 false, free 0]⟩]

theorem atomics_ok : fine atomics := by decide

/-- Each thread bumps its own `mine`, by name and through `p = &mine`, with
no lock; `main` bumps its own too. -/
def tlsCounter : List Fn :=
  [mainFn [.own, .own, .hnd, .hnd]
    [new 0, spawn 1 0 2, new 1, spawn 1 1 3, gacc 3 true, join 2, join 3],
   ⟨[.own], [.bor], [gacc 3 true, gaddr 1 3, deref 1 true, free 0]⟩]

theorem tls_ok : fine tlsCounter := by decide

/-- `hits` and `misses` under the one lock `m`, in two threads. -/
def twoCells : List Fn :=
  [mainFn [.own, .hnd] [new 0, spawn 1 0 1, lock 0, gacc 1 true, gacc 0 false, unlock 0, join 1],
   inc2]

theorem two_cells_ok : fine twoCells := by decide

/-- `atomic_fetch_add(p, 1)` with `p` null traps, as `*p` does; it is not UB. -/
theorem atomic_null_traps :
    fine [mainFn [.bor] [deref 0 true]] ∧
      (match run globs [mainFn [.bor] [deref 0 true]] (fun _ => 0) 1 with
       | .trap => true | _ => false) = true := by decide

/-- The theorem applies to each accepted program, for every schedule. -/
theorem atomics_sound (sched : Nat → Nat) (fuel : Nat) :
    (run globs atomics sched fuel).isUB = false :=
  thread_sound _ _ atomics_ok sched fuel

theorem tls_sound (sched : Nat → Nat) (fuel : Nat) :
    (run globs tlsCounter sched fuel).isUB = false :=
  thread_sound _ _ tls_ok sched fuel

theorem two_cells_sound (sched : Nat → Nat) (fuel : Nat) :
    (run globs twoCells sched fuel).isUB = false :=
  thread_sound _ _ two_cells_ok sched fuel

theorem counter_sound (sched : Nat → Nat) (fuel : Nat) : (run globs counter sched fuel).isUB = false :=
  thread_sound _ _ counter_ok sched fuel

theorem spawn_join_sound (sched : Nat → Nat) (fuel : Nat) :
    (run globs spawnJoin sched fuel).isUB = false :=
  thread_sound _ _ spawn_join_ok sched fuel

theorem reuse_sound (sched : Nat → Nat) (fuel : Nat) : (run globs reuse sched fuel).isUB = false :=
  thread_sound _ _ reuse_ok sched fuel

end SafeC.Thr
