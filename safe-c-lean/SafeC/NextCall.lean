-- A pointer a library returns until the next call (`getenv`, `strerror`) ends at that call (rules.md
-- section 5): the library may free its storage at its next call, so a later call ends every such pointer.
namespace SafeC.NextCall

def upd {α : Type} (f : Nat → α) (x : Nat) (v : α) : Nat → α := fun y => if y = x then v else f y

structure St where
  ρ : Nat → Option Nat
  alive : Nat → Bool
  next : Nat
  /-- The library's storage now, if any. -/
  buf : Option Nat

def St.init : St := ⟨fun _ => none, fun _ => false, 0, none⟩

inductive Stmt where
  | skip
  | seq (a b : Stmt)
  | branch (c : Bool) (a b : Stmt)
  /-- `x = getenv(...)`: the library frees its old storage and returns new storage. -/
  | lib (x : Nat)
  /-- Any other call that may call the library: its storage may be freed. -/
  | call
  /-- `x = malloc(...)`, an owner no call frees. -/
  | own (x : Nat)
  /-- `y = x` -/
  | copy (y x : Nat)
  /-- `strlen(x)`: a read through `x` by a call that takes it and does not call the library. -/
  | use (x : Nat)

/-- `ub`: a read of freed storage. -/
inductive Out where
  | ok (st : St)
  | trap
  | ub
  | outOfFuel

def Out.then (o : Out) (f : St → Out) : Out := match o with | .ok st => f st | o => o
def Out.isUB : Out → Bool | .ub => true | _ => false

def St.drop (st : St) : St :=
  match st.buf with
  | none => st
  | some b => { st with alive := upd st.alive b false, buf := none }

def St.grow (st : St) : St := { st with alive := upd st.alive st.next true, next := st.next + 1 }

def exec : Nat → St → Stmt → Out
  | 0, _, _ => .outOfFuel
  | f + 1, st, s =>
    match s with
    | .skip => .ok st
    | .seq a b => (exec f st a).then fun st' => exec f st' b
    | .branch c a b => if c then exec f st a else exec f st b
    | .lib x =>
      let st1 := st.drop
      .ok { st1.grow with ρ := upd st1.ρ x (some st1.next), buf := some st1.next }
    | .call => .ok st.drop
    | .own x => .ok { st.grow with ρ := upd st.ρ x (some st.next) }
    | .copy y x => .ok { st with ρ := upd st.ρ y (st.ρ x) }
    | .use x =>
      match st.ρ x with
      | none => .trap
      | some b => if st.alive b then .ok st else .ub

/-! ## Checker -/

/-- `tmp`: the library's storage as of the last call. -/
inductive K | dead | tmp | heap deriving DecidableEq, Repr

abbrev AS := Nat → K

structure Rules where
  /-- A call ends every pointer into the library's storage. -/
  callEnds : Bool

def Rules.full : Rules := ⟨true⟩

def ends (R : Rules) (A : AS) : AS := fun x => if R.callEnds && A x == .tmp then .dead else A x

def joinK (k l : K) : K := if k = l then k else .dead

def chk (R : Rules) : Stmt → AS → Option AS
  | .skip, A => some A
  | .seq a b, A => (chk R a A).bind (chk R b)
  | .branch _ a b, A =>
    match chk R a A, chk R b A with
    | some A1, some A2 => some fun x => joinK (A1 x) (A2 x)
    | _, _ => none
  | .lib x, A => some (upd (ends R A) x .tmp)
  | .call, A => some (ends R A)
  | .own x, A => some (upd A x .heap)
  | .copy y x, A => if A x = .dead then none else some (upd A y (A x))
  | .use x, A => if A x = .dead then none else some A

/-! ## Soundness -/

structure Inv (A : AS) (st : St) : Prop where
  tmp : ∀ x, A x = .tmp → st.ρ x = st.buf ∧ ∃ b, st.buf = some b ∧ st.alive b = true
  heap : ∀ x, A x = .heap → ∃ b, st.ρ x = some b ∧ st.alive b = true ∧ st.buf ≠ some b
  buf : ∀ b, st.buf = some b → b < st.next
  fresh : ∀ b, st.alive b = true → b < st.next

def Good (B : AS) : Out → Prop
  | .ok st => Inv B st
  | .ub => False
  | _ => True

theorem ends_tmp (A : AS) (x : Nat) : ends Rules.full A x ≠ .tmp := by
  unfold ends; cases h : A x <;> simp [Rules.full]

