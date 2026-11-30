-- `_Atomic` objects and locks are reached only by atomic operations (rules.md section 7): no
-- `atomic_init`, no access through `void *`, no whole copy, assignment or clear of a struct that holds
-- one, a global lock starts as `MUTEX_INIT` (no `mtx_init` at run time) and its address goes only to
-- lock functions. Each is a non-atomic access to a cell other threads reach atomically, which is a
-- data race (C11 5.1.2.4). `Thread.lean` has only atomic accesses to `_Atomic` globals, so it cannot
-- state these rules; this model adds the non-atomic ones and nothing else.
namespace SafeC.Atomic

/-- The kind of a shared cell. Plain mutable and guarded globals are `Thread.lean`'s; here every shared
cell is either reached atomically or never written. -/
inductive Kind where
  /-- An `_Atomic` object, or a lock's own word (lock and unlock are atomic read-modify-writes). -/
  | sync
  /-- `const` data: read by any thread, written by none. -/
  | ro
  deriving DecidableEq

/-- What a thread does, one statement at a time. Cells are numbered; struct `s` is cells `S s`. -/
inductive Stmt where
  /-- `atomic_load(&g)` (`w = false`), `atomic_store`, `atomic_fetch_add`, `mtx_lock(&g)`,
  `mtx_unlock(&g)` (`w = true`). -/
  | aop (g : Nat) (w : Bool)
  /-- A non-atomic access to cell `g`: reading `limit`, `atomic_init(&g, 0)` (a write), or a
  `memcpy` through `void *` (read or write). -/
  | plain (g : Nat) (w : Bool)
  /-- `mtx_init(&g, ...)` at run time: a non-atomic write of the lock's word. -/
  | init (g : Nat)
  /-- `struct stats mine = shared;`: reads every cell of struct `s` non-atomically. -/
  | copyFrom (s : Nat)
  /-- `shared = mine;` or `memset(&shared, 0, sizeof shared)`: writes every cell non-atomically. -/
  | assignTo (s : Nat)
  /-- `log_lock(&g)`, the lock's address handed to a function that is not a lock function: it may do
  anything with the cell, so it counts as a non-atomic write. -/
  | escape (g : Nat)

/-- One memory access: thread, cell, atomic or not, write or not. -/
structure Ev where
  t : Nat
  loc : Nat
  atom : Bool
  w : Bool
  deriving DecidableEq

def evs (S : Nat → List Nat) (t : Nat) : Stmt → List Ev
  | .aop g w => [⟨t, g, true, w⟩]
  | .plain g w => [⟨t, g, false, w⟩]
  | .init g => [⟨t, g, false, true⟩]
  | .copyFrom s => (S s).map fun c => ⟨t, c, false, false⟩
  | .assignTo s => (S s).map fun c => ⟨t, c, false, true⟩
  | .escape g => [⟨t, g, false, true⟩]

/-- Two accesses race: different threads, same cell, one writes, not both atomic. Nothing in this model
orders two threads' accesses (no join, and no lock guards these cells), so every such pair is a race. -/
def conflict (a b : Ev) : Bool := a.t != b.t && a.loc == b.loc && (a.w || b.w) && !(a.atom && b.atom)

/-- UB: a race with an earlier access, or a write to `const` data. -/
def bad (K : Nat → Kind) (log es : List Ev) : Bool :=
  es.any fun e => (K e.loc == .ro && e.w) || log.any (conflict e)

inductive Out where
  | ok (log : List Ev)
  | ub
  deriving DecidableEq

/-- Run threads `ths` under schedule `sch`: each entry names the thread that takes the next step. -/
def run (K : Nat → Kind) (S : Nat → List Nat) : List (List Stmt) → List Ev → List Nat → Out
  | _, log, [] => .ok log
  | ths, log, t :: sch =>
    match ths[t]? with
    | some (s :: rest) =>
      if bad K log (evs S t s) then .ub else run K S (ths.set t rest) (log ++ evs S t s) sch
    | _ => run K S ths log sch

/-! ## The checker -/

structure Rules where
  /-- `atomic-only`: an `_Atomic` cell is reached only by atomic operations (no `atomic_init`, no
  `void *` access). -/
  atomicOnly : Bool
  /-- `atomic-whole`: a struct holding an `_Atomic` or a lock is not copied, assigned or cleared whole. -/
  noWhole : Bool
  /-- `mutex-init`: a global lock starts as `MUTEX_INIT`. -/
  staticInit : Bool
  /-- `lock-address`: a lock's address goes only to a function that takes, gives back or requires it. -/
  lockAddr : Bool

