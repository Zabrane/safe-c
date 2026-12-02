-- The leak theorem: a checked body never double frees or touches a freed block, and when it
-- returns every live block is reachable from the returned owner or from a block let go on purpose.
import SafeC.Leak
namespace SafeC.Leak

/-! ## The invariant

Who holds a block: an owner local the checker counts as an owner, an owning
field of a live block, or the let-go set. Every live block has one holder
(`uniq`, as a ghost owner map) and is reachable from a local or the let-go
set through owning fields of live blocks (`reach`). -/

inductive Holder where
  | var (x : Nat)
  | fld (a : Nat) (f : Bool)
  | gone
  deriving DecidableEq

def HoldsB (A : AS) (st : St) : Holder → Nat → Prop
  | .var x, b => (A x).holds = true ∧ st.ρ x = .heap b
  | .fld a f, b => st.alive a = true ∧ st.fld a f = .heap b
  | .gone, b => st.gone b = true

inductive Reach (st : St) (root : Nat → Prop) : Nat → Prop
  | root {b : Nat} : root b → Reach st root b
  | step {a b : Nat} (f : Bool) : Reach st root a → st.alive a = true → st.fld a f = .heap b →
      Reach st root b

def Root (A : AS) (st : St) (b : Nat) : Prop :=
  (∃ x, (A x).holds = true ∧ st.ρ x = .heap b) ∨ st.gone b = true

def OutV (vs : List Nat) (A : AS) : Prop := ∀ x, x ∉ vs → A x = .null

structure Inv (vs : List Nat) (two : Bool) (A : AS) (st : St) : Prop where
  out : OutV vs A
  nul : ∀ x, A x = .null → st.ρ x = .null
  own : ∀ x e0 e1 b, A x = .own e0 e1 → st.ρ x = .heap b →
    st.alive b = true ∧ (e0 = true → st.fld b false = .null) ∧ (e1 = true → st.fld b true = .null)
  heap : ∀ a f b, st.alive a = true → st.fld a f = .heap b → st.alive b = true
  gone : ∀ b, st.gone b = true → st.alive b = true
  fresh : ∀ b, st.alive b = true → b < st.next
  one : two = false → ∀ a, st.fld a true = .null
  uniq : ∃ ω : Nat → Holder, ∀ h b, HoldsB A st h b → ω b = h
  reach : ∀ b, st.alive b = true → Reach st (Root A st) b

/-- What a return leaves: every live block is reachable from the returned
pointer or from a block let go on purpose. -/
def Final (st : St) (v : Val) : Prop :=
  ∀ b, st.alive b = true → Reach st (fun c => v = .heap c ∨ st.gone c = true) b

/-! ## Small lemmas -/

@[simp] theorem setV_ρ (st : St) (x : Nat) (v : Val) : (st.setV x v).ρ = upd st.ρ x v := rfl
@[simp] theorem setV_alive (st : St) (x : Nat) (v : Val) : (st.setV x v).alive = st.alive := rfl
@[simp] theorem setV_fld (st : St) (x : Nat) (v : Val) : (st.setV x v).fld = st.fld := rfl
@[simp] theorem setV_next (st : St) (x : Nat) (v : Val) : (st.setV x v).next = st.next := rfl
@[simp] theorem setV_gone (st : St) (x : Nat) (v : Val) : (st.setV x v).gone = st.gone := rfl
@[simp] theorem grow_ρ (st : St) : st.grow.ρ = st.ρ := rfl
@[simp] theorem grow_alive (st : St) : st.grow.alive = upd st.alive st.next true := rfl
@[simp] theorem grow_fld (st : St) :
    st.grow.fld = fun b k => if b = st.next then .null else st.fld b k := rfl
@[simp] theorem grow_next (st : St) : st.grow.next = st.next + 1 := rfl
@[simp] theorem grow_gone (st : St) : st.grow.gone = st.gone := rfl

theorem upd_eq {α : Type} (f : Nat → α) (x : Nat) (v : α) : upd f x v x = v := by simp [upd]
theorem upd_ne {α : Type} (f : Nat → α) {x y : Nat} (v : α) (h : y ≠ x) : upd f x v y = f y := by
  simp [upd, h]

theorem holds_iff {a : Av} : a.holds = true ↔ ∃ e0 e1, a = .own e0 e1 := by
  cases a <;> simp [Av.holds]

theorem setV_same {st : St} {x : Nat} {v : Val} (h : st.ρ x = v) : st.setV x v = st := by
  cases st; simp only [St.setV]; congr 1; funext y; by_cases e : y = x
  · subst e; simp [upd, ← h]
  · simp [upd, e]

theorem Reach.tr {st st' : St} {root root' : Nat → Prop} (P : Nat → Prop)
    (hroot : ∀ c, root c → P c → Reach st' root' c)
    (hedge : ∀ a f c, st.alive a = true → st.fld a f = .heap c → P c →
      P a ∧ (Reach st' root' a → Reach st' root' c)) :
    ∀ {b}, Reach st root b → P b → Reach st' root' b := by
  intro b h
  induction h with
  | root h => exact fun hp => hroot _ h hp
  | step f _ ha he ih =>
    intro hp
    obtain ⟨pa, k⟩ := hedge _ f _ ha he hp
    exact k (ih pa)

theorem Inv.own' {vs two A st} (I : Inv vs two A st) {x b} (hx : (A x).holds = true)
    (hb : st.ρ x = .heap b) : st.alive b = true := by
  obtain ⟨e0, e1, h⟩ := holds_iff.1 hx
  exact (I.own x e0 e1 b h hb).1

