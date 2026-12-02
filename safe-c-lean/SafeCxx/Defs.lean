-- Safe C++ (`-fsafe-cxx`) borrow rules: paths and loans, the checker, and an abstract heap to judge it by.
namespace SafeCxx

/-! ## Paths and loans (rule 1) -/

/-- A path element: a field, or `*`, "somewhere inside" (any number of field or buffer steps). -/
inductive El | fld (f : Nat) | star deriving DecidableEq, Repr

inductive Base | var (n : Nat) | param (n : Nat) | this | temp (n : Nat) deriving DecidableEq, Repr

/-- A loan is a path: a base and its elements. -/
structure Loan where
  base : Base
  els : List El
  deriving DecidableEq, Repr

/-- Rule 3 on the elements. A `*` matches the whole rest of the other path, not one element
(`Holes.elementwise_unsound` shows why it must). -/
def ov : List El → List El → Bool
  | [], _ => true
  | _ :: _, [] => true
  | .star :: _, _ :: _ => true
  | .fld _ :: _, .star :: _ => true
  | .fld f :: p, .fld g :: q => f == g && ov p q

/-- The variant that lets `*` match one element and keeps comparing. Not used by the checker. -/
def ovElem : List El → List El → Bool
  | [], _ => true
  | _ :: _, [] => true
  | .star :: p, _ :: q => ovElem p q
  | .fld _ :: p, .star :: q => ovElem p q
  | .fld f :: p, .fld g :: q => f == g && ovElem p q

/-- Rule 3: same base, and the elements may overlap. -/
def mayOv (a b : Loan) : Bool := a.base == b.base && ov a.els b.els

def hasStar : List El → Bool
  | [] => false
  | .star :: _ => true
  | .fld _ :: p => hasStar p

def endsStar : List El → Bool
  | [] => false
  | e :: p => match p with
    | [] => e == .star
    | _ :: _ => endsStar p

/-- Rule 4's "`Q` has a `*` at or after the first position where `Q` and `P` differ", where a `*` in
`P` counts as a difference even against a `*` in `Q` (`Holes.stated_unsound` shows why it must). -/
def hit : List El → List El → Bool
  | [], _ => false
  | q@(_ :: _), [] => hasStar q
  | .fld f :: q, .fld g :: p => if f = g then hit q p else hasStar q
  | q@(.star :: _), _ :: _ => hasStar q
  | q@(.fld _ :: _), .star :: _ => hasStar q

/-- Rule 4 read literally: a `*` in both at the same position is not a difference. -/
def hitStated : List El → List El → Bool
  | [], _ => false
  | q@(_ :: _), [] => hasStar q
  | .fld f :: q, .fld g :: p => if f = g then hitStated q p else hasStar q
  | .star :: q, .star :: p => hitStated q p
  | q@(.star :: _), .fld _ :: _ => hasStar q
  | q@(.fld _ :: _), .star :: _ => hasStar q

/-- Rule 4: a modifying operation at `P` invalidates the held loan `Q`. -/
def flag (cap : Nat) (Q P : Loan) : Bool := mayOv Q P && (hit Q.els P.els || decide (cap ≤ Q.els.length))

def flagStated (cap : Nat) (Q P : Loan) : Bool :=
  mayOv Q P && (hitStated Q.els P.els || decide (cap ≤ Q.els.length))

/-! ## Creating borrows (rule 2) -/

/-- Extend a loan by one element; a loan at the depth cap stays as it is and stands for anything deeper. -/
def ext (cap : Nat) (L : Loan) (e : El) : Loan :=
  if L.els.length < cap then { L with els := L.els ++ [e] } else L

/-- `fld f`: `x.f`. `own`: a call whose result borrows from an owner argument (`v[0]`, `s.substr()`).
`thru`: a call through a view or iterator. -/
inductive Op | fld (f : Nat) | own | thru deriving DecidableEq, Repr

/-- `thru` adds nothing to a loan that already ends in `*`. A loan that does not (a view of an inline
object) gets a `*`: "adds nothing" is only sound for loans that already point inside something. -/
def Op.apply (cap : Nat) : Op → Loan → Loan
  | .fld f, L => ext cap L (.fld f)
  | .own, L => ext cap L .star
  | .thru, L => if endsStar L.els then L else ext cap L .star

