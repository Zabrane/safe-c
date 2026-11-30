-- Lock examples: accepted programs (with the theorem applied), and for each rule a program the checker
-- accepts only with that rule off, run in the kernel to UB.
import SafeC.LockSound
namespace SafeC.Lock

/-- `struct mutex m;` is lock 0; `int hits, misses _Guarded_by(m);` are globals 0 and 1. -/
def G0 : Nat → Nat := fun _ => 0
def ls0 : List Nat := [0]

def mainFn (body : Stmt) : Fn := ⟨[], [], [], false, body⟩

/-- Accepted with all rules, rejected with all rules, and UB when run. -/
def needs (R : Rules) (P : Prog) : Prop :=
  check R P ls0 = true ∧ check Rules.full P ls0 = false ∧ (run P).isUB = true

/-! ## Accepted -/

/-- `void inc(void) _Requires(m) { hits++; }`
`void bump(int *p) _Requires(m) { *p += 1; }`
`void take(void) _Acquires(m) { lock(&m); }`, `void give(void) _Releases(m) { unlock(&m); }`
`main`: `lock(&m); inc(); bump(&misses); unlock(&m); take(); hits++; give();`
then `while (...) { lock(&m); if (...) hits++; unlock(&m); }` -/
def seqs : List Stmt → Stmt
  | [] => .skip
  | [s] => s
  | s :: ss => .seq s (seqs ss)

def good : Prog :=
  ⟨[mainFn (seqs [.lock 0, .call 1 .none 0, .call 2 (.addr 1) 0, .unlock 0, .call 3 .none 0, .acc 0,
      .call 4 .none 0, .loop 3 (seqs [.lock 0, .branch true (.acc 0) .skip, .unlock 0])]),
    ⟨[0], [], [], false, .acc 0⟩,
    ⟨[0], [], [], false, .deref 0⟩,
    ⟨[], [0], [], false, .lock 0⟩,
    ⟨[], [], [0], false, .unlock 0⟩], G0⟩

theorem good_ok : check Rules.full good ls0 = true := by decide
theorem good_runs : (match run good with | .ok _ _ => true | _ => false) = true := by decide
theorem good_sound (fuel : Nat) : (run good fuel).isUB = false := (lock_sound good ls0 good_ok fuel).1

/-! ## Each rule is needed -/

/-- Every path into a point: `if (c) lock(&m); hits++; unlock(&m);`, run with `c` false. -/
def pathP : Prog := ⟨[mainFn (.seq (.branch false (.lock 0) .skip) (.seq (.acc 0) (.unlock 0)))], G0⟩
theorem need_joinEq : needs { Rules.full with joinEq := false } pathP := by unfold needs; decide

/-- The contract: `void take(void) _Acquires(m) { }`; `take(); hits++; unlock(&m);` -/
def contractP : Prog :=
  ⟨[mainFn (.seq (.call 1 .none 0) (.seq (.acc 0) (.unlock 0))), ⟨[], [0], [], false, .skip⟩], G0⟩
theorem need_retContract : needs { Rules.full with retContract := false } contractP := by unfold needs; decide

/-- A `_Requires` lock for the whole call: `void bump(int *p) _Requires(m) { unlock(&m); *p += 1; lock(&m); }`;
`lock(&m); bump(&hits); unlock(&m);` -/
def reqP : Prog :=
  ⟨[mainFn (.seq (.lock 0) (.seq (.call 1 (.addr 0) 0) (.unlock 0))),
    ⟨[0], [], [], false, .seq (.unlock 0) (.seq (.deref 0) (.lock 0))⟩], G0⟩
theorem need_reqKept : needs { Rules.full with reqKept := false } reqP := by unfold needs; decide

/-- No borrow back from guarded data: `int *id(int *p) _Requires(m) { return p; }`;
`lock(&m); int *x = id(&hits); unlock(&m); *x = 1;` -/
def borP : Prog :=
  ⟨[mainFn (.seq (.lock 0) (.seq (.call 1 (.addr 0) 1) (.seq (.unlock 0) (.deref 1)))),
    ⟨[0], [], [], true, .skip⟩], G0⟩
theorem need_noBorRes : needs { Rules.full with noBorRes := false } borP := by unfold needs; decide

/-- Guarded data not given to a function that gives back its lock:
`void f(int *p) _Releases(m) { unlock(&m); *p = 1; }`; `lock(&m); f(&hits);` -/
def relP : Prog :=
  ⟨[mainFn (.seq (.lock 0) (.call 1 (.addr 0) 0)), ⟨[], [], [0], false, .seq (.unlock 0) (.deref 0)⟩], G0⟩
theorem need_relGuard : needs { Rules.full with relGuard := false } relP := by unfold needs; decide

end SafeC.Lock