theorem Inv.mem {vs two A st} (I : Inv vs two A st) {x} (hx : (A x).holds = true) : x ∈ vs := by
  refine Classical.byContradiction fun h' => ?_
  rw [I.out x h'] at hx; cases hx

/-! ## One lemma per statement -/

/-- Give `x` a state that holds nothing it did not hold (decl, `if (!x)`, failed `malloc`). -/
theorem inv_set {vs two A st x k v} (I : Inv vs two A st)
    (hx : (A x).holds = false ∨ st.ρ x = .null) (hk : k.holds = true → v = .null)
    (hn : k = .null → v = .null) (ho : x ∉ vs → k = .null) :
    Inv vs two (upd A x k) (st.setV x v) where
  out y hy := by
    by_cases h : y = x
    · subst h; simp [upd, ho hy]
    · simp [upd, h, I.out y hy]
  nul y hy := by
    by_cases h : y = x
    · subst h; simp [upd] at hy; simp [St.setV, upd, hn hy]
    · simp [upd, h] at hy; simp [St.setV, upd, h, I.nul y hy]
  own y e0 e1 b hy hb := by
    by_cases h : y = x
    · subst h; simp [upd] at hy; subst hy; simp [St.setV, upd, hk rfl] at hb
    · simp [upd, h] at hy; simp [St.setV, upd, h] at hb; exact I.own y e0 e1 b hy hb
  heap := I.heap
  gone := I.gone
  fresh := I.fresh
  one := I.one
  uniq := by
    obtain ⟨ω, hω⟩ := I.uniq
    refine ⟨ω, fun h b hh => hω h b ?_⟩
    cases h with
    | var y =>
      simp only [HoldsB] at hh ⊢
      by_cases e : y = x
      · subst e; simp [St.setV, upd] at hh; have := hk hh.1; rw [this] at hh; cases hh.2
      · simpa [St.setV, upd, e] using hh
    | fld a f => exact hh
    | gone => exact hh
  reach b hb := by
    refine Reach.tr (st := st) (root := Root A st) (st' := st.setV x v) (fun _ => True) (fun c hc _ => .root ?_)
      (fun a f c ha he _ => ⟨trivial, fun r => .step f r ha he⟩) (I.reach b hb) trivial
    rcases hc with ⟨y, hy1, hy2⟩ | hg
    · refine Or.inl ⟨y, ?_⟩
      by_cases e : y = x
      · subst e; rcases hx with hx | hx
        · rw [hx] at hy1; cases hy1
        · rw [hx] at hy2; cases hy2
      · simpa [St.setV, upd, e] using And.intro hy1 hy2
    · exact Or.inr hg

theorem own_holds {A : AS} {x e0 e1} (h : A x = .own e0 e1) : (A x).holds = true := by simp [h, Av.holds]

theorem inv_alloc {vs two A st x} (I : Inv vs two A st) (hm : x ∈ vs) (hx : (A x).holds = false) :
    Inv vs two (upd A x (.own true true)) (st.grow.setV x (.heap st.next)) := by
  obtain ⟨ω, hω⟩ := I.uniq
  have fr : ∀ b, st.alive b = true → b ≠ st.next := fun b h => Nat.ne_of_lt (I.fresh b h)
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · intro y hy
    have : y ≠ x := fun e => hy (e ▸ hm)
    simp [upd, this, I.out y hy]
  · intro y hy
    by_cases h : y = x
    · subst h; simp [upd] at hy
    · simp [upd, h] at hy; simp [St.setV, upd, h, I.nul y hy]
  · intro y e0 e1 b hy hb
    by_cases h : y = x
    · subst h; simp [St.setV, upd] at hb hy; subst hb; simp [St.grow, upd]
    · simp [upd, h] at hy; simp [St.setV, upd, h] at hb
      obtain ⟨h1, h2, h3⟩ := I.own y e0 e1 b hy hb
      simp [St.grow, St.setV, upd, fr b h1, h1]; exact ⟨h2, h3⟩
  · intro a f b ha he
    simp only [St.setV, St.grow, upd] at ha he ⊢
    by_cases e : a = st.next
    · simp [e] at he
    · simp [e] at ha he; simp [I.heap a f b ha he]
  · intro b hb; simp [St.setV, St.grow, upd, I.gone b hb]
  · intro b hb
    simp only [St.setV, St.grow, upd] at hb ⊢
    by_cases e : b = st.next
    · omega
    · simp [e] at hb; have := I.fresh b hb; omega
  · intro h a; simp only [St.setV, St.grow]; by_cases e : a = st.next
    · simp [e]
    · simp [e, I.one h a]
  · refine ⟨upd ω st.next (.var x), fun h b hh => ?_⟩
    cases h with
    | var y =>
      simp only [HoldsB] at hh
      by_cases e : y = x
      · subst e; simp [St.setV, upd] at hh; rw [← hh.2]; simp [upd]
      · simp [St.setV, upd, e] at hh
        have hb := I.own' hh.1 hh.2
        simp [upd, fr b hb]; exact hω _ _ ⟨hh.1, hh.2⟩
    | fld a f =>
      simp only [HoldsB, St.setV, St.grow, upd] at hh
      by_cases e : a = st.next
      · simp [e] at hh
      · simp [e] at hh
        have hb := I.heap a f b hh.1 hh.2
        simp [upd, fr b hb]; exact hω _ _ ⟨hh.1, hh.2⟩
    | gone =>
      simp only [HoldsB, St.setV, St.grow] at hh
      simp [upd, fr b (I.gone b hh)]; exact hω _ _ hh
  · intro b hb
    by_cases e : b = st.next
    · subst e; exact .root (Or.inl ⟨x, by simp [upd, Av.holds], by simp [St.setV, upd]⟩)
    · simp [St.setV, St.grow, upd, e] at hb
      refine Reach.tr (st := st) (root := Root A st) (st' := st.grow.setV x (.heap st.next))
        (fun c => st.alive c = true) (fun c hc _ => .root ?_) (fun a f c ha he _ => ⟨ha, fun r => .step f r
          (by simp [St.setV, St.grow, upd, ha]) (by simp [St.setV, St.grow, fr a ha, he])⟩) (I.reach b hb) hb
      rcases hc with ⟨y, hy1, hy2⟩ | hg
      · have e : y ≠ x := fun e => by subst e; rw [hx] at hy1; cases hy1
        exact Or.inl ⟨y, by simp [upd, e, hy1], by simp [St.setV, upd, e, hy2]⟩
      · exact Or.inr hg

theorem inv_free {vs two A st x b} (I : Inv vs two A st) (hx : A x = .own true true)
    (hb : st.ρ x = .heap b) : Inv vs two (upd A x .dead) { st with alive := upd st.alive b false } := by
  obtain ⟨ω, hω⟩ := I.uniq
  have hxb : ω b = .var x := hω _ _ ⟨own_holds hx, hb⟩
  obtain ⟨_, hf0, hf1⟩ := I.own x true true b hx hb
  have nb : ∀ h, HoldsB A st h b → h = .var x := fun h hh => (hω h b hh).symm.trans hxb
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · intro y hy
    by_cases h : y = x
    · subst h; exact absurd (I.mem (own_holds hx)) hy
    · simp [upd, h, I.out y hy]
  · intro y hy
    by_cases h : y = x
    · subst h; simp [upd] at hy
    · simp [upd, h] at hy; exact I.nul y hy
  · intro y e0 e1 c hy hc
    by_cases h : y = x
    · subst h; simp [upd] at hy
    · simp [upd, h] at hy
      have hcb : c ≠ b := fun e => by subst e; cases nb (.var y) ⟨own_holds hy, hc⟩; exact h rfl
      obtain ⟨h1, h2, h3⟩ := I.own y e0 e1 c hy hc
      simp [upd, hcb, h1]; exact ⟨h2, h3⟩
  · intro a f c ha he
    simp only [upd] at ha ⊢
    by_cases e : a = b
    · simp [e] at ha
    · simp [e] at ha
      have hcb : c ≠ b := fun e' => by subst e'; cases nb (.fld a f) ⟨ha, he⟩
      simp [hcb, I.heap a f c ha he]
  · intro c hc
    have hcb : c ≠ b := fun e' => by subst e'; cases nb .gone hc
    simp [upd, hcb, I.gone c hc]
  · intro c hc; simp only [upd] at hc; by_cases e : c = b
    · simp [e] at hc
    · simp [e] at hc; exact I.fresh c hc
  · exact I.one
  · refine ⟨ω, fun h c hh => hω h c ?_⟩
    cases h with
    | var y =>
      by_cases e : y = x
      · subst e; simp [HoldsB, upd, Av.holds] at hh
      · simpa [HoldsB, upd, e] using hh
    | fld a f =>
      simp only [HoldsB, upd] at hh ⊢
      by_cases e : a = b
      · simp [e] at hh
      · simpa [e] using hh
    | gone => exact hh
  · intro c hc
    simp only [upd] at hc
    have hcb : c ≠ b := fun e => by simp [e] at hc
    simp [hcb] at hc
    refine Reach.tr (st := st) (root := Root A st) (st' := { st with alive := upd st.alive b false })
      (fun c => c ≠ b) (fun c hr hcb => .root ?_) (fun a f c ha he hcb => ?_) (I.reach c hc) hcb
    · rcases hr with ⟨y, hy1, hy2⟩ | hg
      · have e : y ≠ x := fun e => by subst e; rw [hb] at hy2; cases hy2; exact hcb rfl
        exact Or.inl ⟨y, by simp [upd, e, hy1], hy2⟩
      · exact Or.inr hg
    · have hab : a ≠ b := fun e => by
        subst e; cases f
        · rw [hf0 rfl] at he; cases he
        · rw [hf1 rfl] at he; cases he
      exact ⟨hab, fun r => .step f r (by simp [upd, hab, ha]) he⟩

theorem inv_move {vs two A st x y e0 e1} (I : Inv vs two A st) (hx : A x = .own e0 e1)
    (hm : y ∈ vs) (hyx : y ≠ x) (hy : (A y).holds = false) :
    Inv vs two (upd (upd A y (.own e0 e1)) x .dead) (st.setV y (st.ρ x)) := by
  obtain ⟨ω, hω⟩ := I.uniq
  have hxm := I.mem (own_holds hx)
  refine ⟨?_, ?_, ?_, I.heap, I.gone, I.fresh, I.one, ?_, ?_⟩
  · intro z hz
    have h1 : z ≠ x := fun e => hz (e ▸ hxm)
    have h2 : z ≠ y := fun e => hz (e ▸ hm)
    simp [upd, h1, h2, I.out z hz]
  · intro z hz
    by_cases h1 : z = x
    · subst h1; simp [upd] at hz
    by_cases h2 : z = y
    · subst h2; simp [upd, h1] at hz
    simp [upd, h1, h2] at hz; simp [upd, h2, I.nul z hz]
  · intro z d0 d1 b hz hb
    by_cases h1 : z = x
    · subst h1; simp [upd] at hz
    by_cases h2 : z = y
    · subst h2; simp [upd, h1] at hz; obtain ⟨rfl, rfl⟩ := hz
      simp [upd] at hb; exact I.own x _ _ b hx hb
    simp [upd, h1, h2] at hz; simp [upd, h2] at hb; exact I.own z d0 d1 b hz hb
  · refine ⟨fun b => if ω b = .var x then .var y else ω b, fun h b hh => ?_⟩
    cases h with
    | var z =>
      simp only [HoldsB] at hh
      by_cases h1 : z = x
      · subst h1; simp [upd, Av.holds] at hh
      by_cases h2 : z = y
      · subst h2; simp [upd, h1] at hh
        simp [hω (.var x) b ⟨own_holds hx, hh.2⟩]
      simp [upd, h1, h2] at hh
      have := hω (.var z) b ⟨hh.1, hh.2⟩
      simp [this, h1]
    | fld a f =>
      have := hω (.fld a f) b hh
      simp [this]
    | gone =>
      have := hω .gone b hh
      simp [this]
  · intro b hb
    refine Reach.tr (st := st) (root := Root A st) (st' := st.setV y (st.ρ x)) (fun _ => True)
      (fun c hc _ => .root ?_) (fun a f c ha he _ => ⟨trivial, fun r => .step f r ha he⟩) (I.reach b hb) trivial
    rcases hc with ⟨z, hz1, hz2⟩ | hg
    · refine Or.inl ?_
      by_cases h1 : z = x
      · subst h1; exact ⟨y, by simp [upd, hyx, Av.holds], by simp [upd, hz2]⟩
      have h2 : z ≠ y := fun e => by subst e; rw [hy] at hz1; cases hz1
      exact ⟨z, by simp [upd, h1, h2, hz1], by simp [upd, h2, hz2]⟩
    · exact Or.inr hg

theorem inv_letgo {vs two A st x e0 e1 b} (I : Inv vs two A st) (hx : A x = .own e0 e1)
    (hb : st.ρ x = .heap b) :
    Inv vs two (upd A x .null) { st.setV x .null with gone := upd st.gone b true } := by
  obtain ⟨ω, hω⟩ := I.uniq
  have hxb : ω b = .var x := hω _ _ ⟨own_holds hx, hb⟩
  have nb : ∀ h, HoldsB A st h b → h = .var x := fun h hh => (hω h b hh).symm.trans hxb
  refine ⟨?_, ?_, ?_, I.heap, ?_, I.fresh, I.one, ?_, ?_⟩
  · intro y hy
    by_cases h : y = x
    · subst h; simp [upd]
    · simp [upd, h, I.out y hy]
  · intro y hy
    by_cases h : y = x
    · subst h; simp [upd]
    · simp [upd, h] at hy; simp [upd, h, I.nul y hy]
  · intro y d0 d1 c hy hc
    by_cases h : y = x
    · subst h; simp [upd] at hy
    · simp [upd, h] at hy; simp [upd, h] at hc; exact I.own y d0 d1 c hy hc
  · intro c hc
    simp only [upd] at hc
    by_cases e : c = b
    · subst e; exact (I.own x e0 e1 c hx hb).1
    · simp [e] at hc; exact I.gone c hc
  · refine ⟨upd ω b .gone, fun h c hh => ?_⟩
    cases h with
    | var y =>
      simp only [HoldsB] at hh
      by_cases h : y = x
      · subst h; simp [upd, Av.holds] at hh
      simp [upd, h] at hh
      have := hω (.var y) c ⟨hh.1, hh.2⟩
      have hcb : c ≠ b := fun e => by subst e; cases nb (.var y) ⟨hh.1, hh.2⟩; exact h rfl
      simp [upd, hcb, this]
    | fld a f =>
      have := hω (.fld a f) c hh
      have hcb : c ≠ b := fun e => by subst e; cases nb (.fld a f) hh
      simp [upd, hcb, this]
    | gone =>
      simp only [HoldsB, upd] at hh
      by_cases e : c = b
      · subst e; simp [upd]
      · simp [e] at hh; simp [upd, e, hω .gone c hh]
  · intro c hc
    refine Reach.tr (st := st) (root := Root A st) (st' := { st.setV x .null with gone := upd st.gone b true })
      (fun _ => True) (fun c hc _ => .root ?_) (fun a f c ha he _ => ⟨trivial, fun r => .step f r ha he⟩)
      (I.reach c hc) trivial
    rcases hc with ⟨y, hy1, hy2⟩ | hg
    · by_cases h : y = x
      · subst h; rw [hb] at hy2; cases hy2; exact Or.inr (by simp [upd])
      · exact Or.inl ⟨y, by simp [upd, h, hy1], by simp [upd, h, hy2]⟩
    · refine Or.inr ?_
      simp only [upd]; by_cases e : c = b
      · simp [e]
      · simp [e, hg]

theorem ems_setE {e0 e1 f v} : setE e0 e1 f v = .own (if f then e0 else v) (if f then v else e1) := by
  cases f <;> rfl

/-- `if (!x->f)`: on the true side the field is known empty. -/
theorem inv_flag {vs two A st x e0 e1 c f} (I : Inv vs two A st) (hx : A x = .own e0 e1)
    (hc : st.ρ x = .heap c) (hf : st.fld c f = .null) :
    Inv vs two (upd A x (setE e0 e1 f true)) st := by
  obtain ⟨ω, hω⟩ := I.uniq
  have hxm := I.mem (own_holds hx)
  have hh' : ∀ y, (upd A x (setE e0 e1 f true) y).holds = (A y).holds := by
    intro y; by_cases h : y = x
    · subst h; simp [upd, hx, ems_setE, Av.holds]
    · simp [upd, h]
  refine ⟨?_, ?_, ?_, I.heap, I.gone, I.fresh, I.one, ?_, ?_⟩
  · intro y hy
    have : y ≠ x := fun e => hy (e ▸ hxm)
    simp [upd, this, I.out y hy]
  · intro y hy
    by_cases h : y = x
    · subst h; simp [upd, ems_setE] at hy
    · simp [upd, h] at hy; exact I.nul y hy
  · intro y d0 d1 b hy hb
    by_cases h : y = x
    · subst h; simp [upd, ems_setE] at hy
      rw [hc] at hb; cases hb
      obtain ⟨h1, h2, h3⟩ := I.own y e0 e1 c hx hc
      refine ⟨h1, ?_, ?_⟩ <;> cases f <;> simp_all
    · simp [upd, h] at hy; exact I.own y d0 d1 b hy hb
  · refine ⟨ω, fun h b hh => hω h b ?_⟩
    cases h with
    | var y => simp only [HoldsB] at hh ⊢; rw [hh'] at hh; exact hh
    | fld a f => exact hh
    | gone => exact hh
  · intro b hb
    refine Reach.tr (st := st) (root := Root A st) (st' := st) (fun _ => True)
      (fun c hc _ => .root ?_) (fun a f c ha he _ => ⟨trivial, fun r => .step f r ha he⟩) (I.reach b hb) trivial
    rcases hc with ⟨y, hy1, hy2⟩ | hg
    · exact Or.inl ⟨y, by rw [hh']; exact hy1, hy2⟩
    · exact Or.inr hg

theorem upd2_apply (g : Nat → Bool → Val) (a : Nat) (f : Bool) (v : Val) (b : Nat) (k : Bool) :
    upd2 g a f v b k = if b = a ∧ k = f then v else g b k := rfl

/-- `y = _Take(x->f)` -/
theorem inv_take {vs two A st x y e0 e1 a f} (I : Inv vs two A st) (hx : A x = .own e0 e1)
    (ha : st.ρ x = .heap a) (hm : y ∈ vs) (hyx : y ≠ x) (hy : (A y).holds = false) :
    Inv vs two (upd (upd A x (setE e0 e1 f true)) y (.own false (!two)))
      ({ st with fld := upd2 st.fld a f .null }.setV y (st.fld a f)) := by
  obtain ⟨ω, hω⟩ := I.uniq
  have hxm := I.mem (own_holds hx)
  obtain ⟨hal, hf0, hf1⟩ := I.own x e0 e1 a hx ha
  have hxa : ω a = .var x := hω (.var x) a ⟨own_holds hx, ha⟩
  have hxy : x ≠ y := fun e => hyx e.symm
  refine ⟨?_, ?_, ?_, ?_, I.gone, I.fresh, ?_, ?_, ?_⟩
  · intro z hz
    have h1 : z ≠ x := fun e => hz (e ▸ hxm)
    have h2 : z ≠ y := fun e => hz (e ▸ hm)
    simp [upd, h1, h2, I.out z hz]
  · intro z hz
    by_cases h2 : z = y
    · subst h2; simp [upd] at hz
    by_cases h1 : z = x
    · subst h1; simp [upd, h2, ems_setE] at hz
    simp [upd, h1, h2] at hz; simp [upd, h2, I.nul z hz]
  · intro z d0 d1 b hz hb
    by_cases h2 : z = y
    · subst h2
      have hz' : Av.own false (!two) = Av.own d0 d1 := by rw [← hz]; simp [upd]
      cases hz'; simp [upd] at hb
      refine ⟨I.heap a f b hal hb, by simp, fun h => ?_⟩
      have h2 : two = false := by simpa using h
      simp [upd2_apply, I.one h2]
    by_cases h1 : z = x
    · subst h1; simp [upd, h2, ems_setE] at hz hb
      rw [ha] at hb; cases hb
      refine ⟨hal, ?_, ?_⟩ <;> cases f <;> simp_all [upd2_apply]
    simp [upd, h1, h2] at hz; simp [upd, h2] at hb
    have hba : b ≠ a := fun e => by subst e; rw [hω (.var z) b ⟨own_holds hz, hb⟩] at hxa; cases hxa; exact h1 rfl
    obtain ⟨k1, k2, k3⟩ := I.own z d0 d1 b hz hb
    simp [upd2_apply, hba, k1]; exact ⟨k2, k3⟩
  · intro a' g b ha' he
    simp only [setV_fld, upd2_apply] at he
    by_cases e : a' = a ∧ g = f
    · simp [e] at he
    · simp [e] at he; exact I.heap a' g b ha' he
  · intro h a'; simp only [setV_fld, upd2_apply]; split <;> simp [I.one h a']
  · refine ⟨fun b => if st.fld a f = .heap b then .var y else ω b, fun h b hh => ?_⟩
    have nf : st.fld a f = .heap b → ω b = .fld a f := fun e => hω (.fld a f) b ⟨hal, e⟩
    cases h with
    | var z =>
      simp only [HoldsB] at hh
      by_cases h2 : z = y
      · subst h2; simp [upd] at hh; simp [hh]
      by_cases h1 : z = x
      · subst h1; simp [upd, h2] at hh; rw [ha] at hh; cases hh.2
        have : st.fld a f ≠ .heap a := fun e => by rw [nf e] at hxa; cases hxa
        simp [this, hxa]
      simp [upd, h1, h2] at hh
      have k := hω (.var z) b ⟨hh.1, hh.2⟩
      have : st.fld a f ≠ .heap b := fun e => by rw [nf e] at k; cases k
      simp [this, k]
    | fld a' g =>
      simp only [HoldsB, setV_alive, setV_fld, upd2_apply] at hh
      by_cases e : a' = a ∧ g = f
      · simp [e] at hh
      · simp [e] at hh
        have k := hω (.fld a' g) b hh
        have : st.fld a f ≠ .heap b := fun e' => by
          rw [nf e'] at k; cases k; exact e ⟨rfl, rfl⟩
        simp [this, k]
    | gone =>
      have k := hω .gone b hh
      have : st.fld a f ≠ .heap b := fun e' => by rw [nf e'] at k; cases k
      simp [this, k]
  · intro b hb
    refine Reach.tr (st := st) (root := Root A st)
      (st' := { st with fld := upd2 st.fld a f .null }.setV y (st.fld a f)) (fun _ => True)
      (fun c hc _ => .root ?_) (fun a' g c ha' he _ => ⟨trivial, fun r => ?_⟩) (I.reach b hb) trivial
    · rcases hc with ⟨z, hz1, hz2⟩ | hg
      · refine Or.inl ?_
        have h2 : z ≠ y := fun e => by subst e; rw [hy] at hz1; cases hz1
        by_cases h1 : z = x
        · subst h1; exact ⟨z, by simp [upd, h2, ems_setE, Av.holds], by simp [upd, h2, hz2]⟩
        exact ⟨z, by simp [upd, h1, h2, hz1], by simp [upd, h2, hz2]⟩
      · exact Or.inr hg
    · by_cases e : a' = a ∧ g = f
      · obtain ⟨rfl, rfl⟩ := e
        exact .root (Or.inl ⟨y, by simp [upd, Av.holds], by simp [upd, he]⟩)
      · exact .step g r ha' (by simp [upd2_apply, e, he])

/-- `x->f = y` -/
theorem inv_put {vs two A st x y e0 e1 d0 d1 a f} (I : Inv vs two A st) (hx : A x = .own e0 e1)
    (hy : A y = .own d0 d1) (hxy : x ≠ y) (he : ems e0 e1 f = true) (hf : two = true ∨ f = false)
    (ha : st.ρ x = .heap a) :
    Inv vs two (upd (upd A x (setE e0 e1 f false)) y .dead) { st with fld := upd2 st.fld a f (st.ρ y) } := by
  obtain ⟨ω, hω⟩ := I.uniq
  have hxm := I.mem (own_holds hx)
  have hym := I.mem (own_holds hy)
  obtain ⟨hal, hf0, hf1⟩ := I.own x e0 e1 a hx ha
  have hnull : st.fld a f = .null := by cases f <;> simp_all [ems]
  have hxa : ω a = .var x := hω (.var x) a ⟨own_holds hx, ha⟩
  have hyx : y ≠ x := fun e => hxy e.symm
  have ny : ∀ b, st.ρ y = .heap b → ω b = .var y := fun b e => hω (.var y) b ⟨own_holds hy, e⟩
  refine ⟨?_, ?_, ?_, ?_, I.gone, I.fresh, ?_, ?_, ?_⟩
  · intro z hz
    have h1 : z ≠ x := fun e => hz (e ▸ hxm)
    have h2 : z ≠ y := fun e => hz (e ▸ hym)
    simp [upd, h1, h2, I.out z hz]
  · intro z hz
    by_cases h2 : z = y
    · subst h2; simp [upd] at hz
    by_cases h1 : z = x
    · subst h1; simp [upd, h2, ems_setE] at hz
    simp [upd, h1, h2] at hz; exact I.nul z hz
  · intro z c0 c1 b hz hb
    by_cases h2 : z = y
    · subst h2; simp [upd] at hz
    by_cases h1 : z = x
    · subst h1; simp [upd, h2, ems_setE] at hz
      rw [ha] at hb; cases hb
      refine ⟨hal, ?_, ?_⟩ <;> cases f <;> simp_all [upd2_apply]
    simp [upd, h1, h2] at hz
    have hba : b ≠ a := fun e => by subst e; rw [hω (.var z) b ⟨own_holds hz, hb⟩] at hxa; cases hxa; exact h1 rfl
    obtain ⟨k1, k2, k3⟩ := I.own z c0 c1 b hz hb
    simp [upd2_apply, hba, k1]; exact ⟨k2, k3⟩
  · intro a' g b ha' he'
    simp only [upd2_apply] at he'
    by_cases e : a' = a ∧ g = f
    · simp [e] at he'; exact (I.own y d0 d1 b hy he').1
    · simp [e] at he'; exact I.heap a' g b ha' he'
  · intro h a'
    have : f = false := by cases hf <;> simp_all
    subst this
    simp [upd2_apply, I.one h a']
  · refine ⟨fun b => if st.ρ y = .heap b then .fld a f else ω b, fun h b hh => ?_⟩
    cases h with
    | var z =>
      simp only [HoldsB] at hh
      by_cases h2 : z = y
      · subst h2; simp [upd, Av.holds] at hh
      by_cases h1 : z = x
      · subst h1; simp [upd, h2] at hh; rw [ha] at hh; cases hh.2
        have : st.ρ y ≠ .heap a := fun e => by rw [ny a e] at hxa; cases hxa; exact hyx rfl
        simp [this, hxa]
      simp [upd, h1, h2] at hh
      have k := hω (.var z) b ⟨hh.1, hh.2⟩
      have : st.ρ y ≠ .heap b := fun e => by rw [ny b e] at k; cases k; exact h2 rfl
      simp [this, k]
    | fld a' g =>
      simp only [HoldsB, upd2_apply] at hh
      by_cases e : a' = a ∧ g = f
      · obtain ⟨rfl, rfl⟩ := e; simp at hh; simp [hh.2]
      · simp [e] at hh
        have k := hω (.fld a' g) b hh
        have : st.ρ y ≠ .heap b := fun e' => by rw [ny b e'] at k; cases k
        simp [this, k]
    | gone =>
      have k := hω .gone b hh
      have : st.ρ y ≠ .heap b := fun e' => by rw [ny b e'] at k; cases k
      simp [this, k]
  · intro b hb
    have rx : Reach { st with fld := upd2 st.fld a f (st.ρ y) }
        (Root (upd (upd A x (setE e0 e1 f false)) y .dead) { st with fld := upd2 st.fld a f (st.ρ y) }) a :=
      .root (Or.inl ⟨x, by simp [upd, hxy, ems_setE, Av.holds], ha⟩)
    refine Reach.tr (st := st) (root := Root A st)
      (st' := { st with fld := upd2 st.fld a f (st.ρ y) }) (fun _ => True)
      (fun c hc _ => ?_) (fun a' g c ha' he' _ => ⟨trivial, fun r => ?_⟩) (I.reach b hb) trivial
    · rcases hc with ⟨z, hz1, hz2⟩ | hg
      · by_cases h2 : z = y
        · subst h2; exact .step f rx hal (by simp [upd2_apply, hz2])
        by_cases h1 : z = x
        · subst h1; exact .root (Or.inl ⟨z, by simp [upd, h2, ems_setE, Av.holds], hz2⟩)
        exact .root (Or.inl ⟨z, by simp [upd, h1, h2, hz1], hz2⟩)
      · exact .root (Or.inr hg)
    · by_cases e : a' = a ∧ g = f
      · obtain ⟨rfl, rfl⟩ := e; rw [hnull] at he'; cases he'
      · exact .step g r ha' (by simp [upd2_apply, e, he'])

theorem inv_null {vs two A st x} (I : Inv vs two A st) (h : st.ρ x = .null) :
    Inv vs two (upd A x .null) st := by
  have := inv_set (k := .null) (v := .null) I (Or.inr h) (by simp [Av.holds]) (fun _ => rfl) (fun _ => rfl)
  rwa [setV_same h] at this

theorem grd_some {α : Type} {b : Bool} {r : Option α} {x : α} (h : grd b r = some x) :
    b = true ∧ r = some x := by
  unfold grd at h; cases b <;> simp_all

/-! ## Joins -/

/-- `a` claims no more than `j`. -/
def Le : Av → Av → Prop
  | .null, _ => True
  | .own a b, .own c d => (c = true → a = true) ∧ (d = true → b = true)
  | .dead, .dead => True
  | _, _ => False

theorem joinAv_le {a b j : Av} (h : joinAv a b = some j) : Le a j ∧ Le b j := by
  cases a <;> cases b <;> simp [joinAv] at h <;> subst h <;> simp +contextual [Le]

theorem inv_le {vs two A J st} (I : Inv vs two A st) (hle : ∀ x, Le (A x) (J x)) (ho : OutV vs J) :
    Inv vs two J st := by
  have hh : ∀ x b, (J x).holds = true → st.ρ x = .heap b → (A x).holds = true := by
    intro x b hj hb
    have l := hle x
    cases hA : A x with
    | null => rw [I.nul x hA] at hb; cases hb
    | own => rfl
    | dead => rw [hA] at l; cases hJ : J x <;> rw [hJ] at l hj <;> simp [Le, Av.holds] at l hj
  have hh' : ∀ x, (A x).holds = true → (J x).holds = true := by
    intro x ha
    obtain ⟨e0, e1, hA⟩ := holds_iff.1 ha
    have l := hle x; rw [hA] at l
    cases hJ : J x <;> rw [hJ] at l <;> simp [Le, Av.holds] at l ⊢
  refine ⟨ho, ?_, ?_, I.heap, I.gone, I.fresh, I.one, ?_, ?_⟩
  · intro x hx
    have l := hle x; rw [hx] at l
    cases hA : A x <;> rw [hA] at l <;> simp [Le] at l
    exact I.nul x hA
  · intro x c d b hx hb
    have l := hle x; rw [hx] at l
    cases hA : A x with
    | null => rw [I.nul x hA] at hb; cases hb
    | own a b' =>
      rw [hA] at l; simp only [Le] at l
      obtain ⟨k1, k2, k3⟩ := I.own x a b' b hA hb
      exact ⟨k1, fun h => k2 (l.1 h), fun h => k3 (l.2 h)⟩
    | dead => rw [hA] at l; simp [Le] at l
  · obtain ⟨ω, hω⟩ := I.uniq
    refine ⟨ω, fun h b hb => hω h b ?_⟩
    cases h with
    | var x => exact ⟨hh x b hb.1 hb.2, hb.2⟩
    | fld a f => exact hb
    | gone => exact hb
  · intro b hb
    refine Reach.tr (st := st) (root := Root A st) (st' := st) (fun _ => True)
      (fun c hc _ => .root ?_) (fun a f c ha he _ => ⟨trivial, fun r => .step f r ha he⟩) (I.reach b hb) trivial
    rcases hc with ⟨y, hy1, hy2⟩ | hg
    · exact Or.inl ⟨y, hh' y hy1, hy2⟩
    · exact Or.inr hg

theorem join_le {vs A B J} (oa : OutV vs A) (ob : OutV vs B) (h : join vs A B = some J) :
    (∀ x, Le (A x) (J x)) ∧ (∀ x, Le (B x) (J x)) ∧ OutV vs J := by
  unfold join at h
  split at h
  · rename_i hall
    simp only [Option.some.injEq] at h; subst h
    rw [List.all_eq_true] at hall
    have key : ∀ x, ∃ j, joinAv (A x) (B x) = some j := by
      intro x
      by_cases hx : x ∈ vs
      · have := hall x hx; simp only [Option.isSome_iff_exists] at this; exact this
      · exact ⟨.null, by rw [oa x hx, ob x hx]; rfl⟩
    refine ⟨fun x => ?_, fun x => ?_, fun x hx => ?_⟩
    · obtain ⟨j, hj⟩ := key x; simp only [hj, Option.getD_some]; exact (joinAv_le hj).1
    · obtain ⟨j, hj⟩ := key x; simp only [hj, Option.getD_some]; exact (joinAv_le hj).2
    · simp only [oa x hx, ob x hx]; rfl
  · cases h

/-- The checker never gives a local outside `vs` a state. -/
theorem chk_out (vs : List Nat) (two : Bool) : ∀ (s : Stmt) (A B : AS), OutV vs A →
    chk vs two s A = some (some B) → OutV vs B := by
  have jo : ∀ {r1 r2 : Option AS} {B : AS}, (∀ C, r1 = some C → OutV vs C) → (∀ C, r2 = some C → OutV vs C) →
      joinR vs r1 r2 = some (some B) → OutV vs B := by
    intro r1 r2 B h1 h2 h
    cases r1 with
    | none => exact h2 B (Option.some.inj h)
    | some C1 =>
      cases r2 with
      | none => exact h1 B (Option.some.inj h)
      | some C2 =>
        simp only [joinR] at h
        cases hJ : join vs C1 C2 with
        | none => rw [hJ] at h; cases h
        | some J =>
          rw [hJ] at h; cases h
          exact (join_le (h1 _ rfl) (h2 _ rfl) hJ).2.2
  have up : ∀ {A : AS} {x k}, OutV vs A → (x ∉ vs → k = .null) → OutV vs (upd A x k) := by
    intro A x k oa hk y hy
    by_cases e : y = x
    · subst e; simp [upd, hk hy]
    · simp [upd, e, oa y hy]
  have mem : ∀ {A : AS} {x}, OutV vs A → (A x).holds = true → x ∈ vs := by
    intro A x oa h; refine Classical.byContradiction fun h' => ?_; rw [oa x h'] at h; cases h
  intro s
  induction s with
  | skip => intro A B oa h; simp [chk] at h; exact h ▸ oa
  | seq a b iha ihb =>
    intro A B oa h; simp only [chk] at h
    split at h
    · cases h
    · cases h
    · rename_i A' ha; exact ihb A' B (iha A A' oa ha) h
  | branch c a b iha ihb =>
    intro A B oa h; simp only [chk] at h
    split at h
    · rename_i r1 r2 h1 h2
      exact jo (fun C e => iha A C oa (e ▸ h1)) (fun C e => ihb A C oa (e ▸ h2)) h
    · cases h
  | alloc x ok =>
    intro A B oa h; simp only [chk] at h
    obtain ⟨hg, h⟩ := grd_some h; simp at h hg; subst h
    exact up oa (fun hx => by exfalso; simp_all)
  | free x =>
    intro A B oa h; simp only [chk] at h
    obtain ⟨hg, h⟩ := grd_some h; simp at h hg; subst h
    exact up oa (fun hx => by rw [oa x hx] at hg; cases hg)
  | move y x =>
    intro A B oa h; simp only [chk] at h; split at h
    · rename_i e0 e1 hx
      obtain ⟨hg, h⟩ := grd_some h; simp at h hg; subst h
      exact up (up oa fun hy => by exfalso; simp_all) fun hx' => by rw [oa x hx'] at hx; cases hx
    · cases h
  | letgo x =>
    intro A B oa h; simp only [chk] at h; split at h
    · simp at h; subst h; exact up oa fun _ => rfl
    · cases h
  | ifnull x a b iha ihb =>
    intro A B oa h; simp only [chk] at h; split at h
    · rename_i e0 e1 hx
      split at h
      · rename_i r1 r2 h1 h2
        exact jo (fun C e => iha _ C (up oa fun _ => rfl) (e ▸ h1)) (fun C e => ihb A C oa (e ▸ h2)) h
      · cases h
    · cases h
  | takeF y x f =>
    intro A B oa h; simp only [chk] at h; split at h
    · rename_i e0 e1 hx
      obtain ⟨hg, h⟩ := grd_some h; simp at h hg; subst h
      exact up (up oa fun hx' => by rw [oa x hx'] at hx; cases hx) fun hy => by exfalso; simp_all
    · cases h
  | putF x f y =>
    intro A B oa h; simp only [chk] at h; split at h
    · rename_i e0 e1 d0 d1 hx hy
      obtain ⟨_, h⟩ := grd_some h; simp at h; subst h
      exact up (up oa fun hx' => by rw [oa x hx'] at hx; cases hx) fun hy' => by rw [oa y hy'] at hy; cases hy
    · cases h
  | ifnullF x f a b iha ihb =>
    intro A B oa h; simp only [chk] at h; split at h
    · rename_i e0 e1 hx
      split at h
      · rename_i r1 r2 h1 h2
        exact jo (fun C e => iha _ C (up oa fun hx' => by rw [oa x hx'] at hx; cases hx) (e ▸ h1))
          (fun C e => ihb A C oa (e ▸ h2)) h
      · cases h
    · cases h
  | decl x body ih =>
    intro A B oa h; simp only [chk] at h
    obtain ⟨hg, h⟩ := grd_some h; simp at hg
    split at h
    · cases h
    · cases h
    · rename_i B' hb
      obtain ⟨_, h⟩ := grd_some h; simp at h; subst h
      exact up (ih _ B' (up oa fun _ => rfl) hb) fun hx => by exfalso; simp_all
  | loop k body ih =>
    intro A B oa h; simp only [chk] at h; split at h
    · cases h
    · simp at h; exact h ▸ oa
    · obtain ⟨_, h⟩ := grd_some h; simp at h; exact h ▸ oa
  | wh x body ih =>
    intro A B oa h; simp only [chk] at h; split at h
    · split at h
      · cases h
      · simp at h; subst h; exact up oa fun _ => rfl
      · obtain ⟨_, h⟩ := grd_some h; simp at h; subst h; exact up oa fun _ => rfl
    · cases h
  | ret r => intro A B oa h; simp only [chk] at h; obtain ⟨_, h⟩ := grd_some h; cases h

/-! ## The main induction -/

/-- What the checker's answer `r` promises about an outcome. -/
def Good (vs : List Nat) (two : Bool) (r : Option AS) : Out → Prop
  | .ok st => ∃ A, r = some A ∧ Inv vs two A st
  | .ret st v => Final st v
  | .ub => False
  | .trap => True
  | .outOfFuel => True

theorem good_then {vs two r1 r o} {k : St → Out} (g : Good vs two r1 o)
    (hk : ∀ A st, r1 = some A → Inv vs two A st → Good vs two r (k st)) : Good vs two r (o.then k) := by
  cases o with
  | ok st => obtain ⟨A, h, I⟩ := g; exact hk A st h I
  | ret st v => exact g
  | ub => exact g
  | trap => exact g
  | outOfFuel => exact g

theorem good_joinL {vs two r1 r2 r o} (g : Good vs two r1 o) (h : joinR vs r1 r2 = some r)
    (o1 : ∀ A, r1 = some A → OutV vs A) (o2 : ∀ B, r2 = some B → OutV vs B) : Good vs two r o := by
  cases o with
  | ok st =>
    obtain ⟨A, rfl, I⟩ := g
    cases r2 with
    | none => cases h; exact ⟨A, rfl, I⟩
    | some B =>
      simp only [joinR] at h
      cases hJ : join vs A B with
      | none => rw [hJ] at h; cases h
      | some J =>
        rw [hJ] at h; cases h
        have k := join_le (o1 A rfl) (o2 B rfl) hJ
        exact ⟨J, rfl, inv_le I k.1 k.2.2⟩
  | ret st v => exact g
  | ub => exact g
  | trap => exact g
  | outOfFuel => exact g

theorem good_joinR {vs two r1 r2 r o} (g : Good vs two r2 o) (h : joinR vs r1 r2 = some r)
    (o1 : ∀ A, r1 = some A → OutV vs A) (o2 : ∀ B, r2 = some B → OutV vs B) : Good vs two r o := by
  cases o with
  | ok st =>
    obtain ⟨B, rfl, I⟩ := g
    cases r1 with
    | none => cases h; exact ⟨B, rfl, I⟩
    | some A =>
      simp only [joinR] at h
      cases hJ : join vs A B with
      | none => rw [hJ] at h; cases h
      | some J =>
        rw [hJ] at h; cases h
        have k := join_le (o1 A rfl) (o2 B rfl) hJ
        exact ⟨J, rfl, inv_le I k.2.1 k.2.2⟩
  | ret st v => exact g
  | ub => exact g
  | trap => exact g
  | outOfFuel => exact g

theorem final_of {vs two A st} {v : Val} (I : Inv vs two A st)
    (h : ∀ z b, (A z).holds = true → st.ρ z = .heap b → v = .heap b) : Final st v := by
  intro b hb
  refine Reach.tr (st := st) (root := Root A st) (st' := st) (fun _ => True)
    (fun c hc _ => .root ?_) (fun a f c ha he _ => ⟨trivial, fun r => .step f r ha he⟩) (I.reach b hb) trivial
  rcases hc with ⟨z, hz1, hz2⟩ | hg
  · exact Or.inl (h z c hz1 hz2)
  · exact Or.inr hg

theorem eq_of_all {vs : List Nat} {A B : AS} (oa : OutV vs A) (ob : OutV vs B)
    (h : (vs.all fun x => B x == A x) = true) : B = A := by
  funext x
  by_cases hx : x ∈ vs
  · rw [List.all_eq_true] at h; simpa using h x hx
  · rw [oa x hx, ob x hx]

theorem exec_good (vs : List Nat) (two : Bool) : ∀ (n : Nat) (s : Stmt) (A : AS) (st : St) (r : Option AS),
    chk vs two s A = some r → Inv vs two A st → Good vs two r (exec n st s) := by
  intro n
  induction n with
  | zero => intro s A st r _ _; exact trivial
  | succ n ih =>
    intro s A st r hc I
    have ob : ∀ {s : Stmt} {A' : AS} {r'}, OutV vs A' → chk vs two s A' = some r' →
        ∀ B, r' = some B → OutV vs B := fun oa h B e => chk_out vs two _ _ B oa (e ▸ h)
    cases s with
    | skip => simp only [chk, Option.some.injEq] at hc; subst hc; exact ⟨A, rfl, I⟩
    | seq a b =>
      simp only [chk] at hc
      simp only [exec]
      cases ha : chk vs two a A with
      | none => rw [ha] at hc; cases hc
      | some ra =>
        rw [ha] at hc
        refine good_then (ih a A st ra ha I) fun A1 st1 h1 I1 => ?_
        subst h1; exact ih b A1 st1 r hc I1
    | branch c a b =>
      simp only [chk] at hc
      split at hc
      · rename_i r1 r2 h1 h2
        simp only [exec]
        split
        · exact good_joinL (ih a A st r1 h1 I) hc (ob I.out h1) (ob I.out h2)
        · exact good_joinR (ih b A st r2 h2 I) hc (ob I.out h1) (ob I.out h2)
      · cases hc
    | alloc x ok =>
      simp only [chk] at hc
      obtain ⟨hg, hc⟩ := grd_some hc; simp at hc hg; subst hc
      simp only [exec]
      cases ok
      · refine ⟨_, rfl, inv_set I (Or.inl (by simpa using hg.2)) (fun _ => rfl) (fun h => by cases h) ?_⟩
        exact fun h => absurd hg.1 h
      · exact ⟨_, rfl, inv_alloc I hg.1 (by simpa using hg.2)⟩
    | free x =>
      simp only [chk] at hc
      obtain ⟨hg, hc⟩ := grd_some hc; simp at hc hg; subst hc
      simp only [exec]
      split
      · rename_i hx
        refine ⟨_, rfl, ?_⟩
        have := inv_set (k := .dead) (v := .null) I (Or.inr hx) (by simp [Av.holds]) (by simp)
          (fun h => absurd (I.mem (own_holds hg)) h)
        rwa [setV_same hx] at this
      · rename_i b hx
        have hal := (I.own x true true b hg hx).1
        simp only [hal, ↓reduceIte]
        exact ⟨_, rfl, inv_free I hg hx⟩
    | move y x =>
      simp only [chk] at hc; split at hc
      · rename_i e0 e1 hx
        obtain ⟨hg, hc⟩ := grd_some hc; simp at hc hg; subst hc
        exact ⟨_, rfl, inv_move I hx hg.1.1 hg.1.2 (by simpa using hg.2)⟩
      · cases hc
    | letgo x =>
      simp only [chk] at hc; split at hc
      · rename_i e0 e1 hx
        simp at hc; subst hc
        simp only [exec]
        split
        · rename_i h0; exact ⟨_, rfl, inv_null I h0⟩
        · rename_i b hb; exact ⟨_, rfl, inv_letgo I hx hb⟩
      · cases hc
    | ifnull x a b =>
      simp only [chk] at hc; split at hc
      · rename_i e0 e1 hx
        split at hc
        · rename_i r1 r2 h1 h2
          have o1 : OutV vs (upd A x .null) := fun y hy => by
            by_cases e : y = x <;> simp [upd, e, I.out y hy]
          simp only [exec]
          split
          · rename_i h0
            exact good_joinL (ih a _ st r1 h1 (inv_null I h0)) hc (ob o1 h1) (ob I.out h2)
          · exact good_joinR (ih b A st r2 h2 I) hc (ob o1 h1) (ob I.out h2)
        · cases hc
      · cases hc
    | takeF y x f =>
      simp only [chk] at hc; split at hc
      · rename_i e0 e1 hx
        obtain ⟨hg, hc⟩ := grd_some hc; simp at hc hg; subst hc
        simp only [exec]
        split
        · exact trivial
        · rename_i a ha
          have hal := (I.own x e0 e1 a hx ha).1
          simp only [hal, ↓reduceIte]
          exact ⟨_, rfl, inv_take I hx ha hg.1.1.1 hg.1.1.2 (by simpa using hg.1.2)⟩
      · cases hc
    | putF x f y =>
      simp only [chk] at hc; split at hc
      · rename_i e0 e1 d0 d1 hx hy
        obtain ⟨hg, hc⟩ := grd_some hc; simp at hc hg; subst hc
        simp only [exec]
        split
        · exact trivial
        · rename_i a ha
          have hal := (I.own x e0 e1 a hx ha).1
          simp only [hal, ↓reduceIte]
          refine ⟨_, rfl, inv_put I hx hy hg.1.1 ?_ ?_ ha⟩
          · simpa using hg.1.2
          · cases two <;> cases f <;> simp_all
      · cases hc
    | ifnullF x f a b =>
      simp only [chk] at hc; split at hc
      · rename_i e0 e1 hx
        split at hc
        · rename_i r1 r2 h1 h2
          have o1 : OutV vs (upd A x (setE e0 e1 f true)) := fun y hy => by
            have : y ≠ x := fun e => hy (e ▸ I.mem (own_holds hx))
            simp [upd, this, I.out y hy]
          simp only [exec]
          split
          · exact trivial
          · rename_i c hcx
            have hal := (I.own x e0 e1 c hx hcx).1
            simp only [hal, ↓reduceIte]
            split
            · rename_i h0
              exact good_joinL (ih a _ st r1 h1 (inv_flag I hx hcx h0)) hc (ob o1 h1) (ob I.out h2)
            · exact good_joinR (ih b A st r2 h2 I) hc (ob o1 h1) (ob I.out h2)
        · cases hc
      · cases hc
    | decl x body =>
      simp only [chk] at hc
      obtain ⟨hg, hc⟩ := grd_some hc; simp at hg
      have hx : (A x).holds = false := by simpa using hg.2
      have I0 := inv_set (k := .null) (v := .null) I (Or.inl hx) (by simp [Av.holds]) (fun _ => rfl) (fun _ => rfl)
      simp only [exec]
      split at hc
      · cases hc
      · rename_i hb
        have := ih body _ _ none hb I0
        refine good_then this fun A1 st1 h1 _ => ?_
        cases h1
      · rename_i B hb
        obtain ⟨hg2, hc⟩ := grd_some hc; simp at hc; subst hc
        refine good_then (ih body _ _ _ hb I0) fun A1 st1 h1 I1 => ?_
        cases h1
        refine ⟨_, rfl, inv_set I1 (Or.inl (by simpa using hg2)) ?_ ?_ ?_⟩
        · intro h; rw [hx] at h; cases h
        · intro h; exact I.nul x h
        · intro h; exact absurd hg.1 h
    | loop k body =>
      cases k with
      | zero =>
        simp only [exec]
        simp only [chk] at hc
        split at hc
        · cases hc
        · cases hc; exact ⟨A, rfl, I⟩
        · obtain ⟨_, hc⟩ := grd_some hc; cases hc; exact ⟨A, rfl, I⟩
      | succ k =>
        have hc' : chk vs two (.loop k body) A = some r := by simp only [chk] at hc ⊢; exact hc
        simp only [chk] at hc
        simp only [exec]
        split at hc
        · cases hc
        · rename_i hb
          refine good_then (ih body A st none hb I) fun A1 st1 h1 _ => ?_
          cases h1
        · rename_i B hb
          obtain ⟨hg, _⟩ := grd_some hc
          refine good_then (ih body A st _ hb I) fun A1 st1 h1 I1 => ?_
          cases h1
          rw [eq_of_all I.out (chk_out vs two _ _ _ I.out hb) hg] at I1
          exact ih _ A st1 r hc' I1
    | wh x body =>
      have hc' := hc
      simp only [chk] at hc
      split at hc
      · rename_i e0 e1 hx
        simp only [exec]
        split
        · rename_i h0
          split at hc
          · cases hc
          · cases hc; exact ⟨_, rfl, inv_null I h0⟩
          · obtain ⟨_, hc⟩ := grd_some hc; cases hc; exact ⟨_, rfl, inv_null I h0⟩
        · split at hc
          · cases hc
          · rename_i hb
            refine good_then (ih body A st none hb I) fun A1 st1 h1 _ => ?_
            cases h1
          · rename_i B hb
            obtain ⟨hg, _⟩ := grd_some hc
            refine good_then (ih body A st _ hb I) fun A1 st1 h1 I1 => ?_
            cases h1
            rw [eq_of_all I.out (chk_out vs two _ _ _ I.out hb) hg] at I1
            exact ih _ A st1 r hc' I1
      · cases hc
    | ret r' =>
      simp only [chk] at hc
      obtain ⟨hg, hc⟩ := grd_some hc
      simp only [Bool.and_eq_true, List.all_eq_true] at hg
      simp only [exec]
      refine final_of I fun z b hz hb => ?_
      have hm := I.mem hz
      have := hg.1 z hm
      simp [hz] at this
      subst this; simp [hb]

theorem inv_init (vs : List Nat) (two : Bool) : Inv vs two A0 St.init := by
  refine ⟨fun _ _ => rfl, fun _ _ => rfl, ?_, ?_, ?_, ?_, fun _ _ => rfl, ⟨fun _ => .gone, ?_⟩, ?_⟩
  · intro _ _ _ _ h; cases h
  · intro _ _ _ h; cases h
  · intro _ h; cases h
  · intro _ h; cases h
  rotate_left
  · intro _ h; cases h
  intro h b hh
  cases h with
  | var x => cases hh.1
  | fld a f => cases hh.1
  | gone => cases hh

/-- **The leak theorem.** If the checker accepts a function body, then from an
empty start, for any fuel: no double free and no use of a freed block; and
whenever the body returns (or falls off its end), every block still allocated
is reachable through owning fields from the returned pointer or from a block
the program let go on purpose with `(void)_Take`. -/
theorem leak_sound (vs : List Nat) (two : Bool) (s : Stmt) (hc : check vs two s = true) (fuel : Nat) :
    (exec fuel St.init s).isUB = false ∧
    (∀ st v, exec fuel St.init s = .ret st v → Final st v) ∧
    (∀ st, exec fuel St.init s = .ok st → Final st .null) := by
  unfold check at hc
  split at hc
  · cases hc
  · rename_i h
    have g := exec_good vs two fuel s A0 St.init none h (inv_init vs two)
    refine ⟨?_, ?_, ?_⟩
    · revert g; cases exec fuel St.init s <;> simp [Good, Out.isUB]
    · intro st v e; rw [e] at g; exact g
    · intro st e; rw [e] at g; obtain ⟨_, h, _⟩ := g; cases h
  · rename_i A h
    have g := exec_good vs two fuel s A0 St.init _ h (inv_init vs two)
    refine ⟨?_, ?_, ?_⟩
    · revert g; cases exec fuel St.init s <;> simp [Good, Out.isUB]
    · intro st v e; rw [e] at g; exact g
    · intro st e; rw [e] at g; obtain ⟨A', h', I⟩ := g; cases h'
      rw [List.all_eq_true] at hc
      refine final_of I fun z b hz _ => ?_
      have := hc z (I.mem hz); simp [hz] at this

end SafeC.Leak
