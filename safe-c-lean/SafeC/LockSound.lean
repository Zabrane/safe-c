-- The lock theorem: a checked one-thread program never touches guarded data without its lock and never
-- unlocks a lock it does not hold, every call returns holding what its contract says, and `main` ends
-- holding no lock.
import SafeC.Lock
namespace SafeC.Lock

/-- One frame: `H` the locks this function's checker knows it holds, `F` the
locks its callers hold that it must not touch. A pointer local to guarded data
has its lock pinned for the whole call: a caller's, or a `_Requires` one. -/
structure Inv (P : Prog) (ls : List Nat) (fn : Fn) (H F held : Nat → Bool) (ρ : Nat → Option Ptr) : Prop where
  hold : ∀ l, held l = (H l || F l)
  disj : ∀ l, H l = true → F l = false
  req : ∀ l, fn.req.contains l = true → H l = true
  out : ∀ l, l ∉ ls → H l = false
  ptr : ∀ x g, ρ x = some (.cell g) → F (P.G g) = true ∨ fn.req.contains (P.G g) = true

def Good (P : Prog) (ls : List Nat) (fn : Fn) (F H : Nat → Bool) : Out → Prop
  | .ok held ρ => Inv P ls fn H F held ρ
  | .ub => False
  | _ => True

theorem grd_some {α : Type} {b : Bool} {r : Option α} {x : α} (h : grd b r = some x) :
    b = true ∧ r = some x := by
  unfold grd at h; cases b <;> simp_all

theorem eqOn_eq {ls : List Nat} {H K : Nat → Bool} (h : eqOn ls H K = true)
    (oh : ∀ l, l ∉ ls → H l = false) (ok : ∀ l, l ∉ ls → K l = false) : H = K := by
  funext l
  by_cases hl : l ∈ ls
  · unfold eqOn at h; rw [List.all_eq_true] at h; simpa using h l hl
  · rw [oh l hl, ok l hl]

