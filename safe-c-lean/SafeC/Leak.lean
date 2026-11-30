-- Leaks (rules.md section 4): an owner is freed, returned, given away or let go before it ends,
-- and a struct is freed only after its owning fields are empty. Syntax, semantics, checker.
namespace SafeC.Leak

/-! ## State

Every heap block is a struct with two owning fields, `false` and `true`
(`struct node { struct node *_Owned a, *_Owned b; }`). With `two = false` in
the checker the struct has one owning field, `false`, and nothing is ever
stored in `true`. -/

inductive Val where
  | null
  | heap (b : Nat)
  deriving DecidableEq, Repr

structure St where
  /-- Owner locals. -/
  ρ : Nat → Val
  /-- Blocks not yet freed. -/
  alive : Nat → Bool
  /-- The owning fields of each block. -/
  fld : Nat → Bool → Val
  /-- The block the next `malloc` returns. -/
  next : Nat
  /-- Ghost: blocks let go on purpose with `(void)_Take(p)`. -/
  gone : Nat → Bool

def upd {α : Type} (f : Nat → α) (x : Nat) (v : α) : Nat → α :=
  fun y => if y = x then v else f y

def upd2 (g : Nat → Bool → Val) (a : Nat) (f : Bool) (v : Val) : Nat → Bool → Val :=
  fun b k => if b = a ∧ k = f then v else g b k

def St.setV (st : St) (x : Nat) (v : Val) : St := { st with ρ := upd st.ρ x v }

def St.init : St := ⟨fun _ => .null, fun _ => false, fun _ _ => .null, 0, fun _ => false⟩

/-- `calloc` of a struct: a fresh block whose owning fields are null. -/
def St.grow (st : St) : St :=
  { st with alive := upd st.alive st.next true,
            fld := fun b k => if b = st.next then .null else st.fld b k,
            next := st.next + 1 }

/-- `ub` is a double free, or a use of a freed block. -/
inductive Out where
  | ok (st : St)
  | ret (st : St) (v : Val)
  | trap
  | ub
  | outOfFuel

def Out.then (o : Out) (f : St → Out) : Out :=
  match o with
  | .ok st => f st
  | o => o

def Out.isUB : Out → Bool
  | .ub => true
  | _ => false

/-! ## Syntax

A struct on the stack is its owning fields as owner locals (scalar
replacement, as in `Own.lean`). -/

inductive Stmt where
  | skip
  | seq (a b : Stmt)
  /-- `if (c) a else b`, for a condition the checker does not look at. -/
  | branch (c : Bool) (a b : Stmt)
  /-- `x = calloc(1, sizeof *x)`; `ok = false` is the run where it returns NULL. -/
  | alloc (x : Nat) (ok : Bool)
  | free (x : Nat)
  /-- `y = x` between owners: a move. -/
  | move (y x : Nat)
  /-- `(void)_Take(x)`: let it go on purpose. -/
  | letgo (x : Nat)
  /-- `if (!x) a else b` -/
  | ifnull (x : Nat) (a b : Stmt)
  /-- `y = _Take(x->f)` -/
  | takeF (y x : Nat) (f : Bool)
  /-- `x->f = y` -/
  | putF (x : Nat) (f : Bool) (y : Nat)
  /-- `if (!x->f) a else b` -/
  | ifnullF (x : Nat) (f : Bool) (a b : Stmt)
  /-- `{ T *_Owned x = NULL; body }` -/
  | decl (x : Nat) (body : Stmt)
  /-- A loop whose condition the checker does not look at; this run goes round `n` times. -/
  | loop (n : Nat) (body : Stmt)
  /-- `while (x) body` -/
  | wh (x : Nat) (body : Stmt)
  /-- `return x;` or `return;` -/
  | ret (r : Option Nat)
  deriving Repr

/-! ## Semantics -/

def exec : Nat → St → Stmt → Out
  | 0, _, _ => .outOfFuel
  | n + 1, st, s =>
    match s with
    | .skip => .ok st
    | .seq a b => (exec n st a).then fun st' => exec n st' b
    | .branch c a b => if c then exec n st a else exec n st b
    | .alloc x ok => .ok (if ok then st.grow.setV x (.heap st.next) else st.setV x .null)
    | .free x =>
      match st.ρ x with
      | .null => .ok st
      | .heap b => if st.alive b then .ok { st with alive := upd st.alive b false } else .ub
    | .move y x => .ok (st.setV y (st.ρ x))
    | .letgo x =>
      match st.ρ x with
      | .null => .ok st
      | .heap b => .ok { st.setV x .null with gone := upd st.gone b true }
    | .ifnull x a b => if st.ρ x = .null then exec n st a else exec n st b
    | .takeF y x f =>
      match st.ρ x with
      | .null => .trap
      | .heap a =>
        if st.alive a then .ok ({ st with fld := upd2 st.fld a f .null }.setV y (st.fld a f)) else .ub
    | .putF x f y =>
      match st.ρ x with
      | .null => .trap
      | .heap a => if st.alive a then .ok { st with fld := upd2 st.fld a f (st.ρ y) } else .ub
    | .ifnullF x f a b =>
      match st.ρ x with
      | .null => .trap
      | .heap c =>
        if st.alive c then (if st.fld c f = .null then exec n st a else exec n st b) else .ub
    | .decl x body => (exec n (st.setV x .null) body).then fun st' => .ok (st'.setV x (st.ρ x))
    | .loop 0 _ => .ok st
    | .loop (k + 1) body => (exec n st body).then fun st' => exec n st' (.loop k body)
    | .wh x body =>
      if st.ρ x = .null then .ok st else (exec n st body).then fun st' => exec n st' (.wh x body)
    | .ret r => .ret st (match r with | none => .null | some x => st.ρ x)

