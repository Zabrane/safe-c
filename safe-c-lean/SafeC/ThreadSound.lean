-- Soundness of the thread rules: a program every body of which passes the
-- checker under `Rules.full` never reaches UB, under any schedule.
import SafeC.Thread

namespace SafeC.Thr

/-! ## The invariant

Every thread agrees with some abstract state its remaining code checks from.
Agreement: the thread holds exactly the locks the abstract state says; its
owners are null or point at live blocks that belong to it; and every borrow
it may still use (in a local, or in the block one of its boxes owns) is null,
points at the block one of its owners owns now, at a cell guarded by a lock
it holds, at an `_Atomic` or `const` global, or at its own copy of a
`_Thread_local`. No two owners anywhere point at the same block. Plain
globals never appear: S5 keeps every thread from naming one. -/

def tys (P : List Fn) (st : St) (t : Nat) : List Ty := ((P[st.fn t]?).map Fn.tys).getD []

def valid (G : List GK) (D : List Ty) (st : St) (t : Nat) (L : List Loan) (v : Val) : Prop :=
  v = .null ∨ (∃ b y, v = .ptr b ∧ Loan.own y ∈ L ∧ D[y]? = some .own ∧ st.loc t y = .ptr b) ∨
  (∃ g l, v = .gref g ∧ kindOf G g = .guarded l ∧ Loan.guard l ∈ L ∧ st.holder l = some t) ∨
  (∃ g, v = .gref g ∧ kindOf G g = .atomic ∧ Loan.atom ∈ L) ∨
  (∃ g, v = .gref g ∧ kindOf G g = .const ∧ Loan.ro ∈ L) ∨
  (∃ g, v = .tref g t ∧ Loan.tls ∈ L)

def isOwn (D : List Ty) (x : Nat) : Prop := isOwnTy D[x]? = true

structure Agree (G : List GK) (D : List Ty) (st : St) (t : Nat) (A : Abs) : Prop where
  held : ∀ l, st.holder l = some t ↔ l ∈ A.held
  own : ∀ x, isOwn D x →
    st.loc t x = .null ∨ ∃ b, st.loc t x = .ptr b ∧ st.alive b = true ∧ st.owner b = t
  cell : ∀ x b L, D[x]? = some .box → st.loc t x = .ptr b → A.v x = some L →
    valid G D st t L (st.cont b)
  bor : ∀ p L, D[p]? = some .bor → A.v p = some L → valid G D st t L (st.loc t p)

structure Inv (G : List GK) (P : List Fn) (st : St) : Prop where
  thr : ∀ t, t < st.n → ∃ A, chkList Rules.full G P (tys P st t) A (st.code t) = true ∧
    Agree G (tys P st t) st t A
  holder : ∀ l t, st.holder l = some t → t < st.n
  fresh : ∀ b, st.next ≤ b → st.alive b = false
  uniq : ∀ t1 t2 x1 x2 b, t1 < st.n → t2 < st.n → isOwn (tys P st t1) x1 →
    isOwn (tys P st t2) x2 → st.loc t1 x1 = .ptr b → st.loc t2 x2 = .ptr b → t1 = t2 ∧ x1 = x2

/-! ## Lemmas -/

theorem isOwn_of_own {D : List Ty} {x : Nat} (h : D[x]? = some .own) : isOwn D x := by
  simp [isOwn, h, isOwnTy]

theorem isOwn_of_box {D : List Ty} {x : Nat} (h : D[x]? = some .box) : isOwn D x := by
  simp [isOwn, h, isOwnTy]

theorem not_isOwn_of_bor {D : List Ty} {x : Nat} (h : D[x]? = some .bor) : ¬ isOwn D x := by
  simp [isOwn, h, isOwnTy]

theorem not_isOwn_of_hnd {D : List Ty} {x : Nat} (h : D[x]? = some .hnd) : ¬ isOwn D x := by
  simp [isOwn, h, isOwnTy]

theorem valid_mono {G : List GK} {D : List Ty} {st st' : St} {t : Nat} {L : List Loan} {v : Val}
    (h1 : ∀ y, Loan.own y ∈ L → D[y]? = some .own → st'.loc t y = st.loc t y)
    (h2 : ∀ l, Loan.guard l ∈ L → st.holder l = some t → st'.holder l = some t)
    (hv : valid G D st t L v) : valid G D st' t L v := by
  rcases hv with h | ⟨b, y, rfl, hy, hD, hl⟩ | ⟨g, l, rfl, hk, hg, hh⟩ | h | h | h
  · exact Or.inl h
  · exact Or.inr (Or.inl ⟨b, y, rfl, hy, hD, (h1 y hy hD).trans hl⟩)
  · exact Or.inr (Or.inr (Or.inl ⟨g, l, rfl, hk, hg, h2 l hg hh⟩))
  · exact Or.inr (Or.inr (Or.inr (Or.inl h)))
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inl h))))
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr h))))

theorem kill_some {l : Loan} {v : Nat → Option (List Loan)} {y : Nat} {L : List Loan}
    (h : kill l v y = some L) : v y = some L ∧ l ∉ L := by
  unfold kill at h
  split at h
  · rename_i L' hL
    by_cases hl : l ∈ L'
    · simp [hl] at h
    · simp [hl] at h; subst h; exact ⟨hL, hl⟩
  · cases h

theorem Agree.alive {G : List GK} {D : List Ty} {st : St} {t : Nat} {A : Abs} (hA : Agree G D st t A) {x b : Nat}
    (hx : isOwn D x) (hl : st.loc t x = .ptr b) : st.alive b = true ∧ st.owner b = t := by
  rcases hA.own x hx with h | ⟨b', h, h1, h2⟩
  · rw [hl] at h; cases h
  · rw [hl] at h; cases h; exact ⟨h1, h2⟩

theorem Inv.alive {G : List GK} {P : List Fn} {st : St} (hI : Inv G P st) {t x b : Nat} (ht : t < st.n)
    (hx : isOwn (tys P st t) x) (hl : st.loc t x = .ptr b) : st.alive b = true ∧ st.owner b = t := by
  obtain ⟨A, -, hA⟩ := hI.thr t ht
  exact hA.alive hx hl

