-- Threads for Safe C: a pool of threads interleaved one statement at a time,
-- a shared heap, guarded global cells with one lock each, and `spawn` that
-- moves an owner into the new thread. Use after free, double free and data
-- races are UB. Then the rule switches S1-S4 and the per-function checker.
namespace SafeC.Thr

/-! ## State

A heap block has one cell. Each block has a ghost owner thread; a thread that
touches a block another thread owns is racing with it. Guarded cell `g` is
guarded by lock `g`; a thread that touches it without holding lock `g` is
racing with any thread that does hold it. The cells' contents are ints, so the
model does not store them. -/

inductive Val where
  | null
  /-- A heap block. -/
  | ptr (b : Nat)
  /-- `&hits` for guarded cell `g`. -/
  | gref (g : Nat)
  /-- A `thread_t` handle. -/
  | tid (u : Nat)
  deriving DecidableEq, Repr

inductive Ty where
  /-- `int *_Owned x`, also standing for `struct job *_Owned` when the struct
  owns everything it points to. -/
  | own
  /-- `int *p`, a borrow. -/
  | bor
  /-- `struct view *_Owned j` with a field `int *p`: an owner whose block
  holds a borrow. Not sendable. -/
  | box
  /-- `thread_t h`. -/
  | hnd
  deriving DecidableEq, Repr

inductive Stmt where
  /-- `x = malloc(...)` for an owner `x`. -/
  | new (x : Nat)
  /-- `free(_Take(x))`. -/
  | free (x : Nat)
  /-- `p = &*x` (or `p = x`) for an owner `x`. -/
  | borrow (p x : Nat)
  /-- `p = q`. -/
  | copy (p q : Nat)
  /-- `*p` (read) or `*p = 0` (write), through a borrow or an owner. -/
  | deref (p : Nat) (w : Bool)
  /-- `hits` or `hits++` for guarded cell `g`. -/
  | gacc (g : Nat) (w : Bool)
  /-- `p = &hits`. -/
  | gaddr (p g : Nat)
  | lock (l : Nat)
  | unlock (l : Nat)
  /-- `j->p = p`. -/
  | setp (j p : Nat)
  /-- `p = j->p`. -/
  | getp (p j : Nat)
  /-- `thread_spawn(&h, f, _Take(x))`, or `thread_spawn(&h, f, x)` for a
  borrow parameter. -/
  | spawn (f x h : Nat)
  /-- `thread_join(&h)`. -/
  | join (h : Nat)
  deriving Repr

structure Fn where
  params : List Ty
  locals : List Ty
  body : List Stmt

def Fn.tys (F : Fn) : List Ty := F.params ++ F.locals

def upd {α : Type} (f : Nat → α) (x : Nat) (v : α) : Nat → α :=
  fun y => if y = x then v else f y

structure St where
  alive : Nat → Bool
  cont : Nat → Val
  /-- Ghost: the thread a heap block belongs to. -/
  owner : Nat → Nat
  next : Nat
  /-- Who holds each lock. -/
  holder : Nat → Option Nat
  /-- Threads `0 .. n - 1` exist. -/
  n : Nat
  /-- The function each thread runs, its locals, and what it has left to run. -/
  fn : Nat → Nat
  loc : Nat → Nat → Val
  code : Nat → List Stmt

def St.setLoc (st : St) (t x : Nat) (v : Val) : St :=
  { st with loc := upd st.loc t (upd (st.loc t) x v) }

inductive UB where
  | useAfterFree
  | doubleFree
  | race
  deriving DecidableEq, Repr

inductive Out where
  | ok (st : St)
  | trap
  | ub (k : UB)

def Out.isUB : Out → Bool
  | .ub _ => true
  | _ => false

/-! ## Semantics -/

/-- Thread `t` reaches a heap block. -/
def St.reach (st : St) (t : Nat) (v : Val) (f : Nat → Out) : Out :=
  match v with
  | .ptr b => if st.alive b then if st.owner b = t then f b else .ub .race else .ub .useAfterFree
  | _ => .trap