def applyOps (cap : Nat) : List Op → Loan → Loan
  | [], L => L
  | o :: os, L => applyOps cap os (o.apply cap L)

/-- Where a borrow starts: `&x` or a reference to `x`, or the loans another borrow (a view) holds. -/
inductive Src | place (b : Base) | held (r : Nat) deriving DecidableEq, Repr

structure Ex where
  src : Src
  ops : List Op
  deriving DecidableEq, Repr

/-- `bor r e`: borrow `r` now holds the loans of `e`. `modify e`: a modifying operation on the object
`e` names (a non-const call, a non-const reference argument, a write through a view). `endScope b`: the
scope of `b` ends; an exception into a handler is the `endScope` of each variable it leaves. -/
inductive Ins
  | bor (r : Nat) (e : Ex)
  | modify (e : Ex)
  | endScope (b : Base)
  | use (r : Nat)
  deriving Repr

def Ins.ex? : Ins → Option Ex
  | .bor _ e | .modify e => some e
  | _ => none

/-! ## The checker -/

def upd {α} (g : Nat → α) (x : Nat) (v : α) : Nat → α := fun y => if y = x then v else g y
def updB {α} (g : Base → α) (x : Base) (v : α) : Base → α := fun y => if y = x then v else g y

/-- Each borrow's loans, each with whether it is still valid; the variables whose scope ended. -/
structure St where
  bor : Nat → List (Loan × Bool)
  dead : Base → Bool

def St.init : St := ⟨fun _ => [], fun _ => false⟩

/-- Using a borrow with an invalid loan is an error (`none`). -/
def evalA (cap : Nat) (st : St) : Ex → Option (List Loan)
  | ⟨.place b, os⟩ => some [applyOps cap os ⟨b, []⟩]
  | ⟨.held r, os⟩ =>
    if (st.bor r).all (·.2) then some ((st.bor r).map fun x => applyOps cap os x.1) else none

def kill (st : St) (p : Loan → Bool) : St :=
  { st with bor := fun r => (st.bor r).map fun x => (x.1, x.2 && !p x.1) }

/-- One step, with the invalidation predicate `fl` as a parameter so `Holes` can run rule 4 as stated. -/
def stepA (cap : Nat) (fl : Loan → Loan → Bool) (st : St) : Ins → Option St
  | .bor r e => (evalA cap st e).map fun ls =>
      { st with bor := upd st.bor r (ls.map fun L => (L, !st.dead L.base)) }
  | .modify e => (evalA cap st e).map fun ls => kill st fun Q => ls.any fun P => fl Q P
  | .endScope b => some { kill st (·.base == b) with dead := updB st.dead b true }
  | .use r => if (st.bor r).all (·.2) then some st else none

def runA (cap : Nat) (fl : Loan → Loan → Bool) : St → List Ins → Bool
  | _, [] => true
  | st, i :: is => match stepA cap fl st i with
    | some st' => runA cap fl st' is
    | none => false

def check (cap : Nat) (is : List Ins) : Bool := runA cap (flag cap) St.init is
def checkStated (cap : Nat) (is : List Ins) : Bool := runA cap (flagStated cap) St.init is

/-! ## Call exclusivity (rule 5) -/

/-- An argument: whether it can mutate (non-const reference, writable view, object of a non-const
method), and its loans. -/
structure Arg where
  mutable : Bool
  loans : List Loan

def noOv (a b : Arg) : Bool := a.loans.all fun l => b.loans.all fun m => !mayOv l m
def compat (a b : Arg) : Bool := (!a.mutable || noOv a b) && (!b.mutable || noOv b a)

def callOk : List Arg → Bool
  | [] => true
  | a :: as => as.all (compat a) && callOk as

/-! ## The abstract heap -/

/-- A concrete step: a field (the sub-object is inline) or into an owned heap buffer. -/
inductive CEl | fld (f : Nat) | buf (k : Nat) deriving DecidableEq, Repr

/-- The concrete paths an abstract path stands for. A `*` is any sequence of concrete steps. -/
inductive Conc : List El → List CEl → Prop
  | nil : Conc [] []
  | fld {p c f} : Conc p c → Conc (.fld f :: p) (.fld f :: c)
  | star {p c} (d : List CEl) : Conc p c → Conc (.star :: p) (d ++ c)

