-- A signal handler calls nothing but `write` and `_exit` (rules.md section 7): a signal can arrive in
-- the middle of any library call, and a handler that calls back into a library function that is not
-- async-signal-safe (`malloc`, `printf`) runs it on half-updated state (POSIX: UB). Here a signal may
-- arrive before any step of `main`, any number of times, and runs the handler to its end.
namespace SafeC.Signal

/-- A step of `main`. A library call such as `printf` is `enter` then `leave`; between the two the
library's state (its heap, its stdio buffers) is half updated. -/
inductive MOp where
  | enter
  | leave
  | other

/-- What a handler calls. -/
inductive HCall where
  | write
  | exit
  /-- Any library function that is not async-signal-safe: `malloc`, `printf`, `free`. -/
  | lib

inductive Out where
  | ok
  | ub
  deriving DecidableEq

/-- Run the handler with the library in state `inLib`. `none`: it returned; `some o`: the program ended. -/
def handler (inLib : Bool) : List HCall → Option Out
  | [] => none
  | .write :: hs => handler inLib hs
  | .exit :: _ => some .ok
  | .lib :: hs => if inLib then some .ub else handler inLib hs

/-- `sig i`: a signal arrives before step `i` of `main`. -/
def run (hd : List HCall) (sig : Nat → Bool) : Nat → Bool → List MOp → Out
  | _, _, [] => .ok
  | i, inLib, op :: ops =>
    match (if sig i then handler inLib hd else none) with
    | some o => o
    | none =>
      let inLib' := match op with | .enter => true | .leave => false | .other => inLib
      run hd sig (i + 1) inLib' ops

structure Rules where
  /-- `signal-handler`. -/
  onlySafe : Bool

def Rules.full : Rules := ⟨true⟩

def chk (R : Rules) (hd : List HCall) : Bool :=
  hd.all fun c => match c with | .lib => !R.onlySafe | _ => true

theorem handler_safe (inLib : Bool) : ∀ hd, chk Rules.full hd = true → handler inLib hd ≠ some .ub := by
  intro hd
  induction hd with
  | nil => simp [handler]
  | cons c hs ih =>
    intro h
    simp only [chk, List.all_cons, Bool.and_eq_true] at h
    cases c with
    | write => simpa [handler] using ih (by simpa [chk] using h.2)
    | exit => simp [handler]
    | lib => simp [Rules.full] at h

/-- Main theorem: with a handler the checker accepts, no arrival pattern of signals makes the run UB. -/
theorem signal_sound (hd : List HCall) (h : chk Rules.full hd = true) (sig : Nat → Bool) :
    ∀ (ops : List MOp) (i : Nat) (inLib : Bool), run hd sig i inLib ops ≠ .ub := by
  intro ops
  induction ops with
  | nil => intro i inLib; simp [run]
  | cons op ops ih =>
    intro i inLib
    simp only [run]
    split
    · rename_i o ho
      intro e; subst e
      split at ho
      · exact handler_safe inLib hd h ho
      · cases ho
    · exact ih _ _

/-- `void on_int(int s) { write(2, "bye\n", 4); _exit(1); }` while `main` calls `printf` in a loop. -/
def goodH : List HCall := [.write, .exit]
theorem goodH_accepted : chk Rules.full goodH = true := by decide
theorem good_sound (sig : Nat → Bool) : run goodH sig 0 false [.enter, .leave, .other, .enter, .leave] ≠ .ub :=
  signal_sound goodH goodH_accepted sig _ 0 false

/-- `void on_int(int s) { printf("bye\n"); }`, and the signal arrives inside `main`'s `printf`. -/
def badH : List HCall := [.lib]
theorem need_onlySafe : chk Rules.full badH = false ∧ chk ⟨false⟩ badH = true ∧
    run badH (fun i => i == 1) 0 false [.enter, .leave] = .ub := by decide

end SafeC.Signal