theorem ends_heap {A : AS} {x : Nat} (h : ends Rules.full A x = .heap) : A x = .heap := by
  unfold ends at h; cases e : A x <;> simp_all [Rules.full]

theorem drop_ρ (st : St) : st.drop.ρ = st.ρ := by unfold St.drop; split <;> rfl
theorem drop_next (st : St) : st.drop.next = st.next := by unfold St.drop; split <;> rfl
theorem drop_buf (st : St) : st.drop.buf = none := by unfold St.drop; split <;> simp_all
theorem drop_alive (st : St) (b : Nat) : st.drop.alive b = true ↔ st.alive b = true ∧ st.buf ≠ some b := by
  unfold St.drop; split
  · rename_i h; simp [h]
  · rename_i c h; simp only [upd, h]; by_cases e : b = c
    · subst e; simp
    · simp [e, Ne.symm e]

theorem inv_drop {A st} (I : Inv A st) : Inv (ends Rules.full A) st.drop := by
  refine ⟨fun x h => absurd h (ends_tmp A x), fun x h => ?_, fun b h => (by rw [drop_buf] at h; cases h),
    fun b h => ?_⟩
  · obtain ⟨b, h1, h2, h3⟩ := I.heap x (ends_heap h)
    exact ⟨b, by rw [drop_ρ, h1], (drop_alive st b).2 ⟨h2, h3⟩, by rw [drop_buf]; simp⟩
  · rw [drop_next]; exact I.fresh b ((drop_alive st b).1 h).1

theorem exec_good : ∀ (fuel : Nat) (s : Stmt) (A B : AS) (st : St),
    chk Rules.full s A = some B → Inv A st → Good B (exec fuel st s) := by
  intro fuel
  induction fuel with
  | zero => intro _ _ _ _ _ _; exact trivial
  | succ f ih =>
    intro s A B st hc I
    cases s with
    | skip => cases hc; exact I
    | seq a b =>
      simp only [chk] at hc
      cases h1 : chk Rules.full a A with
      | none => rw [h1] at hc; cases hc
      | some A1 =>
        rw [h1] at hc
        have ga := ih a A A1 st h1 I
        simp only [exec]
        revert ga
        cases exec f st a with
        | ok st1 => intro I1; exact ih b A1 B st1 hc I1
        | ub => intro g; exact g
        | trap => intro _; exact trivial
        | outOfFuel => intro _; exact trivial
    | branch c a b =>
      simp only [chk] at hc
      cases h1 : chk Rules.full a A with
      | none => rw [h1] at hc; cases hc
      | some A1 =>
        cases h2 : chk Rules.full b A with
        | none => rw [h1, h2] at hc; cases hc
        | some A2 =>
          rw [h1, h2] at hc; cases hc
          have up : ∀ {A' : AS} {st'}, Inv A' st' → (∀ x, A' x = A1 x ∨ A' x = A2 x) →
              Inv (fun x => joinK (A1 x) (A2 x)) st' := by
            intro A' st' I' hA
            refine ⟨fun x h => ?_, fun x h => ?_, I'.buf, I'.fresh⟩
            · simp only [joinK] at h; split at h
              · apply I'.tmp x; rcases hA x with h' | h' <;> rw [h'] <;> simp_all
              · cases h
            · simp only [joinK] at h; split at h
              · apply I'.heap x; rcases hA x with h' | h' <;> rw [h'] <;> simp_all
              · cases h
          have ga := ih a A A1 st h1 I
          have gb := ih b A A2 st h2 I
          cases c
          · show Good _ (exec f st b)
            revert gb; cases exec f st b with
            | ok st1 => intro I1; exact up I1 fun x => Or.inr rfl
            | ub => intro g; exact g
            | _ => intro _; exact trivial
          · show Good _ (exec f st a)
            revert ga; cases exec f st a with
            | ok st1 => intro I1; exact up I1 fun x => Or.inl rfl
            | ub => intro g; exact g
            | _ => intro _; exact trivial
    | lib x =>
      cases hc
      have I1 := inv_drop I
      refine ⟨fun y h => ?_, fun y h => ?_, fun b h => ?_, fun b h => ?_⟩
      · by_cases e : y = x
        · subst e; simp [St.grow, upd]
        · simp only [upd, e, ↓reduceIte] at h; exact absurd h (ends_tmp A y)
      · by_cases e : y = x
        · subst e; simp [upd] at h
        · simp only [upd, e, ↓reduceIte] at h
          obtain ⟨b, h1, h2, _⟩ := I1.heap y h
          have hb := Nat.ne_of_lt (I1.fresh b h2)
          refine ⟨b, by simp [upd, e, h1], by simp [St.grow, upd, hb, h2], by simp [Ne.symm hb]⟩
      · simp at h; subst h; simp [St.grow]
      · simp only [St.grow, upd] at h ⊢; split at h
        · omega
        · have := I1.fresh b h; omega
    | call => cases hc; exact inv_drop I
    | own x =>
      cases hc
      refine ⟨fun y h => ?_, fun y h => ?_, fun b h => ?_, fun b h => ?_⟩
      · by_cases e : y = x
        · subst e; simp [upd] at h
        · simp only [upd, e, ↓reduceIte] at h; exact ⟨by simp [St.grow, upd, e, (I.tmp y h).1],
            by obtain ⟨b, hb, ha⟩ := (I.tmp y h).2
               exact ⟨b, hb, by simp [St.grow, upd, Nat.ne_of_lt (I.buf b hb), ha]⟩⟩
      · by_cases e : y = x
        · subst e; refine ⟨st.next, by simp [upd], by simp [St.grow, upd], fun h' => ?_⟩
          have := I.buf _ h'; simp at this
        · simp only [upd, e, ↓reduceIte] at h
          obtain ⟨b, h1, h2, h3⟩ := I.heap y h
          exact ⟨b, by simp [upd, e, h1], by simp [St.grow, upd, h2], h3⟩
      · have := I.buf b h; simp [St.grow]; omega
      · simp only [St.grow, upd] at h ⊢; split at h
        · omega
        · have := I.fresh b h; omega
    | copy y x =>
      simp only [chk] at hc
      split at hc
      · cases hc
      · rename_i hx; cases hc
        refine ⟨fun z h => ?_, fun z h => ?_, I.buf, I.fresh⟩
        · by_cases e : z = y
          · subst e; simp [upd] at h ⊢; exact ⟨(I.tmp x h).1, (I.tmp x h).2⟩
          · simp only [upd, e, ↓reduceIte] at h ⊢; exact I.tmp z h
        · by_cases e : z = y
          · subst e; simp [upd] at h ⊢; exact I.heap x h
          · simp only [upd, e, ↓reduceIte] at h ⊢; exact I.heap z h
    | use x =>
      simp only [chk] at hc
      split at hc
      · cases hc
      · rename_i hx; cases hc
        simp only [exec]
        cases hk : A x with
        | dead => exact absurd hk hx
        | tmp =>
          obtain ⟨h1, b, hb, ha⟩ := I.tmp x hk
          rw [h1, hb]; simp only [ha, ↓reduceIte]; exact I
        | heap =>
          obtain ⟨b, h1, h2, _⟩ := I.heap x hk
          rw [h1]; simp only [h2, ↓reduceIte]; exact I