/-- Thread `t` reads or writes what `v` points to. -/
def St.touch (st : St) (t : Nat) (v : Val) (k : Out) : Out :=
  match v with
  | .gref g => if st.holder g = some t then k else .ub .race
  | v => st.reach t v fun _ => k

/-- Statement `s` of thread `t`. `st` already has `t`'s code advanced; `st0`
is the state before, which a blocked `lock` or `join` returns. -/
def exec1 (P : List Fn) (st0 st : St) (t : Nat) : Stmt → Out
  | .new x =>
    .ok ({ st with alive := upd st.alive st.next true, cont := upd st.cont st.next .null,
                   owner := upd st.owner st.next t, next := st.next + 1 }.setLoc t x (.ptr st.next))
  | .free x =>
    match st.loc t x with
    | .null => .ok st
    | .ptr b =>
      if st.alive b then
        if st.owner b = t then .ok ({ st with alive := upd st.alive b false }.setLoc t x .null)
        else .ub .race
      else .ub .doubleFree
    | _ => .trap
  | .borrow p x => .ok (st.setLoc t p (st.loc t x))
  | .copy p q => .ok (st.setLoc t p (st.loc t q))
  | .deref p _ => st.touch t (st.loc t p) (.ok st)
  | .gacc g _ => st.touch t (.gref g) (.ok st)
  | .gaddr p g => .ok (st.setLoc t p (.gref g))
  | .lock l =>
    match st.holder l with
    | none => .ok { st with holder := upd st.holder l (some t) }
    | some _ => .ok st0
  -- Unlocking a lock the thread does not hold aborts (an error-checking mutex).
  | .unlock l => if st.holder l = some t then .ok { st with holder := upd st.holder l none } else .trap
  | .setp j p => st.reach t (st.loc t j) fun b => .ok { st with cont := upd st.cont b (st.loc t p) }
  | .getp p j => st.reach t (st.loc t j) fun b => .ok (st.setLoc t p (st.cont b))
  | .spawn f x h =>
    match P[f]? with
    | some F =>
      match F.params with
      | [pt] =>
        let v := st.loc t x
        let u := st.n
        -- An owner moves: `_Take` leaves null behind and the block now
        -- belongs to the new thread. A borrow parameter is copied.
        let st1 := if pt = .bor then st else
          { st.setLoc t x .null with owner := fun b => if v = .ptr b then u else st.owner b }
        .ok ({ st1 with n := u + 1, fn := upd st1.fn u f,
                        loc := upd st1.loc u (upd (fun _ => .null) 0 v),
                        code := upd st1.code u F.body }.setLoc t h (.tid u))
      | _ => .trap
    | none => .trap
  | .join h =>
    match st.loc t h with
    | .tid u => if st.code u = [] then .ok st else .ok st0
    | _ => .trap

/-- One step of thread `t`. A thread that has finished, does not exist, or is
blocked leaves the state as it is. -/
def step (P : List Fn) (st : St) (t : Nat) : Out :=
  if t < st.n then
    match st.code t with
    | [] => .ok st
    | s :: rest => exec1 P st { st with code := upd st.code t rest } t s
  else .ok st

/-- Thread 0 runs function 0 (`main`). -/
def init (P : List Fn) : St :=
  ⟨fun _ => false, fun _ => .null, fun _ => 0, 0, fun _ => none, 1, fun _ => 0,
   fun _ _ => .null, fun t => if t = 0 then ((P[0]?).map Fn.body).getD [] else []⟩

/-- `sched k` is the thread that runs at step `k`. Every interleaving is some
schedule. -/
def run (P : List Fn) (sched : Nat → Nat) : Nat → Out
  | 0 => .ok (init P)
  | k + 1 =>
    match run P sched k with
    | .ok st => step P st (sched k)
    | o => o

/-! ## Rule switches -/

structure Rules where
  /-- S1. A spawn ends every borrow of what the moved owner owns. -/
  move : Bool
  /-- S2. A spawned function's parameter owns everything it points to. -/
  send : Bool
  /-- S3. A guarded cell is named (read, written, or its address taken) only
  while its lock is held. -/
  guarded : Bool
  /-- S4. An unlock ends every borrow of the cell that lock guards. -/
  unlockEnds : Bool