def Rules.full : Rules := ⟨true, true, true, true⟩

/-- Writes to `const` data are rejected whatever the switches: that is `Thread.lean`'s S6, not these rules. -/
def chk (R : Rules) (K : Nat → Kind) (S : Nat → List Nat) : Stmt → Bool
  | .aop g _ => K g == .sync
  | .plain g w => if K g == .sync then !R.atomicOnly else !w
  | .init g => K g == .sync && !R.staticInit
  | .copyFrom s => (S s).all fun c => K c == .ro || !R.noWhole
  | .assignTo s => (S s).all fun c => K c == .sync && !R.noWhole
  | .escape g => K g == .sync && !R.lockAddr

def chkProg (R : Rules) (K : Nat → Kind) (S : Nat → List Nat) (P : List (List Stmt)) : Bool :=
  P.all fun th => th.all (chk R K S)

/-! ## Soundness -/

/-- An access the rules allow: a sync cell only atomically, a `const` cell only read. -/
def Good (K : Nat → Kind) (e : Ev) : Prop := (K e.loc = .sync → e.atom = true) ∧ (K e.loc = .ro → e.w = false)

theorem evs_good {K : Nat → Kind} {S : Nat → List Nat} {t : Nat} {s : Stmt}
    (h : chk Rules.full K S s = true) : ∀ e ∈ evs S t s, Good K e := by
  intro e he
  cases s with
  | aop g w =>
    simp [evs] at he; subst he; simp [chk] at h; simp [Good, h]
  | plain g w =>
    simp [evs] at he; subst he
    cases hk : K g <;> simp [chk, hk, Rules.full] at h <;> simp [Good, hk, h]
  | init g => simp [chk, Rules.full] at h
  | copyFrom s =>
    simp [evs] at he; obtain ⟨c, hc, rfl⟩ := he
    have := List.all_eq_true.1 h c hc; simp [Rules.full] at this; simp [Good, this]
  | assignTo s =>
    simp [evs] at he; obtain ⟨c, hc, rfl⟩ := he
    have := List.all_eq_true.1 h c hc; simp [Rules.full] at this
  | escape g => simp [chk, Rules.full] at h

theorem good_no_conflict {K : Nat → Kind} {a b : Ev} (ha : Good K a) (hb : Good K b) : conflict a b = false := by
  unfold conflict
  cases hl : (a.loc == b.loc)
  · simp
  · have e : a.loc = b.loc := by simpa using hl
    cases hk : K a.loc
    · have h1 := ha.1 hk; have h2 := hb.1 (e ▸ hk); simp [h1, h2]
    · have h1 := ha.2 hk; have h2 := hb.2 (e ▸ hk); simp [h1, h2]

theorem run_sound (K : Nat → Kind) (S : Nat → List Nat) :
    ∀ (sch : List Nat) (ths : List (List Stmt)) (log : List Ev),
      chkProg Rules.full K S ths = true → (∀ e ∈ log, Good K e) → run K S ths log sch ≠ .ub := by
  intro sch
  induction sch with
  | nil => intro ths log _ _; simp [run]
  | cons t sch ih =>
    intro ths log hP hL
    simp only [run]
    split
    · rename_i s rest ht
      have hth : (s :: rest) ∈ ths := List.mem_of_getElem? ht
      have hall := List.all_eq_true.1 hP _ hth
      have hs : chk Rules.full K S s = true := List.all_eq_true.1 hall s (by simp)
      have hE := evs_good (t := t) hs
      have hbad : bad K log (evs S t s) = false := by
        unfold bad
        rw [List.any_eq_false]
        intro e he
        have ge := hE e he
        simp only [Bool.or_eq_true, beq_iff_eq, Bool.and_eq_true, List.any_eq_true, not_or, not_and,
          not_exists]
        refine ⟨fun hk => by simp [ge.2 hk], fun x hx => by simp [good_no_conflict ge (hL x hx)]⟩
      rw [hbad]
      simp only [Bool.false_eq_true, ↓reduceIte]
      apply ih
      · unfold chkProg; rw [List.all_eq_true]
        intro th hm
        rcases List.mem_or_eq_of_mem_set hm with hm | rfl
        · exact List.all_eq_true.1 hP th hm
        · exact List.all_eq_true.2 fun x hx => List.all_eq_true.1 hall x (by simp [hx])
      · intro e he; rcases List.mem_append.1 he with he | he
        · exact hL e he
        · exact hE e he
    · exact ih ths log hP hL