/-- A thread's agreement survives changes that leave its locals, its locks
and its blocks alone. -/
theorem Agree.frame {G : List GK} {D : List Ty} {st st' : St} {t : Nat} {A : Abs} (hA : Agree G D st t A)
    (hloc : st'.loc t = st.loc t) (hhold : ∀ l, st'.holder l = some t ↔ st.holder l = some t)
    (hblk : ∀ b, st.alive b = true → st.owner b = t →
      st'.alive b = true ∧ st'.owner b = t ∧ st'.cont b = st.cont b) :
    Agree G D st' t A := by
  have hv : ∀ L v, valid G D st t L v → valid G D st' t L v := fun L v =>
    valid_mono (fun y _ _ => by rw [hloc]) (fun g _ h => (hhold g).2 h)
  refine ⟨fun l => (hhold l).trans (hA.held l), fun x hx => ?_, fun x b L hx hl hL => ?_,
    fun p L hp hL => ?_⟩
  · rw [hloc]
    rcases hA.own x hx with h | ⟨b, h, h1, h2⟩
    · exact Or.inl h
    · exact Or.inr ⟨b, h, (hblk b h1 h2).1, (hblk b h1 h2).2.1⟩
  · rw [hloc] at hl
    have := hA.alive (isOwn_of_box hx) hl
    rw [(hblk b this.1 this.2).2.2]
    exact hv _ _ (hA.cell x b L hx hl hL)
  · rw [hloc]; exact hv _ _ (hA.bor p L hp hL)

/-- Packaging for a step of thread `t` that changes no other thread. -/
theorem inv_local {G : List GK} {P : List Fn} {st st' : St} {t : Nat} {A' : Abs} {rest : List Stmt}
    (hI : Inv G P st) (ht : t < st.n)
    (hn : st'.n = st.n) (hfn : st'.fn = st.fn) (hcode : st'.code = upd st.code t rest)
    (hloc : ∀ t', t' ≠ t → st'.loc t' = st.loc t')
    (hhold : ∀ l t', t' ≠ t → (st'.holder l = some t' ↔ st.holder l = some t'))
    (hblk : ∀ b, st.alive b = true → st.owner b ≠ t →
      st'.alive b = true ∧ st'.owner b = st.owner b ∧ st'.cont b = st.cont b)
    (hfresh : ∀ b, st'.next ≤ b → st'.alive b = false)
    (huniq : ∀ x b, isOwn (tys P st t) x → st'.loc t x = .ptr b → ∀ t2 x2, t2 < st.n →
      isOwn (tys P st t2) x2 → st'.loc t2 x2 = .ptr b → t2 = t ∧ x2 = x)
    (hA : Agree G (tys P st t) st' t A') (hc : chkList Rules.full G P (tys P st t) A' rest = true) :
    Inv G P st' := by
  have hty : ∀ t', tys P st' t' = tys P st t' := fun t' => by simp only [tys, hfn]
  refine ⟨fun t' ht' => ?_, fun l t' h => ?_, hfresh, fun t1 t2 x1 x2 b h1 h2 hx1 hx2 hl1 hl2 => ?_⟩
  · rw [hn] at ht'
    rw [hty, hcode]
    by_cases he : t' = t
    · subst he; exact ⟨A', by simp [upd, hc], hA⟩
    · obtain ⟨A, hch, hA0⟩ := hI.thr t' ht'
      refine ⟨A, by simpa [upd, he] using hch, hA0.frame (hloc t' he) (fun l => hhold l t' he) ?_⟩
      intro b hb ho
      have := hblk b hb (by rw [ho]; exact he)
      exact ⟨this.1, this.2.1.trans ho, this.2.2⟩
  · rw [hn]
    by_cases he : t' = t
    · subst he; exact ht
    · exact hI.holder l t' ((hhold l t' he).1 h)
  · rw [hn] at h1 h2
    rw [hty] at hx1 hx2
    by_cases e1 : t1 = t
    · subst e1
      obtain ⟨a, b⟩ := huniq x1 b hx1 hl1 t2 x2 h2 hx2 hl2
      exact ⟨a.symm, b.symm⟩
    · by_cases e2 : t2 = t
      · subst e2; exact huniq x2 b hx2 hl2 t1 x1 h1 hx1 hl1
      · rw [hloc t1 e1] at hl1; rw [hloc t2 e2] at hl2
        exact hI.uniq t1 t2 x1 x2 b h1 h2 hx1 hx2 hl1 hl2

/-- `huniq` when the step leaves `t`'s owners alone. -/
theorem uniq_same {G : List GK} {P : List Fn} {st st' : St} {t : Nat} (hI : Inv G P st) (ht : t < st.n)
    (hloc : ∀ t', t' ≠ t → st'.loc t' = st.loc t')
    (hown : ∀ x, isOwn (tys P st t) x → st'.loc t x = st.loc t x) :
    ∀ x b, isOwn (tys P st t) x → st'.loc t x = .ptr b → ∀ t2 x2, t2 < st.n →
      isOwn (tys P st t2) x2 → st'.loc t2 x2 = .ptr b → t2 = t ∧ x2 = x := by
  intro x b hx hl t2 x2 h2 hx2 hl2
  rw [hown x hx] at hl
  have hl2' : st.loc t2 x2 = .ptr b := by
    by_cases e : t2 = t
    · subst e; rw [hown x2 hx2] at hl2; exact hl2
    · rw [hloc t2 e] at hl2; exact hl2
  exact hI.uniq t2 t x2 x b h2 ht hx2 hx hl2' hl

theorem setLoc_loc (st : St) (t x : Nat) (v : Val) (t2 x2 : Nat) :
    (st.setLoc t x v).loc t2 x2 = if t2 = t ∧ x2 = x then v else st.loc t2 x2 := by
  simp only [St.setLoc]
  by_cases h1 : t2 = t <;> by_cases h2 : x2 = x <;> simp [h1, h2, upd]

theorem Agree.kill {G : List GK} {D : List Ty} {st : St} {t : Nat} {A : Abs} (hA : Agree G D st t A) (l : Loan) :
    Agree G D st t { A with v := SafeC.Thr.kill l A.v } :=
  ⟨hA.held, hA.own, fun x b L hx hl hL => hA.cell x b L hx hl (kill_some hL).1,
    fun p L hp hL => hA.bor p L hp (kill_some hL).1⟩

/-- Setting a non-owner local keeps every loan's meaning. -/
theorem valid_setLoc {G : List GK} {D : List Ty} {st : St} {t p : Nat} {v : Val} {L : List Loan} {w : Val}
    (hp : D[p]? ≠ some .own) (hv : valid G D st t L w) : valid G D (st.setLoc t p v) t L w :=
  valid_mono (st := st) (st' := st.setLoc t p v) (fun y _ hy => by
    have : y ≠ p := fun e => hp (e ▸ hy)
    simp [setLoc_loc, this]) (fun _ _ h => h) hv

/-- A borrow `p` takes a value that is valid for the loans `L`. -/
theorem Agree.setBor {G : List GK} {D : List Ty} {st : St} {t : Nat} {A : Abs} (hA : Agree G D st t A) {p : Nat}
    {v : Val} {L : List Loan} (hp : D[p]? = some .bor) (hv : valid G D st t L v) :
    Agree G D (st.setLoc t p v) t { A with v := upd A.v p (some L) } := by
  have hne : D[p]? ≠ some .own := by rw [hp]; simp
  refine ⟨hA.held, fun x hx => ?_, fun x b L' hx hl hL => ?_, fun q L' hq hL => ?_⟩
  · have : x ≠ p := fun e => not_isOwn_of_bor hp (e ▸ hx)
    simp only [setLoc_loc, this, and_false, ite_false]
    exact hA.own x hx
  · have : x ≠ p := fun e => by rw [e, hp] at hx; cases hx
    simp only [setLoc_loc, this, and_false, ite_false] at hl
    simp only [upd, this, ite_false] at hL
    exact valid_setLoc hne (hA.cell x b L' hx hl hL)
  · by_cases e : q = p
    · subst e
      simp only [upd, ite_true] at hL; cases hL
      simp only [setLoc_loc, and_self, ite_true]
      exact valid_setLoc hne hv
    · simp only [upd, e, ite_false] at hL
      simp only [setLoc_loc, e, and_false, ite_false]
      exact valid_setLoc hne (hA.bor q L' hq hL)

theorem Agree.withCode {G : List GK} {D : List Ty} {st : St} {t : Nat} {A : Abs} (hA : Agree G D st t A)
    {c : Nat → List Stmt} : Agree G D { st with code := c } t A :=
  ⟨hA.held, hA.own, hA.cell, hA.bor⟩

def Res (G : List GK) (P : List Fn) (o : Out) : Prop := o = .trap ∨ ∃ st', o = .ok st' ∧ Inv G P st'

/-- Only `t`'s code moves on. -/
theorem inv_code {G : List GK} {P : List Fn} {st : St} {t : Nat} {A' : Abs} {rest : List Stmt}
    (hI : Inv G P st) (ht : t < st.n) (hA : Agree G (tys P st t) st t A')
    (hc : chkList Rules.full G P (tys P st t) A' rest = true) :
    Inv G P { st with code := upd st.code t rest } :=
  inv_local (st' := { st with code := upd st.code t rest }) hI ht rfl rfl rfl (fun _ _ => rfl) (fun _ _ _ => Iff.rfl)
    (fun _ hb _ => ⟨hb, rfl, rfl⟩) hI.fresh (uniq_same hI ht (fun _ _ => rfl) (fun _ _ => rfl)) hA.withCode hc

/-- `t`'s code moves on and borrow `p` takes a value valid for `L`. -/
theorem inv_setBor {G : List GK} {P : List Fn} {st : St} {t p : Nat} {A : Abs} {L : List Loan} {v : Val}
    {rest : List Stmt} (hI : Inv G P st) (ht : t < st.n) (hA : Agree G (tys P st t) st t A)
    (hp : (tys P st t)[p]? = some .bor) (hv : valid G (tys P st t) st t L v)
    (hc : chkList Rules.full G P (tys P st t) { A with v := upd A.v p (some L) } rest = true) :
    Inv G P ({ st with code := upd st.code t rest }.setLoc t p v) := by
  refine inv_local (st' := { st with code := upd st.code t rest }.setLoc t p v) (A' := { A with v := upd A.v p (some L) }) hI ht rfl rfl rfl ?_ ?_ ?_ ?_ ?_ ?_ ?_
  · intro t' he; funext y; simp [setLoc_loc, he]
  · exact fun _ _ _ => Iff.rfl
  · exact fun _ hb _ => ⟨hb, rfl, rfl⟩
  · exact hI.fresh
  · apply uniq_same hI ht
    · intro t' he; funext y; simp [setLoc_loc, he]
    · intro x hx
      have : x ≠ p := fun e => not_isOwn_of_bor hp (e ▸ hx)
      simp [setLoc_loc, this]
  · exact hA.withCode.setBor hp hv
  · exact hc

/-- What thread `t` may read, or write if `w`, without UB. -/
def safeTarget (G : List GK) (st : St) (t : Nat) (w : Bool) (v : Val) : Prop :=
  v = .null ∨ (∃ b, v = .ptr b ∧ st.alive b = true ∧ st.owner b = t) ∨
  (∃ g l, v = .gref g ∧ kindOf G g = .guarded l ∧ st.holder l = some t) ∨
  (∃ g, v = .gref g ∧ kindOf G g = .atomic) ∨
  (∃ g, v = .gref g ∧ kindOf G g = .const ∧ w = false) ∨
  (∃ g, v = .tref g t)

theorem touch_safe {G : List GK} {st : St} {t : Nat} {v : Val} {w : Bool}
    (h : safeTarget G st t w v) : st.touch G t v w = .trap ∨ st.touch G t v w = .ok st := by
  rcases h with rfl | ⟨b, rfl, h1, h2⟩ | ⟨g, l, rfl, hk, h⟩ | ⟨g, rfl, hk⟩ | ⟨g, rfl, hk, rfl⟩ |
    ⟨g, rfl⟩
  · exact Or.inl rfl
  · exact Or.inr (by simp [St.touch, St.reach, h1, h2])
  · exact Or.inr (by simp [St.touch, hk, h])
  · exact Or.inr (by simp [St.touch, hk])
  · exact Or.inr (by simp [St.touch, hk])
  · exact Or.inr (by simp [St.touch])

theorem reach_safe {st : St} {t : Nat} {v : Val} {f : Nat → Out}
    (h : v = .null ∨ ∃ b, v = .ptr b ∧ st.alive b = true ∧ st.owner b = t) :
    st.reach t v f = .trap ∨ ∃ b, v = .ptr b ∧ st.alive b = true ∧ st.owner b = t ∧ st.reach t v f = f b := by
  rcases h with rfl | ⟨b, rfl, h1, h2⟩
  · exact Or.inl rfl
  · exact Or.inr ⟨b, rfl, h1, h2, by simp [St.reach, h1, h2]⟩

/-- What a usable borrow points at is safe to touch. -/
theorem Agree.touchable {G : List GK} {D : List Ty} {st : St} {t : Nat} {A : Abs} (hA : Agree G D st t A)
    {L : List Loan} {v : Val} {w : Bool} (hv : valid G D st t L v)
    (hw : w = true → Loan.ro ∉ L) : safeTarget G st t w v := by
  rcases hv with h | ⟨b, y, rfl, -, hy, hl⟩ | ⟨g, l, rfl, hk, -, h⟩ | ⟨g, rfl, hk, -⟩ |
    ⟨g, rfl, hk, hr⟩ | ⟨g, rfl, -⟩
  · exact Or.inl h
  · exact Or.inr (Or.inl ⟨b, rfl, hA.alive (isOwn_of_own hy) hl⟩)
  · exact Or.inr (Or.inr (Or.inl ⟨g, l, rfl, hk, h⟩))
  · exact Or.inr (Or.inr (Or.inr (Or.inl ⟨g, rfl, hk⟩)))
  · refine Or.inr (Or.inr (Or.inr (Or.inr (Or.inl ⟨g, rfl, hk, ?_⟩))))
    cases w
    · rfl
    · exact absurd hr (hw rfl)
  · exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr ⟨g, rfl⟩))))

/-! ## One statement -/

section cases
variable {G : List GK} {P : List Fn} {st : St} {t : Nat} {A : Abs} {rest : List Stmt}

abbrev adv (st : St) (t : Nat) (rest : List Stmt) : St := { st with code := upd st.code t rest }

theorem case_new {x : Nat} (hI : Inv G P st) (ht : t < st.n) (hA : Agree G (tys P st t) st t A)
    (hx : isOwn (tys P st t) x)
    (hc : chkList Rules.full G P (tys P st t)
      { A with v := upd (kill (.own x) A.v) x (some []) } rest = true) :
    Res G P (exec1 G P st (adv st t rest) t (.new x)) := by
  refine Or.inr ⟨_, rfl, ?_⟩
  have hnx : st.alive st.next = false := hI.fresh _ (Nat.le_refl _)
  have hne : ∀ b, st.alive b = true → b ≠ st.next := fun b hb e => by
    rw [e, hnx] at hb; cases hb
  refine inv_local (A' := { A with v := upd (kill (.own x) A.v) x (some []) }) hI ht rfl rfl rfl
    ?_ (fun _ _ _ => Iff.rfl) ?_ ?_ ?_ ?_ hc
  · intro t' he; funext y; simp [setLoc_loc, he]
  · intro b hb _; simp [St.setLoc, upd, hne b hb, hb]
  · intro b hb
    have hb' : st.next + 1 ≤ b := hb
    have : b ≠ st.next := by omega
    simp only [St.setLoc, upd, this, ite_false]
    exact hI.fresh b (by omega)
  · intro y b hy hl t2 x2 h2 hx2 hl2
    rw [setLoc_loc] at hl hl2
    by_cases e : y = x
    · subst e
      simp at hl; subst hl
      by_cases e2 : t2 = t ∧ x2 = y
      · exact e2
      · simp only [e2, ite_false] at hl2
        have := (hI.alive h2 hx2 hl2).1
        rw [hnx] at this; cases this
    · simp only [e, and_false, ite_false] at hl
      have hb := (hI.alive ht hy hl).1
      by_cases e2 : t2 = t ∧ x2 = x
      · simp only [e2, and_self, ite_true] at hl2; cases hl2; exact absurd rfl (hne _ hb)
      · simp only [e2, ite_false] at hl2; exact hI.uniq t2 t x2 y b h2 ht hx2 hy hl2 hl
  · refine ⟨hA.held, fun y hy => ?_, fun y b L hy hl hL => ?_, fun p L hp hL => ?_⟩
    · rw [setLoc_loc]
      by_cases e : y = x
      · subst e; right; exact ⟨st.next, by simp, by simp [St.setLoc, upd], by simp [St.setLoc, upd]⟩
      · simp only [e, and_false, ite_false]
        rcases hA.own y hy with h | ⟨b, h, h1, h2⟩
        · exact Or.inl h
        · exact Or.inr ⟨b, h, by simp [St.setLoc, upd, hne b h1, h1],
            by simp [St.setLoc, upd, hne b h1, h2]⟩
    · rw [setLoc_loc] at hl
      by_cases e : y = x
      · subst e
        simp at hl; subst hl
        simp [upd] at hL; subst hL
        left; simp [St.setLoc, upd]
      · simp only [e, and_false, ite_false] at hl
        simp only [upd, e, ite_false] at hL
        obtain ⟨hL1, hL2⟩ := kill_some hL
        have hb := (hA.alive (isOwn_of_box hy) hl).1
        have hcb : upd st.cont st.next Val.null b = st.cont b := by simp [upd, hne b hb]
        simp only [St.setLoc, hcb]
        refine valid_mono (st := st) ?_ (fun _ _ h => h) (hA.cell y b L hy hl hL1)
        intro z hz _
        have : z ≠ x := fun e => hL2 (e ▸ hz)
        simp [upd, this]
    · have e : p ≠ x := fun e => not_isOwn_of_bor hp (e ▸ hx)
      simp only [upd, e, ite_false] at hL
      obtain ⟨hL1, hL2⟩ := kill_some hL
      rw [setLoc_loc]; simp only [e, and_false, ite_false]
      refine valid_mono (st := st) ?_ (fun _ _ h => h) (hA.bor p L hp hL1)
      intro z hz _
      have : z ≠ x := fun e => hL2 (e ▸ hz)
      simp [setLoc_loc, this]

theorem case_free {x : Nat} (hI : Inv G P st) (ht : t < st.n) (hA : Agree G (tys P st t) st t A)
    (hx : isOwn (tys P st t) x)
    (hc : chkList Rules.full G P (tys P st t) { A with v := kill (.own x) A.v } rest = true) :
    Res G P (exec1 G P st (adv st t rest) t (.free x)) := by
  rcases hA.own x hx with h | ⟨b, h, h1, h2⟩
  · simp only [exec1, adv, h]
    exact Or.inr ⟨_, rfl, inv_code hI ht (hA.kill _) hc⟩
  simp only [exec1, h, h1, h2, ite_true]
  refine Or.inr ⟨_, rfl, ?_⟩
  -- No other owner points at `b`.
  have hob : ∀ y c, isOwn (tys P st t) y → y ≠ x → st.loc t y = .ptr c → c ≠ b := by
    intro y c hy e hl hcb; subst hcb
    exact e (hI.uniq t t y x c ht ht hy hx hl h).2
  refine inv_local (A' := { A with v := kill (.own x) A.v }) hI ht rfl rfl rfl
    ?_ (fun _ _ _ => Iff.rfl) ?_ ?_ ?_ ?_ hc
  · intro t' he; funext y; simp [setLoc_loc, he]
  · intro c hc ho
    have : c ≠ b := fun e => ho (e ▸ h2)
    simp [St.setLoc, upd, this, hc]
  · intro c hc
    simp only [St.setLoc, upd]
    split
    · rfl
    · exact hI.fresh c hc
  · intro y c hy hl t2 x2 h2 hx2 hl2
    rw [setLoc_loc] at hl hl2
    by_cases e : y = x
    · subst e; simp at hl
    · simp only [e, and_false, ite_false] at hl
      by_cases e2 : t2 = t ∧ x2 = x
      · simp only [e2, and_self, ite_true] at hl2; cases hl2
      · simp only [e2, ite_false] at hl2; exact hI.uniq t2 t x2 y c h2 ht hx2 hy hl2 hl
  · refine ⟨hA.held, fun y hy => ?_, fun y c L hy hl hL => ?_, fun p L hp hL => ?_⟩
    · rw [setLoc_loc]
      by_cases e : y = x
      · subst e; left; simp
      · simp only [e, and_false, ite_false]
        rcases hA.own y hy with h | ⟨c, h, h1, h2⟩
        · exact Or.inl h
        · have := hob y c hy e h
          exact Or.inr ⟨c, h, by simp [St.setLoc, upd, this, h1], h2⟩
    · rw [setLoc_loc] at hl
      by_cases e : y = x
      · subst e; simp at hl
      · simp only [e, and_false, ite_false] at hl
        obtain ⟨hL1, hL2⟩ := kill_some hL
        refine valid_mono (st := st) ?_ (fun _ _ h => h) (hA.cell y c L hy hl hL1)
        intro z hz _
        have : z ≠ x := fun e => hL2 (e ▸ hz)
        simp [setLoc_loc, this]
    · have e : p ≠ x := fun e => not_isOwn_of_bor hp (e ▸ hx)
      obtain ⟨hL1, hL2⟩ := kill_some hL
      rw [setLoc_loc]; simp only [e, and_false, ite_false]
      refine valid_mono (st := st) ?_ (fun _ _ h => h) (hA.bor p L hp hL1)
      intro z hz _
      have : z ≠ x := fun e => hL2 (e ▸ hz)
      simp [setLoc_loc, this]

theorem case_lock {l : Nat} (hI : Inv G P st) (ht : t < st.n) (hA : Agree G (tys P st t) st t A)
    (hl : l ∉ A.held)
    (hc : chkList Rules.full G P (tys P st t) { A with held := l :: A.held } rest = true) :
    Res G P (exec1 G P st (adv st t rest) t (.lock l)) := by
  simp only [exec1]
  split
  · rename_i heq
    have heq' : st.holder l = none := heq
    refine Or.inr ⟨_, rfl, inv_local (A' := { A with held := l :: A.held }) hI ht rfl rfl rfl
      (fun _ _ => rfl) ?_ (fun _ hb _ => ⟨hb, rfl, rfl⟩) hI.fresh
      (uniq_same hI ht (fun _ _ => rfl) (fun _ _ => rfl)) ?_ hc⟩
    · intro l' t' he
      by_cases e : l' = l
      · subst e; simp [upd, heq', Ne.symm he]
      · simp [upd, e]
    · refine ⟨fun l' => ?_, hA.own, fun x b L hx hb hL => ?_, fun p L hp hL => ?_⟩
      · by_cases e : l' = l
        · subst e; simp [upd]
        · simp [upd, e, hA.held l']
      all_goals
        refine valid_mono (st := st) (fun _ _ _ => rfl) (fun g _ hg => ?_) ?_
        · simp only [upd]; split
          · rfl
          · exact hg
      · exact hA.cell x b L hx hb hL
      · exact hA.bor p L hp hL
  · exact Or.inr ⟨st, rfl, hI⟩

theorem case_unlock {l : Nat} (hI : Inv G P st) (ht : t < st.n) (hA : Agree G (tys P st t) st t A)
    (hc : chkList Rules.full G P (tys P st t)
      { v := kill (.guard l) A.v, held := A.held.filter (· != l) } rest = true) :
    Res G P (exec1 G P st (adv st t rest) t (.unlock l)) := by
  simp only [exec1]
  split
  · rename_i heq
    have heq' : st.holder l = some t := heq
    refine Or.inr ⟨_, rfl, inv_local (A' := ⟨kill (.guard l) A.v, A.held.filter (· != l)⟩)
      hI ht rfl rfl rfl
      (fun _ _ => rfl) ?_ (fun _ hb _ => ⟨hb, rfl, rfl⟩) hI.fresh
      (uniq_same hI ht (fun _ _ => rfl) (fun _ _ => rfl)) ?_ hc⟩
    · intro l' t' he
      by_cases e : l' = l
      · subst e; simp [upd, heq', Ne.symm he]
      · simp [upd, e]
    · refine ⟨fun l' => ?_, hA.own, fun x b L hx hb hL => ?_, fun p L hp hL => ?_⟩
      · by_cases e : l' = l
        · subst e; simp [upd]
        · simp [upd, e, hA.held l']
      all_goals
        obtain ⟨hL1, hL2⟩ := kill_some hL
        refine valid_mono (st := st) (fun _ _ _ => rfl) (fun g hg hh => ?_) ?_
        · have : g ≠ l := fun e => hL2 (e ▸ hg)
          simp only [upd, this, ite_false]; exact hh
      · exact hA.cell x b L hx hb hL1
      · exact hA.bor p L hp hL1
  · exact Or.inl rfl

theorem case_setp {j p : Nat} {L : List Loan} (hI : Inv G P st) (ht : t < st.n)
    (hA : Agree G (tys P st t) st t A) (hj : (tys P st t)[j]? = some .box)
    (hp : (tys P st t)[p]? = some .bor) (hL : A.v p = some L)
    (hc : chkList Rules.full G P (tys P st t) { A with v := upd A.v j (some L) } rest = true) :
    Res G P (exec1 G P st (adv st t rest) t (.setp j p)) := by
  rcases hA.own j (isOwn_of_box hj) with h | ⟨b, h, h1, h2⟩
  · simp only [exec1, h, St.reach]; exact Or.inl rfl
  simp only [exec1, h, St.reach, h1, h2, ite_true]
  have hpj : p ≠ j := fun e => by rw [e, hj] at hp; cases hp
  refine Or.inr ⟨_, rfl, inv_local (A' := { A with v := upd A.v j (some L) }) hI ht rfl rfl rfl
    (fun _ _ => rfl) (fun _ _ _ => Iff.rfl) ?_ hI.fresh
    (uniq_same hI ht (fun _ _ => rfl) (fun _ _ => rfl)) ?_ hc⟩
  · intro c hc ho
    have : c ≠ b := fun e => ho (e ▸ h2)
    exact ⟨hc, rfl, by simp [upd, this]⟩
  · refine ⟨hA.held, hA.own, fun y c L' hy hl hL' => ?_, fun q L' hq hL' => ?_⟩
    · by_cases e : y = j
      · subst e
        have hl' : st.loc t y = .ptr c := hl
        rw [h] at hl'; cases hl'
        simp [upd] at hL'; subst hL'
        simp only [upd, ite_true]
        exact hA.bor p L hp hL
      · simp only [upd, e, ite_false] at hL'
        have hcb : c ≠ b := fun e' => e (hI.uniq t t y j c ht ht (isOwn_of_box hy)
          (isOwn_of_box hj) hl (e' ▸ h)).2
        simp only [upd, hcb, ite_false]
        exact hA.cell y c L' hy hl hL'
    · have e : q ≠ j := fun e => by rw [e, hj] at hq; cases hq
      simp only [upd, e, ite_false] at hL'
      exact hA.bor q L' hq hL'

theorem case_getp {p j : Nat} {L : List Loan} (hI : Inv G P st) (ht : t < st.n)
    (hA : Agree G (tys P st t) st t A) (hp : (tys P st t)[p]? = some .bor)
    (hj : (tys P st t)[j]? = some .box) (hL : A.v j = some L)
    (hc : chkList Rules.full G P (tys P st t) { A with v := upd A.v p (some L) } rest = true) :
    Res G P (exec1 G P st (adv st t rest) t (.getp p j)) := by
  rcases hA.own j (isOwn_of_box hj) with h | ⟨b, h, h1, h2⟩
  · simp only [exec1, h, St.reach]; exact Or.inl rfl
  simp only [exec1, h, St.reach, h1, h2, ite_true]
  exact Or.inr ⟨_, rfl, inv_setBor hI ht hA hp (hA.cell j b L hj h hL) hc⟩

theorem case_borrow {p x : Nat} (hI : Inv G P st) (ht : t < st.n) (hA : Agree G (tys P st t) st t A)
    (hp : (tys P st t)[p]? = some .bor) (hx : (tys P st t)[x]? = some .own)
    (hc : chkList Rules.full G P (tys P st t) { A with v := upd A.v p (some [.own x]) } rest = true) :
    Res G P (exec1 G P st (adv st t rest) t (.borrow p x)) := by
  refine Or.inr ⟨_, rfl, inv_setBor hI ht hA hp ?_ hc⟩
  rcases hA.own x (isOwn_of_own hx) with h | ⟨b, h, -, -⟩
  · exact Or.inl h
  · exact Or.inr (Or.inl ⟨b, x, h, List.mem_singleton_self _, hx, h⟩)

theorem case_copy {p q : Nat} {L : List Loan} (hI : Inv G P st) (ht : t < st.n)
    (hA : Agree G (tys P st t) st t A) (hp : (tys P st t)[p]? = some .bor)
    (hq : (tys P st t)[q]? = some .bor) (hL : A.v q = some L)
    (hc : chkList Rules.full G P (tys P st t) { A with v := upd A.v p (some L) } rest = true) :
    Res G P (exec1 G P st (adv st t rest) t (.copy p q)) :=
  Or.inr ⟨_, rfl, inv_setBor hI ht hA hp (hA.bor q L hq hL) hc⟩

theorem case_gaddr {p g : Nat} (hI : Inv G P st) (ht : t < st.n) (hA : Agree G (tys P st t) st t A)
    (hp : (tys P st t)[p]? = some .bor) (hg : globOk Rules.full A false (kindOf G g) = true)
    (hc : chkList Rules.full G P (tys P st t)
      { A with v := upd A.v p (some (gloan (kindOf G g))) } rest = true) :
    Res G P (exec1 G P st (adv st t rest) t (.gaddr p g)) := by
  refine Or.inr ⟨_, rfl, inv_setBor hI ht hA hp ?_ hc⟩
  unfold addrOf
  cases hk : kindOf G g with
  | guarded l =>
    simp only [hk, globOk, Rules.full, Bool.not_true, Bool.false_or, List.contains_iff_mem] at hg
    exact Or.inr (Or.inr (Or.inl ⟨g, l, by simp, hk, by simp [gloan], (hA.held l).2 hg⟩))
  | atomic => exact Or.inr (Or.inr (Or.inr (Or.inl ⟨g, by simp, hk, by simp [gloan]⟩)))
  | const => exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inl ⟨g, by simp, hk, by simp [gloan]⟩))))
  | tls => exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr ⟨g, by simp, by simp [gloan]⟩))))
  | plain => simp [hk, globOk, Rules.full] at hg

theorem case_deref {p : Nat} {w : Bool} (hI : Inv G P st) (ht : t < st.n)
    (hA : Agree G (tys P st t) st t A)
    (hp : (tys P st t)[p]? = some .own ∨ ((tys P st t)[p]? = some .bor ∧
      ∃ L, A.v p = some L ∧ (w = true → Loan.ro ∉ L)))
    (hc : chkList Rules.full G P (tys P st t) A rest = true) :
    Res G P (exec1 G P st (adv st t rest) t (.deref p w)) := by
  have hs := touch_safe (G := G) (st := adv st t rest) (t := t) (v := st.loc t p) (w := w) (by
    rcases hp with hp | ⟨hp, L, hL, hw⟩
    · rcases hA.own p (isOwn_of_own hp) with h | ⟨b, h, h1, h2⟩
      · exact Or.inl h
      · exact Or.inr (Or.inl ⟨b, h, h1, h2⟩)
    · exact hA.touchable (hA.bor p L hp hL) hw)
  rcases hs with h | h
  · exact Or.inl h
  · exact Or.inr ⟨_, h, inv_code hI ht hA hc⟩

theorem case_gacc {g : Nat} {w : Bool} (hI : Inv G P st) (ht : t < st.n)
    (hA : Agree G (tys P st t) st t A) (hg : globOk Rules.full A w (kindOf G g) = true)
    (hc : chkList Rules.full G P (tys P st t) A rest = true) :
    Res G P (exec1 G P st (adv st t rest) t (.gacc g w)) := by
  have hs : safeTarget G (adv st t rest) t w (addrOf G g t) := by
    unfold addrOf
    cases hk : kindOf G g with
    | guarded l =>
      simp only [hk, globOk, Rules.full, Bool.not_true, Bool.false_or, List.contains_iff_mem] at hg
      exact Or.inr (Or.inr (Or.inl ⟨g, l, by simp, hk, (hA.held l).2 hg⟩))
    | atomic => exact Or.inr (Or.inr (Or.inr (Or.inl ⟨g, by simp, hk⟩)))
    | const =>
      simp only [hk, globOk, Rules.full, Bool.true_and, Bool.not_eq_true'] at hg
      exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inl ⟨g, by simp, hk, hg⟩))))
    | tls => exact Or.inr (Or.inr (Or.inr (Or.inr (Or.inr ⟨g, by simp⟩))))
    | plain => simp [hk, globOk, Rules.full] at hg
  rcases touch_safe hs with h | h
  · exact Or.inl h
  · exact Or.inr ⟨_, h, inv_code hI ht hA hc⟩

theorem case_join {h : Nat} (hI : Inv G P st) (ht : t < st.n) (hA : Agree G (tys P st t) st t A)
    (hc : chkList Rules.full G P (tys P st t) A rest = true) :
    Res G P (exec1 G P st (adv st t rest) t (.join h)) := by
  simp only [exec1]
  split
  · split
    · exact Or.inr ⟨_, rfl, inv_code hI ht hA hc⟩
    · exact Or.inr ⟨_, rfl, hI⟩
  · exact Or.inl rfl

/-- The state after `thread_spawn(&h, f, _Take(x))`, described by its fields. -/
theorem inv_spawn {f x h : Nat} {F : Fn} (st' : St)
    (hP : ∀ (g : Nat) (H : Fn), P[g]? = some H → chkList Rules.full G P H.tys Abs.entry H.body = true)
    (hI : Inv G P st) (ht : t < st.n) (hA : Agree G (tys P st t) st t A)
    (hF : P[f]? = some F) (hpar : F.params = [.own]) (hx : (tys P st t)[x]? = some .own)
    (hh : (tys P st t)[h]? = some .hnd)
    (hc : chkList Rules.full G P (tys P st t) { A with v := kill (.own x) A.v } rest = true)
    (hn : st'.n = st.n + 1) (hfn : ∀ a, st'.fn a = if a = st.n then f else st.fn a)
    (hcode : ∀ a, st'.code a = if a = st.n then F.body else if a = t then rest else st.code a)
    (halive : st'.alive = st.alive) (hcont : st'.cont = st.cont) (hhold : st'.holder = st.holder)
    (hnext : st'.next = st.next)
    (hown : ∀ b, st'.owner b = if st.loc t x = .ptr b then st.n else st.owner b)
    (hloc : ∀ a y, st'.loc a y = if a = t ∧ y = h then .tid st.n else if a = t ∧ y = x then .null
      else if a = st.n then (if y = 0 then st.loc t x else .null) else st.loc a y) :
    Inv G P st' := by
  have htn : t ≠ st.n := Nat.ne_of_lt ht
  have hty : ∀ a, tys P st' a = if a = st.n then F.tys else tys P st a := by
    intro a; by_cases e : a = st.n <;> simp [tys, hfn, e, hF]
  have hF0 : F.tys[0]? = some .own := by simp [Fn.tys, hpar]
  have hxh : x ≠ h := fun e => by rw [e, hh] at hx; cases hx
  -- Locals of `t` other than `x` and `h`, and threads other than `t` and the new one, keep their values.
  have hlt : ∀ y, y ≠ h → y ≠ x → st'.loc t y = st.loc t y := by
    intro y e1 e2; simp [hloc, e1, e2, htn]
  have hlo : ∀ a, a ≠ t → a ≠ st.n → st'.loc a = st.loc a := by
    intro a e1 e2; funext y; simp [hloc, e1, e2]
  -- The block `x` owned now belongs to the new thread; no other owner points at it.
  have hox : ∀ a y b, a < st.n → isOwn (tys P st a) y → st.loc a y = .ptr b →
      st.loc t x = .ptr b → a = t ∧ y = x := fun a y b ha hy hl hxb =>
    hI.uniq a t y x b ha ht hy (isOwn_of_own hx) hl hxb
  have hbt : ∀ b, st.loc t x = .ptr b → st.owner b = t := fun b hb =>
    (hA.alive (isOwn_of_own hx) hb).2
  refine ⟨fun a ha => ?_, fun l a hl => ?_, fun b hb => ?_, ?_⟩
  · rw [hn] at ha
    rw [hty, hcode]
    by_cases ea : a = st.n
    · subst ea
      simp only [ite_true]
      refine ⟨Abs.entry, hP f F hF, ⟨fun l => ?_, fun y hy => ?_, fun y b L hy hl _ => ?_,
        fun p L hp _ => ?_⟩⟩
      · rw [hhold]
        constructor
        · intro hl; exact absurd (hI.holder l _ hl) (Nat.lt_irrefl _)
        · intro hl; cases hl
      · rw [hloc]; simp only [Ne.symm htn, false_and, ite_false, ite_true]
        by_cases e : y = 0
        · simp only [e, ite_true]
          rcases hA.own x (isOwn_of_own hx) with h' | ⟨b, h', h1, h2⟩
          · exact Or.inl h'
          · exact Or.inr ⟨b, h', by rw [halive]; exact h1, by rw [hown]; simp [h']⟩
        · simp [e]
      · rw [hloc] at hl; simp only [Ne.symm htn, false_and, ite_false, ite_true] at hl
        by_cases e : y = 0
        · subst e; rw [hF0] at hy; cases hy
        · simp [e] at hl
      · rw [hloc]; simp only [Ne.symm htn, false_and, ite_false, ite_true]
        by_cases e : p = 0
        · subst e; rw [hF0] at hp; cases hp
        · simp [e, valid]
    · simp only [ea, ite_false]
      by_cases et : a = t
      · subst et
        simp only [ite_true]
        refine ⟨_, hc, ⟨fun l => ?_, fun y hy => ?_, fun y b L hy hl hL => ?_, fun p L hp hL => ?_⟩⟩
        · rw [hhold]; exact hA.held l
        · by_cases e1 : y = h
          · subst e1; rw [isOwn, hh] at hy; cases hy
          by_cases e2 : y = x
          · subst e2; left; simp [hloc, e1]
          rw [hlt y e1 e2]
          rcases hA.own y hy with h' | ⟨b, h', h1, h2⟩
          · exact Or.inl h'
          · refine Or.inr ⟨b, h', by rw [halive]; exact h1, ?_⟩
            rw [hown]
            have : st.loc a x ≠ .ptr b := fun e => e2 (hox a y b ht hy h' e).2
            simp [this, h2]
        · have e1 : y ≠ h := fun e => by rw [e, hh] at hy; cases hy
          have e2 : y ≠ x := fun e => by rw [e, hx] at hy; cases hy
          rw [hlt y e1 e2] at hl
          obtain ⟨hL1, hL2⟩ := kill_some hL
          rw [hcont]
          refine valid_mono (st := st) (fun z hz hzo => ?_) (fun g _ hg => by rw [hhold]; exact hg)
            (hA.cell y b L hy hl hL1)
          have : z ≠ x := fun e => hL2 (e ▸ hz)
          have : z ≠ h := fun e => by rw [e, hh] at hzo; cases hzo
          exact hlt z ‹z ≠ h› ‹z ≠ x›
        · have e1 : p ≠ h := fun e => by rw [e, hh] at hp; cases hp
          have e2 : p ≠ x := fun e => by rw [e, hx] at hp; cases hp
          obtain ⟨hL1, hL2⟩ := kill_some hL
          rw [hlt p e1 e2]
          refine valid_mono (st := st) (fun z hz hzo => ?_) (fun g _ hg => by rw [hhold]; exact hg)
            (hA.bor p L hp hL1)
          have : z ≠ x := fun e => hL2 (e ▸ hz)
          have : z ≠ h := fun e => by rw [e, hh] at hzo; cases hzo
          exact hlt z ‹z ≠ h› ‹z ≠ x›
      · simp only [et, ite_false]
        have ha' : a < st.n := by omega
        obtain ⟨B, hch, hB⟩ := hI.thr a ha'
        refine ⟨B, hch, hB.frame (hlo a et ea) (fun l => by rw [hhold]) ?_⟩
        intro b hb ho
        refine ⟨by rw [halive]; exact hb, ?_, by rw [hcont]⟩
        rw [hown]
        have : st.loc t x ≠ .ptr b := fun e => et (ho ▸ hbt b e)
        simp [this, ho]
  · rw [hn]; rw [hhold] at hl; exact Nat.lt_succ_of_lt (hI.holder l a hl)
  · rw [halive]; rw [hnext] at hb; exact hI.fresh b hb
  · -- An owner after the spawn is the new thread's parameter (what `x` held) or an owner
    -- that was there before, other than `x`.
    have key : ∀ a y b, a < st'.n → isOwn (tys P st' a) y → st'.loc a y = .ptr b →
        (a = st.n ∧ y = 0 ∧ st.loc t x = .ptr b) ∨
        (a < st.n ∧ ¬(a = t ∧ y = x) ∧ isOwn (tys P st a) y ∧ st.loc a y = .ptr b) := by
      intro a y b ha hy hl
      rw [hn] at ha
      rw [hloc] at hl
      by_cases e1 : a = t ∧ y = h
      · simp [e1] at hl
      simp only [e1, ite_false] at hl
      by_cases e2 : a = t ∧ y = x
      · simp [e2] at hl
      simp only [e2, ite_false] at hl
      by_cases e3 : a = st.n
      · subst e3
        by_cases e4 : y = 0
        · subst e4; simp at hl; exact Or.inl ⟨rfl, rfl, hl⟩
        · simp [e4] at hl
      · simp only [e3, ite_false] at hl
        rw [hty] at hy; simp only [e3, ite_false] at hy
        exact Or.inr ⟨by omega, e2, hy, hl⟩
    intro a1 a2 y1 y2 b h1 h2 hy1 hy2 hl1 hl2
    rcases key a1 y1 b h1 hy1 hl1 with ⟨r1, s1, k1⟩ | ⟨r1, s1, k1, m1⟩ <;>
      rcases key a2 y2 b h2 hy2 hl2 with ⟨r2, s2, k2⟩ | ⟨r2, s2, k2, m2⟩
    · exact ⟨r1.trans r2.symm, s1.trans s2.symm⟩
    · exact absurd (hox a2 y2 b r2 k2 m2 k1) s2
    · exact absurd (hox a1 y1 b r1 k1 m1 k2) s1
    · exact hI.uniq a1 a2 y1 y2 b r1 r2 k1 k2 m1 m2

theorem case_spawn {f x h : Nat} {F : Fn}
    (hP : ∀ (g : Nat) (H : Fn), P[g]? = some H → chkList Rules.full G P H.tys Abs.entry H.body = true)
    (hI : Inv G P st) (ht : t < st.n) (hA : Agree G (tys P st t) st t A)
    (hF : P[f]? = some F) (hpar : F.params = [.own]) (hx : (tys P st t)[x]? = some .own)
    (hh : (tys P st t)[h]? = some .hnd)
    (hc : chkList Rules.full G P (tys P st t) { A with v := kill (.own x) A.v } rest = true) :
    Res G P (exec1 G P st (adv st t rest) t (.spawn f x h)) := by
  have htn : t ≠ st.n := Nat.ne_of_lt ht
  have hxh : x ≠ h := fun e => by rw [e, hh] at hx; cases hx
  simp only [exec1, hF, hpar, reduceCtorEq, ite_false]
  refine Or.inr ⟨_, rfl, inv_spawn _ hP hI ht hA hF hpar hx hh hc rfl ?_ ?_ rfl rfl rfl rfl ?_ ?_⟩
  · intro a; simp [St.setLoc, upd]
  · intro a
    by_cases e1 : a = st.n
    · simp [St.setLoc, upd, e1]
    · by_cases e2 : a = t <;> simp [St.setLoc, upd, e1, e2]
  · intro b; simp [St.setLoc, upd, eq_comm]
  · intro a y
    by_cases e1 : a = t
    · subst e1
      by_cases e2 : y = h
      · simp [St.setLoc, upd, e2]
      · by_cases e3 : y = x <;> simp [St.setLoc, upd, e2, e3, htn]
    · by_cases e3 : a = st.n
      · by_cases e4 : y = 0 <;> simp [St.setLoc, upd, e3, e4, htn, Ne.symm htn]
      · simp [St.setLoc, upd, e1, e3]

theorem exec1_ok {A' : Abs} {s : Stmt}
    (hP : ∀ (g : Nat) (H : Fn), P[g]? = some H → chkList Rules.full G P H.tys Abs.entry H.body = true)
    (hI : Inv G P st) (ht : t < st.n) (hA : Agree G (tys P st t) st t A)
    (h1 : chk1 Rules.full G P (tys P st t) A s = some A')
    (hc : chkList Rules.full G P (tys P st t) A' rest = true) :
    Res G P (exec1 G P st (adv st t rest) t s) := by
  cases s with
  | new x =>
    simp only [chk1] at h1; split at h1
    · rename_i hh; cases h1; exact case_new hI ht hA hh hc
    · cases h1
  | free x =>
    simp only [chk1] at h1; split at h1
    · rename_i hh; cases h1; exact case_free hI ht hA hh hc
    · cases h1
  | borrow p x =>
    simp only [chk1] at h1; split at h1
    · rename_i hh; cases h1; exact case_borrow hI ht hA hh.1 hh.2 hc
    · cases h1
  | copy p q =>
    simp only [chk1] at h1; split at h1
    · rename_i hh
      cases hq : A.v q with
      | none => simp [hq] at h1
      | some L => simp [hq] at h1; subst h1; exact case_copy hI ht hA hh.1 hh.2 hq hc
    · cases h1
  | deref p w =>
    simp only [chk1] at h1; split at h1
    · rename_i ho; cases h1; exact case_deref hI ht hA (Or.inl ho) hc
    · split at h1
      · rename_i hb
        split at h1
        · rename_i L hL
          split at h1
          · cases h1
          · rename_i hr; cases h1
            exact case_deref hI ht hA (Or.inr ⟨hb, L, hL, fun hw hm => hr (by
              simp [Rules.full, hw, hm])⟩) hc
        · cases h1
      · cases h1
  | gacc g w =>
    simp only [chk1] at h1; split at h1
    · rename_i hh; cases h1; exact case_gacc hI ht hA hh hc
    · cases h1
  | gaddr p g =>
    simp only [chk1] at h1; split at h1
    · rename_i hh; cases h1; exact case_gaddr hI ht hA hh.1 hh.2 hc
    · cases h1
  | lock l =>
    simp only [chk1] at h1; split at h1
    · cases h1
    · rename_i hh; cases h1
      exact case_lock hI ht hA (by simpa using hh) hc
  | unlock l =>
    simp only [chk1] at h1; split at h1
    · cases h1
      have e : Rules.full.unlockEnds = true := rfl
      simp only [e, ite_true] at hc
      exact case_unlock hI ht hA hc
    · cases h1
  | setp j p =>
    simp only [chk1] at h1; split at h1
    · rename_i hh
      cases hp : A.v p with
      | none => simp [hp] at h1
      | some L => simp [hp] at h1; subst h1; exact case_setp hI ht hA hh.1 hh.2 hp hc
    · cases h1
  | getp p j =>
    simp only [chk1] at h1; split at h1
    · rename_i hh
      cases hj : A.v j with
      | none => simp [hj] at h1
      | some L => simp [hj] at h1; subst h1; exact case_getp hI ht hA hh.1 hh.2 hj hc
    · cases h1
  | spawn f x h =>
    simp only [chk1] at h1
    split at h1
    · rename_i F hF
      split at h1
      · rename_i pt hpar
        split at h1
        · rename_i hh
          obtain ⟨hx, hhd, -, hs⟩ := hh
          have hpt : pt = .own := hs rfl
          subst hpt
          cases h1
          have e : (Rules.full.move = true ∧ Ty.own ≠ Ty.bor) := ⟨rfl, by decide⟩
          simp only [e] at hc
          exact case_spawn hP hI ht hA hF hpar hx hhd hc
        · cases h1
      · cases h1
    · cases h1
  | join h =>
    simp only [chk1] at h1; split at h1
    · cases h1; exact case_join hI ht hA hc
    · cases h1

end cases

theorem step_ok {G : List GK} {P : List Fn}
    (hP : ∀ (g : Nat) (H : Fn), P[g]? = some H → chkList Rules.full G P H.tys Abs.entry H.body = true)
    {st : St} (hI : Inv G P st) (t : Nat) : Res G P (step G P st t) := by
  unfold step
  by_cases ht : t < st.n
  · simp only [ht, ite_true]
    split
    · exact Or.inr ⟨st, rfl, hI⟩
    · rename_i s rest hcode
      obtain ⟨A, hch, hA⟩ := hI.thr t ht
      rw [hcode] at hch
      simp only [chkList] at hch
      split at hch
      · rename_i A' h1
        exact exec1_ok hP hI ht hA h1 hch
      · cases hch
  · simp only [ht, ite_false]; exact Or.inr ⟨st, rfl, hI⟩

theorem init_inv (G : List GK) (P : List Fn) (F : Fn) (hF : P[0]? = some F)
    (hP : ∀ (g : Nat) (H : Fn), P[g]? = some H → chkList Rules.full G P H.tys Abs.entry H.body = true) :
    Inv G P (init P) := by
  refine ⟨fun t ht => ?_, fun l t h => by simp [init] at h, fun b _ => rfl,
    fun t1 t2 x1 x2 b _ _ _ _ h1 _ => by simp [init] at h1⟩
  have : t = 0 := by simp [init] at ht; omega
  subst this
  refine ⟨Abs.entry, ?_, ⟨fun l => by simp [init, Abs.entry], fun x _ => Or.inl rfl,
    fun x b L _ hl _ => by simp [init] at hl, fun p L _ _ => Or.inl rfl⟩⟩
  simp only [tys, init, hF, ite_true, Option.map_some, Option.getD_some]
  exact hP 0 F hF

/-! ## The theorem -/

/-- A program whose every body passes the checker under the full rules
never reaches UB (use after free, double free, a data race, or a write to
`const` data), under any schedule, for any number of steps. `G` gives the kind
of each global. -/
theorem thread_sound (G : List GK) (P : List Fn) (h : check Rules.full G P = true) (sched : Nat → Nat)
    (fuel : Nat) : (run G P sched fuel).isUB = false := by
  simp only [check, Bool.and_eq_true] at h
  obtain ⟨hP, hm⟩ := h
  rw [List.all_eq_true] at hP
  have hP' : ∀ (g : Nat) (H : Fn), P[g]? = some H →
      chkList Rules.full G P H.tys Abs.entry H.body = true :=
    fun _ H hg => hP H (List.mem_of_getElem? hg)
  split at hm
  case h_2 => cases hm
  rename_i F hF
  have key : ∀ k, Res G P (run G P sched k) := by
    intro k
    induction k with
    | zero => exact Or.inr ⟨_, rfl, init_inv G P F hF hP'⟩
    | succ k ih =>
      simp only [run]
      rcases ih with h | ⟨st, h, hI⟩
      · rw [h]; exact Or.inl rfl
      · rw [h]; exact step_ok hP' hI _
  rcases key fuel with h | ⟨st, h, _⟩ <;> rw [h] <;> rfl

#print axioms thread_sound

end SafeC.Thr