theorem chk_out (P : Prog) (ls : List Nat) (fn : Fn) : ∀ (s : Stmt) (H H' : Nat → Bool),
    (∀ l, l ∉ ls → H l = false) → chk Rules.full P ls fn s H = some H' → ∀ l, l ∉ ls → H' l = false := by
  intro s
  induction s with
  | skip => intro H H' o h; cases h; exact o
  | seq a b iha ihb =>
    intro H H' o h; simp only [chk] at h
    cases ha : chk Rules.full P ls fn a H with
    | none => rw [ha] at h; cases h
    | some H1 => rw [ha] at h; exact ihb H1 H' (iha H H1 o ha) h
  | branch c a b iha ihb =>
    intro H H' o h; simp only [chk] at h
    split at h
    · rename_i H1 H2 h1 _
      obtain ⟨_, h⟩ := grd_some h; cases h; exact iha H _ o h1
    · cases h
  | loop k body ih =>
    intro H H' o h; simp only [chk] at h
    split at h
    · obtain ⟨_, h⟩ := grd_some h; cases h; exact o
    · cases h
  | lock l =>
    intro H H' o h; simp only [chk] at h; obtain ⟨hg, h⟩ := grd_some h; cases h
    intro l' hl'
    have : l' ≠ l := fun e => by subst e; simp at hg; exact hl' hg.1
    simp [upd, this, o l' hl']
  | unlock l =>
    intro H H' o h; simp only [chk] at h; obtain ⟨_, h⟩ := grd_some h; cases h
    intro l' hl'; by_cases e : l' = l <;> simp [upd, e, o l' hl']
  | acc g => intro H H' o h; simp only [chk] at h; obtain ⟨_, h⟩ := grd_some h; cases h; exact o
  | deref x => intro H H' o h; cases h; exact o
  | plain x => intro H H' o h; cases h; exact o
  | call f a dst =>
    intro H H' o h; simp only [chk] at h
    split at h
    · cases h
    · rename_i g _
      obtain ⟨hg, h⟩ := grd_some h; cases h
      simp only [Bool.and_eq_true, List.all_eq_true] at hg
      intro l hl
      have hm : l ∉ g.acq := fun hm => hl (by simpa using (hg.1.1.2 l hm).2)
      simp [after, o l hl, hm]

theorem exec_good (P : Prog) (ls : List Nat) (hP : P.fns.all (chkFn Rules.full P ls) = true) :
    ∀ (n : Nat) (s : Stmt) (fn : Fn) (H F : Nat → Bool) (held : Nat → Bool) (ρ : Nat → Option Ptr)
      (H' : Nat → Bool),
    chk Rules.full P ls fn s H = some H' → Inv P ls fn H F held ρ → Good P ls fn F H' (exec P n held ρ s) := by
  intro n
  induction n with
  | zero => intro _ _ _ _ _ _ _ _ _; exact trivial
  | succ n ih =>
    intro s fn H F held ρ H' hc I
    cases s with
    | skip => cases hc; exact I
    | seq a b =>
      simp only [chk] at hc
      cases ha : chk Rules.full P ls fn a H with
      | none => rw [ha] at hc; cases hc
      | some H1 =>
        rw [ha] at hc
        have g := ih a fn H F held ρ H1 ha I
        simp only [exec]
        revert g
        cases exec P n held ρ a with
        | ok h1 ρ1 => intro I1; exact ih b fn H1 F h1 ρ1 H' hc I1
        | ub => intro g; exact g
        | _ => intro _; exact trivial
    | branch c a b =>
      simp only [chk] at hc
      cases h1 : chk Rules.full P ls fn a H with
      | none => rw [h1] at hc; cases hc
      | some H1 =>
      cases h2 : chk Rules.full P ls fn b H with
      | none => rw [h1, h2] at hc; cases hc
      | some H2 =>
        rw [h1, h2] at hc
        simp only [Rules.full, ↓reduceIte] at hc
        obtain ⟨he, hc⟩ := grd_some hc; cases hc
        have e : H2 = H' := eqOn_eq (by
            unfold eqOn at he ⊢; rw [List.all_eq_true] at he ⊢; intro l hl; have := he l hl; simp at this ⊢
            exact this.symm) (chk_out P ls fn b H H2 I.out h2) (chk_out P ls fn a H H' I.out h1)
        subst e
        cases c
        · exact ih b fn H F held ρ _ h2 I
        · exact ih a fn H F held ρ _ h1 I
    | loop k body =>
      simp only [chk] at hc
      cases h1 : chk Rules.full P ls fn body H with
      | none => rw [h1] at hc; cases hc
      | some H1 =>
        rw [h1] at hc
        obtain ⟨he, hc⟩ := grd_some hc; cases hc
        have e : H1 = H := eqOn_eq he (chk_out P ls fn body H H1 I.out h1) I.out
        subst e
        cases k with
        | zero => exact I
        | succ k =>
          have hc' : chk Rules.full P ls fn (.loop k body) H1 = some H1 := by
            simp only [chk, h1]; simp [grd, he]
          have g := ih body fn H1 F held ρ H1 h1 I
          simp only [exec]
          revert g
          cases exec P n held ρ body with
          | ok h1' ρ1 => intro I1; exact ih _ fn H1 F h1' ρ1 H1 hc' I1
          | ub => intro g; exact g
          | _ => intro _; exact trivial
    | lock l =>
      simp only [chk] at hc; obtain ⟨hg, hc⟩ := grd_some hc; cases hc
      simp only [Bool.and_eq_true, Bool.not_eq_true'] at hg
      simp only [exec]
      split
      · exact trivial
      · rename_i hl
        have hF : F l = false := by have := I.hold l; simp_all
        refine ⟨fun l' => ?_, fun l' h' => ?_, fun l' h' => ?_, fun l' h' => ?_, I.ptr⟩
        · by_cases e : l' = l
          · subst e; simp [upd]
          · simp [upd, e, I.hold l']
        · by_cases e : l' = l
          · subst e; exact hF
          · simp [upd, e] at h'; exact I.disj l' h'
        · by_cases e : l' = l
          · subst e; simp [upd]
          · simp [upd, e, I.req l' h']
        · have : l' ≠ l := fun e => by subst e; exact h' (by simpa using hg.1)
          simp [upd, this, I.out l' h']
    | unlock l =>
      simp only [chk] at hc; obtain ⟨hg, hc⟩ := grd_some hc; cases hc
      simp only [Rules.full, Bool.not_true, Bool.false_or, Bool.and_eq_true, Bool.not_eq_true'] at hg
      simp only [exec]
      have hh : held l = true := by rw [I.hold l, hg.1]; rfl
      simp only [hh, ↓reduceIte]
      refine ⟨fun l' => ?_, fun l' h' => ?_, fun l' h' => ?_, fun l' h' => ?_, I.ptr⟩
      · by_cases e : l' = l
        · subst e; simp [upd, I.disj l' hg.1]
        · simp [upd, e, I.hold l']
      · by_cases e : l' = l
        · subst e; simp [upd] at h'
        · simp [upd, e] at h'; exact I.disj l' h'
      · by_cases e : l' = l
        · subst e; rw [hg.2] at h'; cases h'
        · simp [upd, e, I.req l' h']
      · by_cases e : l' = l <;> simp [upd, e, I.out l' h']
    | acc g =>
      simp only [chk] at hc; obtain ⟨hg, hc⟩ := grd_some hc; cases hc
      simp only [exec]
      have : held (P.G g) = true := by rw [I.hold, hg]; rfl
      simp only [this, ↓reduceIte]; exact I
    | deref x =>
      cases hc
      simp only [exec]
      split
      · exact trivial
      · exact I
      · rename_i g hx
        have : held (P.G g) = true := by
          rw [I.hold]
          rcases I.ptr x g hx with h | h
          · simp [h]
          · simp [I.req _ h]
        simp only [this, ↓reduceIte]; exact I
    | plain x =>
      cases hc
      refine ⟨I.hold, I.disj, I.req, I.out, fun y g h => ?_⟩
      by_cases e : y = x
      · subst e; simp [upd] at h
      · simp [upd, e] at h; exact I.ptr y g h
    | call f a dst =>
      simp only [chk] at hc
      split at hc
      · cases hc
      · rename_i g hf
        obtain ⟨hg, hc⟩ := grd_some hc; cases hc
        simp only [Rules.full, Bool.not_true, Bool.false_or, Bool.and_eq_true, List.all_eq_true,
          List.mem_append] at hg
        obtain ⟨⟨⟨hrr, hacq⟩, hrel⟩, harg⟩ := hg
        have hcg : chkFn Rules.full P ls g = true := by
          rw [List.all_eq_true] at hP; exact hP g (List.mem_of_getElem? hf)
        simp only [chkFn, Bool.and_eq_true] at hcg
        obtain ⟨hwf, hbody⟩ := hcg
        split at hbody
        · rename_i Hb hb
          simp only [Rules.full, Bool.not_true, Bool.false_or] at hbody
          simp only [Fn.wf, Bool.and_eq_true, List.all_eq_true, List.mem_append] at hwf
          obtain ⟨⟨hin, hrq⟩, haq⟩ := hwf
          -- The callee's frame: what the caller holds outside the contract is pinned.
          let F' : Nat → Bool := fun l => held l && !g.start l
          have hst : ∀ l, g.start l = true → H l = true := by
            intro l h; simp only [Fn.start, Bool.or_eq_true] at h
            rcases h with h | h
            · exact hrr l (Or.inl (by simpa using h))
            · exact hrr l (Or.inr (by simpa using h))
          have I0 : Inv P ls g g.start F' held (fun i => if i = 0 then argV ρ a else none) := by
            refine ⟨fun l => ?_, fun l h => ?_, fun l h => ?_, fun l h => ?_, fun x gg h => ?_⟩
            · cases hs : g.start l
              · simp [F', hs]
              · simp [F', hs, I.hold l, hst l hs]
            · simp [F', h]
            · simp only [Fn.start, h, Bool.true_or]
            · cases hs : g.start l
              · rfl
              · simp only [Fn.start, Bool.or_eq_true] at hs
                exact absurd (by simpa using hin l (by rcases hs with h' | h' <;> simp_all)) h
            · by_cases e : x = 0
              · subst e; simp only [↓reduceIte] at h
                cases a with
                | none => cases h
                | addr gl =>
                  simp only [argV, Option.some.injEq, Ptr.cell.injEq] at h; subst h
                  simp only [argOk, Bool.and_eq_true] at harg
                  cases hq : g.req.contains (P.G gl)
                  · refine Or.inl ?_
                    have r2 : g.rel.contains (P.G gl) = false := by simpa using harg.1.2
                    simp only [F', Fn.start, hq, r2, Bool.or_false, Bool.not_false, Bool.and_true]
                    rw [I.hold, harg.1.1]; rfl
                  · exact Or.inr rfl
                | var y =>
                  simp only [argV] at h
                  have hpin := I.ptr y gg h
                  cases hq : g.req.contains (P.G gg)
                  · refine Or.inl ?_
                    have hrl : g.rel.contains (P.G gg) = false := by
                      rcases hpin with hp | hp
                      · cases e2 : g.rel.contains (P.G gg)
                        · rfl
                        · have := I.disj _ (hrr _ (Or.inr (by simpa using e2))); rw [hp] at this; cases this
                      · cases e2 : g.rel.contains (P.G gg)
                        · rfl
                        · have := hrel _ (by simpa using e2); rw [hp] at this; cases this
                    have hh : held (P.G gg) = true := by
                      rw [I.hold]; rcases hpin with hp | hp
                      · simp [hp]
                      · simp [I.req _ hp]
                    simp only [F', Fn.start, hq, hrl, Bool.or_false, Bool.not_false, Bool.and_true]
                    exact hh
                  · exact Or.inr rfl
              · simp [e] at h
          have gb := ih g.body g g.start F' held _ Hb hb I0
          simp only [exec, hf]
          revert gb
          cases exec P n held (fun i => if i = 0 then argV ρ a else none) g.body with
          | ok h1 ρ1 =>
            intro I1
            have hfin : Hb = g.finish := eqOn_eq hbody I1.out (by
              intro l hl; simp only [Fn.finish, Bool.or_eq_false_iff]
              constructor
              · cases e : g.req.contains l
                · rfl
                · exact absurd (by simpa using hin l (by simp_all)) hl
              · cases e : g.acq.contains l
                · rfl
                · exact absurd (by simpa using hin l (by simp_all)) hl)
            subst hfin
            -- Per lock, the call's effect is the contract's.
            have key : ∀ l, h1 l = (after g H l || F l) ∧ (after g H l = true → F l = false) := by
              intro l
              have e1 := I1.hold l
              have d1 := I1.disj l
              have hh := I.hold l
              simp only [Fn.finish, F', Fn.start] at e1 d1
              have c1 : H l = true → F l = false := I.disj l
              have c2 : g.req.contains l = true → H l = true := fun h => hrr l (Or.inl (by simpa using h))
              have c3 : g.rel.contains l = true → H l = true := fun h => hrr l (Or.inr (by simpa using h))
              have c4 : g.acq.contains l = true → H l = false := fun h => by
                have := (hacq l (by simpa using h)); simp at this; exact this.1
              have c5 : g.req.contains l = true → g.rel.contains l = false := fun h => by
                have := hrq l (by simpa using h); simpa using this
              have c6 : g.acq.contains l = true → g.req.contains l = false ∧ g.rel.contains l = false :=
                fun h => by have := haq l (by simpa using h); simpa using this
              rw [hh] at e1 d1
              simp only [after]
              revert e1 d1 c1 c2 c3 c4 c5 c6
              cases H l <;> cases F l <;> cases g.req.contains l <;> cases g.rel.contains l <;>
                cases g.acq.contains l <;> cases h1 l <;> simp
            refine ⟨fun l => (key l).1, fun l h => (key l).2 h, fun l h => ?_, fun l h => ?_, fun x gg h => ?_⟩
            · have h' := I.req l h
              have : g.rel.contains l = false := by
                cases e : g.rel.contains l
                · rfl
                · have := hrel l (by simpa using e); rw [h] at this; cases this
              simp only [after, h', this, Bool.not_false, Bool.and_true, Bool.true_or]
            · have hq : g.acq.contains l = false := by
                cases e : g.acq.contains l
                · rfl
                · have := hacq l (by simpa using e); simp at this; exact absurd this.2 h
              simp only [after, I.out l h, hq, Bool.false_and, Bool.or_false]
            · cases hr : g.retBor
              · simp only [hr] at h; exact I.ptr x gg h
              · simp only [hr, ↓reduceIte] at h
                by_cases e : x = dst
                · subst e; simp only [upd, ↓reduceIte] at h
                  cases a with
                  | none => cases h
                  | addr gl => simp [argOk, hr] at harg
                  | var y => exact I.ptr y gg h
                · simp only [upd, e, ↓reduceIte] at h; exact I.ptr x gg h
          | ub => intro g; exact g
          | _ => intro _; exact trivial
        · cases hbody

/-- **The lock theorem.** If every function passes the lock checker and `main`
takes no locks, then for any fuel the run of `main` never touches guarded data
without its lock and never unlocks a lock it does not hold, and if `main`
returns it holds no lock. (Each call in between returns holding exactly its
contract's locks: that is the `call` case of `exec_good`.) -/
theorem lock_sound (P : Prog) (ls : List Nat) (hc : check Rules.full P ls = true) (fuel : Nat) :
    (run P fuel).isUB = false ∧ ∀ held ρ, run P fuel = .ok held ρ → ∀ l, held l = false := by
  unfold check at hc
  simp only [Bool.and_eq_true] at hc
  obtain ⟨hP, hm⟩ := hc
  unfold run
  split at hm
  · rename_i m h0
    simp only [Bool.and_eq_true, List.isEmpty_iff] at hm
    obtain ⟨⟨hr, ha⟩, hl⟩ := hm
    have hcm : chkFn Rules.full P ls m = true := by
      rw [List.all_eq_true] at hP; exact hP m (List.mem_of_getElem? h0)
    simp only [chkFn, Bool.and_eq_true] at hcm
    obtain ⟨_, hb⟩ := hcm
    split at hb
    · rename_i Hb hbody
      simp only [Rules.full, Bool.not_true, Bool.false_or] at hb
      have I0 : Inv P ls m m.start (fun _ => false) (fun _ => false) (fun _ => none) :=
        ⟨fun l => by simp [Fn.start, hr, hl], fun _ _ => rfl, fun l h => by simp [hr] at h,
         fun l _ => by simp [Fn.start, hr, hl], fun _ _ h => by cases h⟩
      have g := exec_good P ls hP fuel m.body m m.start _ _ _ Hb hbody I0
      revert g
      cases exec P fuel (fun _ => false) (fun _ => none) m.body with
      | ok held ρ =>
        intro I1
        refine ⟨rfl, fun held' ρ' e l => ?_⟩
        cases e
        have hfin : Hb = m.finish := eqOn_eq hb I1.out (fun l _ => by simp [Fn.finish, hr, ha])
        rw [I1.hold, hfin]; simp [Fn.finish, hr, ha]
      | ub => intro g; exact g.elim
      | _ => intro _; exact ⟨rfl, fun _ _ e => by cases e⟩
    · cases hb
  · cases hm

#print axioms lock_sound

end SafeC.Lock