/-! ## Checker

Per owner local: known null, an owner (null or a block it owns) with the
owning fields known empty, or dead (moved, freed, or out of scope). The
compiler's `Own` with `Null`, `Own`, and `Dead`. Its `Dead` with `Leaky` (an
owner on one path, gone on the other) is rejected at the join here: such a
local can never be freed, given away or forgotten again, so the compiler
rejects it at the next return or scope end anyway. -/

inductive Av where
  | null
  | own (e0 e1 : Bool)
  | dead
  deriving DecidableEq, Repr

def Av.holds : Av → Bool
  | .own _ _ => true
  | _ => false

def ems (e0 e1 f : Bool) : Bool := if f then e1 else e0

def setE (e0 e1 f v : Bool) : Av := if f then .own e0 v else .own v e1

abbrev AS := Nat → Av

def joinAv : Av → Av → Option Av
  | .null, .null => some .null
  | .null, .own a b => some (.own a b)
  | .own a b, .null => some (.own a b)
  | .own a b, .own c d => some (.own (a && c) (b && d))
  | .dead, .dead => some .dead
  | .null, .dead => some .dead
  | .dead, .null => some .dead
  | _, _ => none

def join (vs : List Nat) (A B : AS) : Option AS :=
  if vs.all (fun x => (joinAv (A x) (B x)).isSome) then
    some (fun x => (joinAv (A x) (B x)).getD .dead)
  else none

/-- `none` is an unreachable point (every path returned). -/
def joinR (vs : List Nat) : Option AS → Option AS → Option (Option AS)
  | none, r => some r
  | r, none => some r
  | some A, some B => (join vs A B).map some

def grd {α : Type} (b : Bool) (r : Option α) : Option α := if b then r else none

/-- `vs` lists the program's locals; `two`: the struct has two owning fields. -/
def chk (vs : List Nat) (two : Bool) : Stmt → AS → Option (Option AS)
  | .skip, A => some (some A)
  | .seq a b, A =>
    match chk vs two a A with
    | none => none
    | some none => some none
    | some (some A') => chk vs two b A'
  | .branch _ a b, A =>
    match chk vs two a A, chk vs two b A with
    | some r1, some r2 => joinR vs r1 r2
    | _, _ => none
  | .alloc x _, A => grd (vs.contains x && !(A x).holds) (some (some (upd A x (.own true true))))
  | .free x, A => grd (A x == .own true true) (some (some (upd A x .dead)))
  | .move y x, A =>
    match A x with
    | .own e0 e1 =>
      grd (vs.contains y && y != x && !(A y).holds) (some (some (upd (upd A y (.own e0 e1)) x .dead)))
    | _ => none
  | .letgo x, A =>
    match A x with
    | .own _ _ => some (some (upd A x .null))
    | _ => none
  | .ifnull x a b, A =>
    match A x with
    | .own _ _ =>
      match chk vs two a (upd A x .null), chk vs two b A with
      | some r1, some r2 => joinR vs r1 r2
      | _, _ => none
    | _ => none
  | .takeF y x f, A =>
    match A x with
    | .own e0 e1 =>
      grd (vs.contains y && y != x && !(A y).holds && (two || !f))
        (some (some (upd (upd A x (setE e0 e1 f true)) y (.own false (!two)))))
    | _ => none
  | .putF x f y, A =>
    match A x, A y with
    | .own e0 e1, .own _ _ =>
      grd (x != y && ems e0 e1 f && (two || !f)) (some (some (upd (upd A x (setE e0 e1 f false)) y .dead)))
    | _, _ => none
  | .ifnullF x f a b, A =>
    match A x with
    | .own e0 e1 =>
      match chk vs two a (upd A x (setE e0 e1 f true)), chk vs two b A with
      | some r1, some r2 => joinR vs r1 r2
      | _, _ => none
    | _ => none
  | .decl x body, A =>
    grd (vs.contains x && !(A x).holds)
      (match chk vs two body (upd A x .null) with
       | none => none
       | some none => some none
       | some (some B) => grd (!(B x).holds) (some (some (upd B x (A x)))))
  | .loop _ body, A =>
    match chk vs two body A with
    | none => none
    | some none => some (some A)
    | some (some B) => grd (vs.all fun x => B x == A x) (some (some A))
  | .wh x body, A =>
    match A x with
    | .own _ _ =>
      match chk vs two body A with
      | none => none
      | some none => some (some (upd A x .null))
      | some (some B) => grd (vs.all fun x => B x == A x) (some (some (upd A x .null)))
    | _ => none
  | .ret r, A =>
    grd (vs.all (fun y => some y == r || !(A y).holds) &&
         (match r with | none => true | some x => vs.contains x && A x != .dead))
      (some none)

def A0 : AS := fun _ => .null

/-- A function body: falling off the end is `return;`. -/
def check (vs : List Nat) (two : Bool) (s : Stmt) : Bool :=
  match chk vs two s A0 with
  | none => false
  | some none => true
  | some (some A) => vs.all fun x => !(A x).holds

def run (s : Stmt) (fuel : Nat := 100) : Out := exec fuel St.init s

end SafeC.Leak