/-- Main theorem: a program whose every thread passes the checker has no data race and no write to
`const` data, under every schedule. -/
theorem atomic_sound (K : Nat → Kind) (S : Nat → List Nat) (P : List (List Stmt))
    (h : chkProg Rules.full K S P = true) (sch : List Nat) : run K S P [] sch ≠ .ub :=
  run_sound K S sch P [] h (by simp)

/-! ## An accepted program

Cells: 0 `_Atomic int hits`, 1 `mtx_t m = MUTEX_INIT`, 2 `const int limit`, 3 and 4 the fields of
`const struct cfg cfg`, and struct 1 is `struct stats { _Atomic int n; mtx_t m; }` at cells 0 and 1.
Each of two threads: `mtx_lock(&m); atomic_fetch_add(&hits, 1); x = limit; struct cfg c = cfg;
y = atomic_load(&hits); mtx_unlock(&m);`. -/

def K0 : Nat → Kind := fun c => if c ≤ 1 then .sync else .ro
def S0 : Nat → List Nat := fun s => if s = 0 then [3, 4] else [0, 1]

def worker : List Stmt := [.aop 1 true, .aop 0 true, .plain 2 false, .copyFrom 0, .aop 0 false, .aop 1 true]
def good : List (List Stmt) := [worker, worker]

theorem good_accepted : chkProg Rules.full K0 S0 good = true := by decide

theorem good_sound (sch : List Nat) : run K0 S0 good [] sch ≠ .ub := atomic_sound K0 S0 good good_accepted sch

/-! ## Holes: each rule is needed

Each program is accepted with its switch off and races under the schedule `[0, 1]`: thread 0 takes one
step, then thread 1. -/

def adder : List Stmt := [.aop 0 true]

/-- `atomic_init(&hits, 0);` in one thread while another does `atomic_fetch_add(&hits, 1)`. -/
def initRace : List (List Stmt) := [[.plain 0 true], adder]
theorem need_atomicOnly : chkProg Rules.full K0 S0 initRace = false ∧
    chkProg { Rules.full with atomicOnly := false } K0 S0 initRace = true ∧
    run K0 S0 initRace [] [0, 1] = .ub := by decide

/-- `memcpy(buf, (void *)&hits, sizeof hits);`: a non-atomic read through `void *`. -/
def voidRace : List (List Stmt) := [[.plain 0 false], adder]
theorem need_atomicOnly_void : chkProg Rules.full K0 S0 voidRace = false ∧
    chkProg { Rules.full with atomicOnly := false } K0 S0 voidRace = true ∧
    run K0 S0 voidRace [] [0, 1] = .ub := by decide

/-- `struct stats mine = stats;` while another thread adds to `stats.n`. -/
def copyRace : List (List Stmt) := [[.copyFrom 1], adder]
theorem need_noWhole_copy : chkProg Rules.full K0 S0 copyRace = false ∧
    chkProg { Rules.full with noWhole := false } K0 S0 copyRace = true ∧
    run K0 S0 copyRace [] [0, 1] = .ub := by decide

/-- `memset(&stats, 0, sizeof stats);` while another thread adds to `stats.n`. -/
def clearRace : List (List Stmt) := [[.assignTo 1], adder]
theorem need_noWhole_clear : chkProg Rules.full K0 S0 clearRace = false ∧
    chkProg { Rules.full with noWhole := false } K0 S0 clearRace = true ∧
    run K0 S0 clearRace [] [0, 1] = .ub := by decide

/-- `mtx_init(&m, mtx_plain);` at run time while another thread already locks `m`. -/
def initLockRace : List (List Stmt) := [[.aop 1 true], [.init 1]]
theorem need_staticInit : chkProg Rules.full K0 S0 initLockRace = false ∧
    chkProg { Rules.full with staticInit := false } K0 S0 initLockRace = true ∧
    run K0 S0 initLockRace [] [0, 1] = .ub := by decide

/-- `log_lock(&m)` for a function that is not a lock function, while another thread locks `m`. -/
def escapeRace : List (List Stmt) := [[.aop 1 true], [.escape 1]]
theorem need_lockAddr : chkProg Rules.full K0 S0 escapeRace = false ∧
    chkProg { Rules.full with lockAddr := false } K0 S0 escapeRace = true ∧
    run K0 S0 escapeRace [] [0, 1] = .ub := by decide

end SafeC.Atomic