/-- With the depth cap: a path at the cap stands for any deeper path. -/
def ConcC (cap : Nat) (L : List El) (c : List CEl) : Prop :=
  (L.length < cap ∧ Conc L c) ∨ (cap ≤ L.length ∧ Conc (L ++ [.star]) c)

/-- `q` is inside `p` past at least one buffer step: replacing that buffer frees `q`. -/
def UnderBuf (p q : List CEl) : Prop := ∃ m k n, q = p ++ (m ++ CEl.buf k :: n)

/-- Each location's address and contents. -/
structure Heap where
  addr : Base → List CEl → Nat
  val : Base → List CEl → Nat

/-- A modifying operation on the object at `(b, p)`: it may change anything inside `p`, but only moves
(frees) what is under a buffer of `p`; sub-objects at fields stay put. -/
structure Write (b : Base) (p : List CEl) (h h' : Heap) : Prop where
  frame : ∀ b' q, ¬ (b' = b ∧ p <+: q) → h'.addr b' q = h.addr b' q ∧ h'.val b' q = h.val b' q
  inline : ∀ q, ¬ UnderBuf p q → h'.addr b q = h.addr b q

/-! ## Concrete runs -/

/-- `own` and `thru` return something somewhere inside (`d`, any steps). -/
inductive OpsC : List Op → List CEl → List CEl → Prop
  | nil {c} : OpsC [] c c
  | fld {os c c' f} : OpsC os (c ++ [.fld f]) c' → OpsC (.fld f :: os) c c'
  | own {os c c'} (d : List CEl) : OpsC os (c ++ d) c' → OpsC (.own :: os) c c'
  | thru {os c c'} (d : List CEl) : OpsC os (c ++ d) c' → OpsC (.thru :: os) c c'

inductive All2 {α β} (R : α → β → Prop) : List α → List β → Prop
  | nil : All2 R [] []
  | cons {a b as bs} : R a b → All2 R as bs → All2 R (a :: as) (b :: bs)

/-- A borrow holds, for each loan, a place it may point to and that place's address when borrowed. -/
structure CSt where
  h : Heap
  alive : Base → Bool
  bor : Nat → List (Base × List CEl × Nat)

def CSt.init (h : Heap) : CSt := ⟨h, fun _ => true, fun _ => []⟩

/-- The place's variable is out of scope, or the memory there was freed (it moved). -/
def Dangles (s : CSt) (x : Base × List CEl × Nat) : Prop :=
  s.alive x.1 = false ∨ s.h.addr x.1 x.2.1 ≠ x.2.2

inductive EvC (s : CSt) : Ex → List (Base × List CEl) → Prop
  | place {b os c} : OpsC os [] c → EvC s ⟨.place b, os⟩ [(b, c)]
  | held {r os cs} : All2 (fun x y => x.1 = y.1 ∧ OpsC os x.2.1 y.2) (s.bor r) cs → EvC s ⟨.held r, os⟩ cs

inductive StepC : CSt → Ins → CSt → Prop
  | bor {s r e cs} : EvC s e cs →
      StepC s (.bor r e) { s with bor := upd s.bor r (cs.map fun c => (c.1, c.2, s.h.addr c.1 c.2)) }
  | modify {s e cs b p h'} : EvC s e cs → (b, p) ∈ cs → Write b p s.h h' → StepC s (.modify e) { s with h := h' }
  | endScope {s b} : StepC s (.endScope b) { s with alive := updB s.alive b false }
  | use {s r} : StepC s (.use r) s

/-- Some run reaches a use of a dangling borrow: `use r`, or going through `r` in an expression. -/
inductive Bad : CSt → List Ins → Prop
  | use {s r x is} : x ∈ s.bor r → Dangles s x → Bad s (.use r :: is)
  | deref {s i r os x is} : i.ex? = some ⟨.held r, os⟩ → x ∈ s.bor r → Dangles s x → Bad s (i :: is)
  | step {s s' i is} : StepC s i s' → Bad s' is → Bad s (i :: is)

end SafeCxx