/-- **No read of freed library storage.** -/
theorem nextcall_sound (s : Stmt) (A : AS) (hc : chk Rules.full s (fun _ => .dead) = some A) (fuel : Nat) :
    (exec fuel St.init s).isUB = false := by
  have g := exec_good fuel s _ A St.init hc
    ⟨fun _ h => (by cases h), fun _ h => (by cases h), fun _ h => (by cases h), fun _ h => (by cases h)⟩
  revert g; cases exec fuel St.init s <;> simp [Good, Out.isUB]

/-! ## Examples -/

def run (s : Stmt) : Out := exec 50 St.init s

/-- `h = getenv("HOME"); strlen(h); p = h; strlen(p); o = malloc(...); puts("x"); *o; h = getenv("PATH"); strlen(h);` -/
def ok1 : Stmt :=
  .seq (.lib 0) (.seq (.use 0) (.seq (.copy 1 0) (.seq (.use 1) (.seq (.own 2) (.seq .call
    (.seq (.use 2) (.seq (.lib 0) (.use 0))))))))
theorem ok1_accepted : (chk Rules.full ok1 fun _ => .dead).isSome = true := by decide
theorem ok1_sound (fuel : Nat) : (exec fuel St.init ok1).isUB = false := by
  obtain ⟨A, h⟩ := Option.isSome_iff_exists.1 ok1_accepted
  exact nextcall_sound ok1 A h fuel

/-- `h = getenv("HOME"); p = getenv("PATH"); strlen(h);` -/
def stale : Stmt := .seq (.lib 0) (.seq (.lib 1) (.use 0))
theorem need_callEnds : (chk Rules.full stale fun _ => .dead) = none ∧
    (chk ⟨false⟩ stale fun _ => .dead).isSome = true ∧ (run stale).isUB = true := by decide

#print axioms nextcall_sound

end SafeC.NextCall
