-- A count changes only together with its pointer (rules.md section 1): `T *__counted_by(n) p` and its
-- count are set as one group, which bounds safety checks at the group's end (new count <= what the new
-- pointer has); a lone change of either, a change through `&n`, or a statement between them is rejected.
namespace SafeC.Count

def upd {α : Type} (f : Nat → α) (x : Nat) (v : α) : Nat → α := fun y => if y = x then v else f y

/-- Counted pointers `p_k` with counts `n_k`; blocks have lengths and are never freed. -/
structure St where
  len : Nat → Nat
  next : Nat
  p : Nat → Option Nat
  n : Nat → Nat

def St.init : St := ⟨fun _ => 0, 0, fun _ => none, fun _ => 0⟩

/-- The value given to a counted pointer, with the bound its own type gives. -/
inductive PE where
  /-- `malloc(m * sizeof(T))`: a block of `m` elements. -/
  | alloc (m : Nat)
  /-- `p_j`, bounded by its count `n_j`. -/
  | ptr (j : Nat)
  | null

inductive Stmt where
  | skip
  | seq (a b : Stmt)
  | branch (c : Bool) (a b : Stmt)
  /-- `p_k = e; n_k = c;` -/
  | group (k : Nat) (e : PE) (c : Nat)
  /-- `p_k = e; mid; n_k = c;`: something between the two. -/
  | split (k : Nat) (e : PE) (mid : Stmt) (c : Nat)
  /-- `n_k = c;` alone. -/
  | setN (k c : Nat)
  /-- `p_k = e;` alone. -/
  | setP (k : Nat) (e : PE)
  /-- `size_t *q = &n_k; *q = c;`: the count changed through another name. -/
  | viaAddr (k c : Nat)
  /-- `p_k[i]`, checked against `n_k`. -/
  | read (k i : Nat)

/-- `ub`: an access outside the block. -/
inductive Out where
  | ok (st : St)
  | trap
  | ub
  | outOfFuel

def Out.then (o : Out) (f : St → Out) : Out := match o with | .ok st => f st | o => o
def Out.isUB : Out → Bool | .ub => true | _ => false

def evalPE (st : St) : PE → St × Option Nat × Nat
  | .alloc m => ({ st with len := upd st.len st.next m, next := st.next + 1 }, some st.next, m)
  | .ptr j => (st, st.p j, st.n j)
  | .null => (st, none, 0)

def St.setP (st : St) (k : Nat) (b : Option Nat) : St := { st with p := upd st.p k b }
def St.setN (st : St) (k c : Nat) : St := { st with n := upd st.n k c }

def exec : Nat → St → Stmt → Out
  | 0, _, _ => .outOfFuel
  | f + 1, st, s =>
    match s with
    | .skip => .ok st
    | .seq a b => (exec f st a).then fun st' => exec f st' b
    | .branch c a b => if c then exec f st a else exec f st b
    | .group k e c =>
      let (st1, b, bd) := evalPE st e
      if c ≤ bd then .ok ((st1.setP k b).setN k c) else .trap
    | .split k e mid c =>
      let (st1, b, bd) := evalPE st e
      (exec f (st1.setP k b) mid).then fun st2 => if c ≤ bd then .ok (st2.setN k c) else .trap
    | .setN k c => .ok (st.setN k c)
    | .setP k e => let (st1, b, _) := evalPE st e; .ok (st1.setP k b)
    | .viaAddr k c => .ok (st.setN k c)
    | .read k i =>
      if i < st.n k then
        match st.p k with
        | none => .trap
        | some b => if i < st.len b then .ok st else .ub
      else .trap

/-- One switch per check, for the counterexamples. -/
structure Rules where
  /-- `count-group`: neither is assigned alone. -/
  noLone : Bool
  /-- `count-address`, `count-behind`: no other name reaches the count. -/
  noAddr : Bool
  /-- `count-group-between`: nothing between the two. -/
  noBetween : Bool

def Rules.full : Rules := ⟨true, true, true⟩

def chk (R : Rules) : Stmt → Bool
  | .skip => true
  | .seq a b => chk R a && chk R b
  | .branch _ a b => chk R a && chk R b
  | .group .. => true
  | .split _ _ mid _ => !R.noBetween && chk R mid
  | .setN .. => !R.noLone
  | .setP .. => !R.noLone
  | .viaAddr .. => !R.noAddr
  | .read .. => true

/-! ## Soundness -/

/-- Every count is within its pointer's block. -/
def Inv (st : St) : Prop := ∀ k b, st.p k = some b → st.n k ≤ st.len b ∧ b < st.next

theorem evalPE_inv {st : St} (I : Inv st) (e : PE) {st1 : St} {b : Option Nat} {bd : Nat}
    (h : evalPE st e = (st1, b, bd)) : Inv st1 ∧ (∀ b', b = some b' → bd ≤ st1.len b' ∧ b' < st1.next) := by
  cases e with
  | alloc m =>
    simp only [evalPE, Prod.mk.injEq] at h
    obtain ⟨rfl, rfl, rfl⟩ := h
    refine ⟨fun k b h => ?_, fun b h => ?_⟩
    · obtain ⟨h1, h2⟩ := I k b h
      have : b ≠ st.next := Nat.ne_of_lt h2
      simp [upd, this, h1]; omega
    · cases h; simp [upd]
  | ptr j =>
    simp only [evalPE, Prod.mk.injEq] at h
    obtain ⟨rfl, rfl, rfl⟩ := h
    exact ⟨I, fun b h => I j b h⟩
  | null =>
    simp only [evalPE, Prod.mk.injEq] at h
    obtain ⟨rfl, rfl, rfl⟩ := h
    exact ⟨I, fun b h => by cases h⟩