def Rules.full : Rules := ⟨true, true, true, true⟩

/-! ## Checker

Per variable, the loans what a borrow (or, for a `box`, what its block holds)
may come from; `none` once one of them ended. Plus the locks held. -/

inductive Loan where
  /-- What owner `x` owns. -/
  | own (x : Nat)
  /-- Guarded cell `g`. -/
  | guard (g : Nat)
  /-- What the parameter brought in. -/
  | par
  deriving DecidableEq, Repr

structure Abs where
  v : Nat → Option (List Loan)
  held : List Nat

def kill (l : Loan) (v : Nat → Option (List Loan)) : Nat → Option (List Loan) := fun y =>
  match v y with
  | some L => if l ∈ L then none else some L
  | none => none

def isOwnTy : Option Ty → Bool
  | some .own | some .box => true
  | _ => false

def chk1 (R : Rules) (P : List Fn) (D : List Ty) (A : Abs) : Stmt → Option Abs
  | .new x => if isOwnTy D[x]? then some { A with v := upd (kill (.own x) A.v) x (some []) } else none
  | .free x => if isOwnTy D[x]? then some { A with v := kill (.own x) A.v } else none
  | .borrow p x =>
    if D[p]? = some .bor ∧ D[x]? = some .own then some { A with v := upd A.v p (some [.own x]) }
    else none
  | .copy p q =>
    if D[p]? = some .bor ∧ D[q]? = some .bor then (A.v q).map fun L => { A with v := upd A.v p (some L) }
    else none
  | .deref p _ =>
    if D[p]? = some .own ∨ (D[p]? = some .bor ∧ (A.v p).isSome) then some A else none
  | .gacc g _ => if !R.guarded || A.held.contains g then some A else none
  | .gaddr p g =>
    if D[p]? = some .bor ∧ (!R.guarded || A.held.contains g) then
      some { A with v := upd A.v p (some [.guard g]) }
    else none
  -- Relocking a held lock deadlocks; rejected.
  | .lock l => if A.held.contains l then none else some { A with held := l :: A.held }
  | .unlock l =>
    if A.held.contains l then
      some { v := if R.unlockEnds then kill (.guard l) A.v else A.v, held := A.held.filter (· != l) }
    else none
  | .setp j p =>
    if D[j]? = some .box ∧ D[p]? = some .bor then (A.v p).map fun L => { A with v := upd A.v j (some L) }
    else none
  | .getp p j =>
    if D[p]? = some .bor ∧ D[j]? = some .box then (A.v j).map fun L => { A with v := upd A.v p (some L) }
    else none
  | .spawn f x h =>
    match P[f]? with
    | some F =>
      match F.params with
      | [pt] =>
        if D[x]? = some pt ∧ D[h]? = some .hnd ∧ (pt ≠ .bor ∨ (A.v x).isSome) ∧
            (R.send → pt = .own) then
          some { A with v := if R.move ∧ pt ≠ .bor then kill (.own x) A.v else A.v }
        else none
      | _ => none
    | none => none
  | .join h => if D[h]? = some .hnd then some A else none

def chkList (R : Rules) (P : List Fn) (D : List Ty) : Abs → List Stmt → Bool
  | _, [] => true
  | A, s :: ss =>
    match chk1 R P D A s with
    | some A' => chkList R P D A' ss
    | none => false

/-- At entry every borrow may hold what the parameter brought in. -/
def Abs.entry : Abs := ⟨fun _ => some [.par], []⟩

def chkFn (R : Rules) (P : List Fn) (F : Fn) : Bool := chkList R P F.tys Abs.entry F.body

/-- Every body is checked; function 0 is `main`, without parameters. -/
def check (R : Rules) (P : List Fn) : Bool :=
  P.all (chkFn R P) && (match P[0]? with | some F => F.params.isEmpty | none => false)

end SafeC.Thr
