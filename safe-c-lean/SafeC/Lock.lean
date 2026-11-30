-- Safe C's own lock checker (rules.md section 7), for one thread: every path into a point holds the same
-- locks, a function returns holding what its `_Requires`/`_Acquires`/`_Releases` say, a `_Requires` lock is
-- held for the whole call, a call whose argument is guarded data returns no borrow, and guarded data is not
-- passed to a function that gives back its lock. Touching guarded data without its lock is UB here, as in
-- `Thread.lean`'s race detector; with every thread keeping this discipline, `Thread.lean` (S3, S4) gives the
-- race freedom.
namespace SafeC.Lock

def upd {α : Type} (f : Nat → α) (x : Nat) (v : α) : Nat → α := fun y => if y = x then v else f y

/-- A pointer local: to plain memory, or to guarded global `g`. -/
inductive Ptr where
  | plain
  | cell (g : Nat)
  deriving DecidableEq, Repr

/-- A call's argument: none, `&g` for guarded global `g`, or pointer local `x`. -/
inductive Arg where
  | none
  | addr (g : Nat)
  | var (x : Nat)
  deriving Repr

inductive Stmt where
  | skip
  | seq (a b : Stmt)
  | branch (c : Bool) (a b : Stmt)
  /-- A loop whose condition the checker does not read; this run goes round `n` times. -/
  | loop (n : Nat) (body : Stmt)
  | lock (l : Nat)
  | unlock (l : Nat)
  /-- `g++` for guarded global `g`. -/
  | acc (g : Nat)
  /-- `*x` -/
  | deref (x : Nat)
  /-- `x = malloc(...)` or `&local`: plain memory. -/
  | plain (x : Nat)
  /-- `dst = f(a)`; `dst` is set only when `f` returns a borrow of its argument. -/
  | call (f : Nat) (a : Arg) (dst : Nat)
  deriving Repr

/-- A function: its lock contract, whether it returns a borrow of its one
parameter (local 0), and its body. -/
structure Fn where
  req : List Nat
  acq : List Nat
  rel : List Nat
  retBor : Bool
  body : Stmt

/-- Functions, and the lock that guards each global. Function 0 is `main`. -/
structure Prog where
  fns : List Fn
  G : Nat → Nat

/-- `stuck` is a lock of a lock this thread holds (a deadlock, not memory unsafety);
`ub` is guarded data touched without its lock, or an unlock of a lock not held. -/
inductive Out where
  | ok (held : Nat → Bool) (ρ : Nat → Option Ptr)
  | stuck
  | trap
  | ub
  | outOfFuel

def Out.isUB : Out → Bool | .ub => true | _ => false

def argV (ρ : Nat → Option Ptr) : Arg → Option Ptr
  | .none => none
  | .addr g => some (.cell g)
  | .var x => ρ x

def exec (P : Prog) : Nat → (Nat → Bool) → (Nat → Option Ptr) → Stmt → Out
  | 0, _, _, _ => .outOfFuel
  | n + 1, held, ρ, s =>
    match s with
    | .skip => .ok held ρ
    | .seq a b =>
      match exec P n held ρ a with
      | .ok h' ρ' => exec P n h' ρ' b
      | o => o
    | .branch c a b => if c then exec P n held ρ a else exec P n held ρ b
    | .loop 0 _ => .ok held ρ
    | .loop (k + 1) body =>
      match exec P n held ρ body with
      | .ok h' ρ' => exec P n h' ρ' (.loop k body)
      | o => o
    | .lock l => if held l then .stuck else .ok (upd held l true) ρ
    | .unlock l => if held l then .ok (upd held l false) ρ else .ub
    | .acc g => if held (P.G g) then .ok held ρ else .ub
    | .deref x =>
      match ρ x with
      | none => .trap
      | some .plain => .ok held ρ
      | some (.cell g) => if held (P.G g) then .ok held ρ else .ub
    | .plain x => .ok held (upd ρ x (some .plain))
    | .call f a dst =>
      match P.fns[f]? with
      | none => .trap
      | some fn =>
        match exec P n held (fun i => if i = 0 then argV ρ a else none) fn.body with
        | .ok h' _ => .ok h' (if fn.retBor then upd ρ dst (argV ρ a) else ρ)
        | o => o