theorem setPN_inv {st : St} (I : Inv st) {k b c} (hb : ∀ b', b = some b' → c ≤ st.len b' ∧ b' < st.next) :
    Inv ((st.setP k b).setN k c) := by
  intro j b' h
  by_cases e : j = k
  · subst e; simp [St.setP, St.setN, upd] at h ⊢; exact hb b' h
  · simp [St.setP, St.setN, upd, e] at h ⊢; exact I j b' h

def Good : Out → Prop
  | .ok st => Inv st
  | .ub => False
  | _ => True

theorem count_sound_inv : ∀ (fuel : Nat) (s : Stmt) (st : St), chk Rules.full s = true → Inv st →
    Good (exec fuel st s) := by
  intro fuel
  induction fuel with
  | zero => intro s st _ _; exact trivial
  | succ f ih =>
    intro s st hc I
    cases s with
    | skip => exact I
    | seq a b =>
      simp only [chk, Bool.and_eq_true] at hc
      have ha := ih a st hc.1 I
      simp only [exec]
      revert ha
      cases exec f st a with
      | ok st' => intro ha; exact ih b st' hc.2 ha
      | _ => intro ha; exact ha
    | branch c a b =>
      simp only [chk, Bool.and_eq_true] at hc
      cases c
      · exact ih b st hc.2 I
      · exact ih a st hc.1 I
    | group k e c =>
      rcases hE : evalPE st e with ⟨st1, b, bd⟩
      obtain ⟨I1, hb⟩ := evalPE_inv I e hE
      simp only [exec, hE]
      split
      · rename_i hc'
        exact setPN_inv I1 fun b' h => ⟨by have := (hb b' h).1; omega, (hb b' h).2⟩
      · exact trivial
    | split k e mid c => simp [chk, Rules.full] at hc
    | setN k c => simp [chk, Rules.full] at hc
    | setP k e => simp [chk, Rules.full] at hc
    | viaAddr k c => simp [chk, Rules.full] at hc
    | read k i =>
      simp only [exec]
      by_cases hi : i < st.n k
      · simp only [hi, ↓reduceIte]
        cases hp : st.p k with
        | none => exact trivial
        | some b =>
          have := (I k b hp).1
          simp only [show i < st.len b by omega, ↓reduceIte]
          exact I
      · simp only [hi, ↓reduceIte]; exact trivial

/-- **Counts stay within their blocks.** A program the checker accepts never
reads outside a block, from the empty start, for any fuel. -/
theorem count_sound (s : Stmt) (hc : chk Rules.full s = true) (fuel : Nat) :
    (exec fuel St.init s).isUB = false := by
  have := count_sound_inv fuel s St.init hc (fun _ _ h => by cases h)
  revert this
  cases exec fuel St.init s <;> simp [Out.isUB, Good]

/-! ## Examples -/

def run (s : Stmt) : Out := exec 50 St.init s

/-- `p = malloc(4 * sizeof *p), n = 4; p[3]; q = p, m = 2; q[1]; p = malloc(2 * ...), n = 2; p[1]; q[1];` -/
def counted : Stmt :=
  .seq (.group 0 (.alloc 4) 4) (.seq (.read 0 3) (.seq (.group 1 (.ptr 0) 2)
    (.seq (.read 1 1) (.seq (.group 0 (.alloc 2) 2) (.seq (.read 0 1) (.read 1 1))))))
theorem counted_ok : chk Rules.full counted = true := by decide
theorem counted_runs : (match run counted with | .ok _ => true | _ => false) = true := by decide
theorem counted_sound (fuel : Nat) : (exec fuel St.init counted).isUB = false := count_sound _ counted_ok fuel

/-- `p = malloc(2 * ...), n = 5;`: the group's end check traps. -/
theorem overcount_traps : (match run (.group 0 (.alloc 2) 5) with | .trap => true | _ => false) = true := by
  decide

/-- `p = malloc(2 * ...), n = 2; n = 5; p[4];` -/
def lone : Stmt := .seq (.group 0 (.alloc 2) 2) (.seq (.setN 0 5) (.read 0 4))
theorem need_noLone : chk Rules.full lone = false ∧ chk { Rules.full with noLone := false } lone = true ∧
    (run lone).isUB = true := by decide

/-- `p = malloc(2 * ...), n = 2; size_t *q = &n; *q = 5; p[4];` -/
def viaAddr : Stmt := .seq (.group 0 (.alloc 2) 2) (.seq (.viaAddr 0 5) (.read 0 4))
theorem need_noAddr : chk Rules.full viaAddr = false ∧ chk { Rules.full with noAddr := false } viaAddr = true ∧
    (run viaAddr).isUB = true := by decide

/-- `p = malloc(8 * ...), n = 8; p = malloc(1 * ...); p[5]; n = 1;` -/
def between : Stmt := .seq (.group 0 (.alloc 8) 8) (.split 0 (.alloc 1) (.read 0 5) 1)
theorem need_noBetween : chk Rules.full between = false ∧ chk { Rules.full with noBetween := false } between = true ∧
    (run between).isUB = true := by decide

#print axioms count_sound

end SafeC.Count
