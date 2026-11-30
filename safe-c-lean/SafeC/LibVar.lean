-- A variable of the C library that any thread may change (`optind`, `timezone`, `h_errno`) is used
-- only in `__unsafe` (rules.md section 7). The library writes it inside calls (`getopt`, `tzset`,
-- `gethostbyname`) with plain stores; the library orders its own writes (or not: that is the
-- library's contract, outside Safe C), but nothing orders them with the program's reads. With the
-- rule, no access the checker vouches for (outside `__unsafe`) races with anything.
namespace SafeC.LibVar

inductive Stmt where
  /-- A library call that writes library variable `g` (`getopt` writes `optind`). -/
  | call (g : Nat)
  /-- `x = optind` (`w = false`) or `optind = 1` (`w = true`) in checked code. -/
  | use (g : Nat) (w : Bool)
  /-- The same inside `__unsafe`, where the programmer answers for it (one thread runs). -/
  | unsafeUse (g : Nat) (w : Bool)

/-- An access: thread, variable, write or not, and who made it. -/
inductive Who where
  | lib
  | checked
  | inUnsafe
  deriving DecidableEq

structure Ev where
  t : Nat
  g : Nat
  w : Bool
  who : Who
  deriving DecidableEq

def ev (t : Nat) : Stmt → Ev
  | .call g => ⟨t, g, true, .lib⟩
  | .use g w => ⟨t, g, w, .checked⟩
  | .unsafeUse g w => ⟨t, g, w, .inUnsafe⟩

/-- A race the checker answers for: two threads, same variable, one writes, and one of the two accesses
is checked code. The library's writes among themselves and `__unsafe` code are not the checker's. -/
def race (a b : Ev) : Bool :=
  a.t != b.t && a.g == b.g && (a.w || b.w) && (a.who == .checked || b.who == .checked)

inductive Out where
  | ok (log : List Ev)
  | ub
  deriving DecidableEq

def run : List (List Stmt) → List Ev → List Nat → Out
  | _, log, [] => .ok log
  | ths, log, t :: sch =>
    match ths[t]? with
    | some (s :: rest) => if log.any (race (ev t s)) then .ub else run (ths.set t rest) (log ++ [ev t s]) sch
    | _ => run ths log sch

structure Rules where
  /-- `library-global`. -/
  libUnsafe : Bool

def Rules.full : Rules := ⟨true⟩

def chk (R : Rules) : Stmt → Bool
  | .use .. => !R.libUnsafe
  | _ => true

def chkProg (R : Rules) (P : List (List Stmt)) : Bool := P.all fun th => th.all (chk R)

theorem run_sound : ∀ (sch : List Nat) (ths : List (List Stmt)) (log : List Ev),
    chkProg Rules.full ths = true → (∀ e ∈ log, e.who ≠ .checked) → run ths log sch ≠ .ub := by
  intro sch
  induction sch with
  | nil => intro _ _ _ _; simp [run]
  | cons t sch ih =>
    intro ths log hP hL
    simp only [run]
    split
    · rename_i s rest ht
      have hall := List.all_eq_true.1 hP _ (List.mem_of_getElem? ht)
      have hs : chk Rules.full s = true := List.all_eq_true.1 hall s (by simp)
      have hw : (ev t s).who ≠ .checked := by cases s <;> simp [chk, Rules.full, ev] at hs ⊢
      have hr : log.any (race (ev t s)) = false := by
        rw [List.any_eq_false]; intro e he
        have := hL e he
        simp only [race, Bool.and_eq_true, Bool.or_eq_true, beq_iff_eq, not_and]
        intro _ h; rcases h with h | h
        · exact hw h
        · exact this h
      rw [hr]; simp only [Bool.false_eq_true, ↓reduceIte]
      apply ih
      · unfold chkProg; rw [List.all_eq_true]; intro th hm
        rcases List.mem_or_eq_of_mem_set hm with hm | rfl
        · exact List.all_eq_true.1 hP th hm
        · exact List.all_eq_true.2 fun x hx => List.all_eq_true.1 hall x (by simp [hx])
      · intro e he; rcases List.mem_append.1 he with he | he
        · exact hL e he
        · simp at he; subst he; exact hw
    · exact ih ths log hP hL

/-- Main theorem: in a program the checker accepts, no access outside `__unsafe` races with a library
write or with another thread's access, under every schedule. -/
theorem libvar_sound (P : List (List Stmt)) (h : chkProg Rules.full P = true) (sch : List Nat) :
    run P [] sch ≠ .ub := run_sound sch P [] h (by simp)

/-- `main` parses options in `__unsafe` before it starts a thread, then both threads call the library. -/
def good : List (List Stmt) := [[.call 0, .unsafeUse 0 false, .call 1], [.call 1]]
theorem good_accepted : chkProg Rules.full good = true := by decide
theorem good_sound (sch : List Nat) : run good [] sch ≠ .ub := libvar_sound good good_accepted sch

/-- `x = optind;` in one thread while another calls `getopt`: accepted without the rule, and a race. -/
def bad : List (List Stmt) := [[.use 0 false], [.call 0]]
theorem need_libUnsafe : chkProg Rules.full bad = false ∧ chkProg ⟨false⟩ bad = true ∧
    run bad [] [0, 1] = .ub := by decide

end SafeC.LibVar