/-! ## Checker -/

structure Rules where
  /-- Every path into a point holds the same locks (else the join assumes the union). -/
  joinEq : Bool
  /-- A function ends holding what its contract says. -/
  retContract : Bool
  /-- A `_Requires` lock is held for the whole call: not unlocked, not given to a `_Releases` callee. -/
  reqKept : Bool
  /-- A call whose argument is guarded data does not return a borrow. -/
  noBorRes : Bool
  /-- Guarded data is not passed to a function that gives back its lock. -/
  relGuard : Bool

def Rules.full : Rules := ⟨true, true, true, true, true⟩

def eqOn (ls : List Nat) (H K : Nat → Bool) : Bool := ls.all fun l => H l == K l

def grd {α : Type} (b : Bool) (r : Option α) : Option α := if b then r else none

/-- The locks held after a call to `g`. -/
def after (g : Fn) (H : Nat → Bool) : Nat → Bool := fun l => (H l && !g.rel.contains l) || g.acq.contains l

def argOk (R : Rules) (P : Prog) (H : Nat → Bool) (g : Fn) : Arg → Bool
  | .addr gl => H (P.G gl) && (!R.relGuard || !g.rel.contains (P.G gl)) && (!R.noBorRes || !g.retBor)
  | _ => true

/-- `ls` lists the program's locks; `fn` is the function being checked. -/
def chk (R : Rules) (P : Prog) (ls : List Nat) (fn : Fn) : Stmt → (Nat → Bool) → Option (Nat → Bool)
  | .skip, H => some H
  | .seq a b, H => (chk R P ls fn a H).bind (chk R P ls fn b)
  | .branch _ a b, H =>
    match chk R P ls fn a H, chk R P ls fn b H with
    | some H1, some H2 => if R.joinEq then grd (eqOn ls H1 H2) (some H1) else some fun l => H1 l || H2 l
    | _, _ => none
  | .loop _ body, H =>
    match chk R P ls fn body H with
    | some H' => grd (eqOn ls H' H) (some H)
    | none => none
  | .lock l, H => grd (ls.contains l && !H l) (some (upd H l true))
  | .unlock l, H => grd (H l && (!R.reqKept || !fn.req.contains l)) (some (upd H l false))
  | .acc g, H => grd (H (P.G g)) (some H)
  | .deref _, H => some H
  | .plain _, H => some H
  | .call f a _, H =>
    match P.fns[f]? with
    | none => none
    | some g =>
      grd ((g.req ++ g.rel).all H && g.acq.all (fun l => !H l && ls.contains l) &&
           (!R.reqKept || g.rel.all fun l => !fn.req.contains l) && argOk R P H g a)
        (some (after g H))

/-- The locks held on entry, and the ones the contract promises at the end. -/
def Fn.start (fn : Fn) : Nat → Bool := fun l => fn.req.contains l || fn.rel.contains l
def Fn.finish (fn : Fn) : Nat → Bool := fun l => fn.req.contains l || fn.acq.contains l

/-- The contract names locks of the program, `_Requires` and `_Releases` are
apart, and `_Acquires` is apart from both. -/
def Fn.wf (ls : List Nat) (fn : Fn) : Bool :=
  (fn.req ++ fn.acq ++ fn.rel).all ls.contains &&
  fn.req.all (fun l => !fn.rel.contains l) && fn.acq.all (fun l => !fn.req.contains l && !fn.rel.contains l)

def chkFn (R : Rules) (P : Prog) (ls : List Nat) (fn : Fn) : Bool :=
  fn.wf ls &&
  match chk R P ls fn fn.body fn.start with
  | some H => !R.retContract || eqOn ls H fn.finish
  | none => false

/-- `main` takes no locks, gives none back, and returns no borrow. -/
def check (R : Rules) (P : Prog) (ls : List Nat) : Bool :=
  P.fns.all (chkFn R P ls) &&
  match P.fns[0]? with
  | some m => m.req.isEmpty && m.acq.isEmpty && m.rel.isEmpty
  | none => false

def run (P : Prog) (fuel : Nat := 60) : Out :=
  match P.fns[0]? with
  | some m => exec P fuel (fun _ => false) (fun _ => none) m.body
  | none => .trap

end SafeC.Lock
