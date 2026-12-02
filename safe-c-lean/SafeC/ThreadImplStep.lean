-- The step lemmas for ThreadImpl: every step of a spawned thread (start)
-- keeps the invariant and is not UB.
import SafeC.ThreadImplInv

namespace SafeC.ThrImpl

theorem upd_apply {β α : Type} [DecidableEq β] (f : β → α) (x : β) (v : α) (y : β) :
    upd f x v y = if y = x then v else f y := rfl

theorem tupd_apply {α : Type} (f : Nat → α) (x : Nat) (v : α) (y : Nat) :
    Thr.upd f x v y = if y = x then v else f y := rfl

/-- Some reachable abstract state and some ghost state fit `c`. -/
def Next (F : Nat → Int) (P : List Thr.Fn) (c : CSt) : Prop := ∃ a g, AReach P a ∧ Good F c a g

/-- A step that keeps the invariant and is not UB. -/
def SafeStep (F : Nat → Int) (P : List Thr.Fn) (o : Out) : Prop := ∃ c', o = .ok c' ∧ Next F P c'

set_option hygiene false in
/-- Closes a field of `Good` the step does not touch (they agree by defeq). -/
macro "keep" : tactic => `(tactic| first
  | exact hG.code | exact hG.acode | exact hG.wf | exact hG.pf | exact hG.vars | exact hG.hand
  | exact hG.hH1 | exact hG.hH2 | exact hG.hcur | exact hG.child | exact hG.lown | exact hG.thr
  | exact hG.freshU | exact hG.freshB | exact hG.freshJ | exact hG.blocks | exact hG.jobs
  | exact hG.calls | exact hG.got | exact hG.aAlive | exact hG.aNext | exact hG.aN | exact hG.n0)

theorem allHS_eq (g : Gh) (h : Nat) :
    allHS g h = if g.pos.handle = some h then g.pos.hs else g.hs h := rfl

/-- PF reads the calling thread's locals, the jobs it owns, dead jobs,
`hjob`, run blocks it owns, its abstract locals, and finished abstract
threads. A step of another thread keeps all of these. -/
theorem PF_mono {F : Nat → Int} {c c' : CSt} {a a' : Thr.St} {g : Gh} (p : MPos)
    (hl : c'.loc 0 = c.loc 0) (hja1 : ∀ j, c.jOwner j = 0 → c'.jAlive j = c.jAlive j)
    (hja2 : ∀ j, c.jAlive j = false → c'.jAlive j = false)
    (hjo : ∀ j, c.jOwner j = 0 → c'.jOwner j = 0) (hjn : c.jnext ≤ c'.jnext)
    (hhj : c'.hjob = c.hjob)
    (hrb : ∀ b, c.rOwner b = 0 → c.rAlive b = true →
      c'.rAlive b = true ∧ c'.rOwner b = 0 ∧ c'.rfld b = c.rfld b)
    (hal : a'.loc 0 = a.loc 0) (hao : a'.owner = a.owner) (han : a.n ≤ a'.n)
    (hac : ∀ ℓ, 0 < ℓ → a.code ℓ = [] → a'.code ℓ = [])
    (hp : PF F c a g p) : PF F c' a' g p := by
  have hfi : ∀ h j ℓ, HFi F c a h j ℓ → HFi F c' a' h j ℓ := by
    intro h j ℓ ⟨h1, h2, h3, h4, h5, h6, h7, h8⟩
    exact ⟨by rw [hl]; exact h1, hja2 j h2, by omega, by rw [hhj]; exact h4, by rw [hal]; exact h5,
      h6, by omega, hac ℓ h6 h8⟩
  have hft : ∀ h j ℓ, HFt c a h j ℓ → HFt c' a' h j ℓ := by
    intro h j ℓ ⟨h1, h2⟩; exact ⟨by rw [hhj]; exact h1, by rw [hal]; exact h2⟩
  have hsc : ∀ h x j, SC c a g h x j → SC c' a' g h x j := by
    intro h x j ⟨h1, h2, h3, h4, h5, h6, h7, h8, h9⟩
    exact ⟨by rw [hl]; exact h1, by rw [hja1 j h3]; exact h2, hjo j h3, by omega, h5, h6, h7,
      by rw [hal]; exact h8, by rw [hao]; exact h9⟩
  have hsc4 : ∀ h x j, SC4 c a g h x j → SC4 c' a' g h x j := by
    intro h x j ⟨h1, h2, h3⟩; exact ⟨hsc h x j h1, by rw [hhj]; exact h2, by rw [hl]; exact h3⟩
  have hmb : ∀ b, MB c b → MB c' b ∧ c'.rfld b = c.rfld b := by
    intro b ⟨h1, h2⟩; have := hrb b h2 h1; exact ⟨⟨this.1, this.2.1⟩, this.2.2⟩
  have hjf : ∀ h s, JF F c a h s → JF F c' a' h s := by
    intro h s ⟨h1, h2⟩
    refine ⟨fun j ℓ e => ?_, fun u b j ℓ e => ?_⟩
    · have := h1 j ℓ e; exact ⟨by rw [hl]; exact this.1, hfi _ _ _ this.2⟩
    · have := h2 u b j ℓ e; exact ⟨by rw [hl]; exact this.1, by rw [hl]; exact this.2.1, hft _ _ _ this.2.2⟩
  cases p <;> simp only [PF] at hp ⊢
  all_goals first
    | exact hsc _ _ _ hp
    | exact ⟨hsc _ _ _ hp.1, by rw [hhj]; exact hp.2⟩
    | exact hsc4 _ _ _ hp
    | exact ⟨hsc4 _ _ _ hp.1, by rw [hl]; exact hp.2⟩
    | exact ⟨hsc4 _ _ _ hp.1, by rw [hl]; exact hp.2.1, (hmb _ hp.2.2).1⟩
    | exact ⟨hsc4 _ _ _ hp.1, by rw [hl]; exact hp.2.1, (hmb _ hp.2.2.1).1,
        by rw [(hmb _ hp.2.2.1).2]; exact hp.2.2.2⟩
    | exact ⟨hsc4 _ _ _ hp.1, by rw [hl]; exact hp.2.1, (hmb _ hp.2.2.1).1,
        by rw [(hmb _ hp.2.2.1).2]; exact hp.2.2.2.1, by rw [hl]; exact hp.2.2.2.2⟩
    | exact ⟨by rw [hl]; exact hp.1, (hmb _ hp.2.1).1, by rw [hl]; exact hp.2.2.1, hfi _ _ _ hp.2.2.2.1,
        hp.2.2.2.2⟩
    | exact ⟨by rw [hl]; exact hp.1, by rw [hl]; exact hp.2.1, by rw [hl]; exact hp.2.2.1,
        hft _ _ _ hp.2.2.2.1, hp.2.2.2.2⟩
    | exact ⟨by rw [hl]; exact hp.1, by rw [hl]; exact hp.2.1, hft _ _ _ hp.2.2.1, hp.2.2.2⟩
    | exact hjf _ _ hp
    | exact hfi _ _ _ hp
    | exact ⟨by rw [hl]; exact hp.1, by rw [hl]; exact hp.2.1, hft _ _ _ hp.2.2⟩
    | exact ⟨by rw [hl]; exact hp.1, (hmb _ hp.2.1).1, by rw [(hmb _ hp.2.1).2]; exact hp.2.2.1,
        by rw [hhj]; exact hp.2.2.2⟩
    | exact ⟨by rw [hl]; exact hp.1, (hmb _ hp.2.1).1, by rw [hl]; exact hp.2.2.1, by rw [hhj]; exact hp.2.2.2⟩
    | exact ⟨by rw [hl]; exact hp.1, by rw [hhj]; exact hp.2⟩
    | trivial

/-! ## Spawned threads -/

/-- A step of a spawned thread `t` that leaves the jobs and the abstract
state alone: only its code, its locals and its own run block change. -/
theorem good_child {F : Nat → Int} {c c' : CSt} {a : Thr.St} {g : Gh} {t b j ℓ : Nat}
    (hG : Good F c a g) (hh : allHS g (g.uh t) = some (.thr t b j ℓ)) (hcf : CF F c a t b j ℓ)
    (ecode : ∀ u, u ≠ t → c'.code u = c.code u) (eloc : ∀ u, u ≠ t → c'.loc u = c.loc u)
    (erf : ∀ b', b' ≠ b → c'.rfld b' = c.rfld b')
    (e1 : c'.rAlive = c.rAlive) (e2 : c'.rOwner = c.rOwner) (e3 : c'.rnext = c.rnext)
    (e4 : c'.jAlive = c.jAlive) (e5 : c'.jOwner = c.jOwner) (e6 : c'.jnext = c.jnext)
    (e7 : c'.n = c.n) (e8 : c'.joined = c.joined) (e9 : c'.calls = c.calls) (e10 : c'.got = c.got)
    (e11 : c'.hjob = c.hjob) (hcf' : CF F c' a t b j ℓ) :
    Good F c' a g := by
  have ht0 : t ≠ 0 := by have := hcf.1; omega
  have hro := hcf.2.2.2.2.1
  constructor
  case code => rw [ecode 0 (Ne.symm ht0)]; exact hG.code
  case pf =>
    refine PF_mono _ (eloc 0 (Ne.symm ht0)) (by simp [e4]) (by simp [e4]) (by simp [e5])
      (by omega) e11 (fun b0 hb0 hb1 => ⟨by rw [e1]; exact hb1, by rw [e2]; exact hb0, erf b0 ?_⟩)
      rfl rfl (Nat.le_refl _) (fun _ _ h => h) hG.pf
    rintro rfl; omega
  case vars =>
    intro x hx; rw [eloc 0 (Ne.symm ht0), e4, e5]; exact hG.vars x hx
  case hand =>
    intro h s hs; have := hG.hand h s hs
    simp only [HF, HFi, HFt, eloc 0 (Ne.symm ht0), e4, e6, e11] at this ⊢; exact this
  case child =>
    intro h u b' j' ℓ' hh'
    obtain ⟨hc, hu⟩ := hG.child h u b' j' ℓ' hh'
    refine ⟨?_, hu⟩
    by_cases hut : u = t
    · subst hut; rw [← hu, hh] at hh'; cases hh'; exact hcf'
    · have hb : b' ≠ b := by
        rintro rfl; exact hut (hc.2.2.2.2.1.symm.trans hro)
      simp only [CF, JO, ecode u hut, eloc u hut, erf b' hb, e1, e2, e4, e5, e6, e7, e8] at hc ⊢
      exact hc
  case thr =>
    intro u h0 hn; rw [e7] at hn
    rcases hG.thr u h0 hn with h1 | h1
    · by_cases hut : u = t
      · subst hut; exact .inr ⟨_, _, _, hh⟩
      · left; rw [e8, ecode u hut]; exact h1
    · exact .inr h1
  case freshU => intro u hu; rw [e8]; rw [e7] at hu; exact hG.freshU u hu
  case freshB => intro b hb; rw [e1]; rw [e3] at hb; exact hG.freshB b hb
  case freshJ => intro j hj; rw [e4]; rw [e6] at hj; exact hG.freshJ j hj
  case blocks => intro b hb; rw [e1] at hb; exact hG.blocks b hb
  case jobs => intro j hj; rw [e4] at hj; exact hG.jobs j hj
  case calls => intro j; rw [e9, e4, e6]; exact hG.calls j
  case got => rw [e10]; exact hG.got
  case aAlive => rw [e4]; exact hG.aAlive
  case aNext => rw [e6]; exact hG.aNext
  case n0 => rw [e7]; exact hG.n0
  all_goals keep

/-- The side conditions of `good_child` for a concrete step. -/
macro "child_side" : tactic => `(tactic| first
  | rfl
  | (intro u hu; simp [CSt.set, upd_apply, hu])
  | (intro u hu; simp [upd_apply, hu]))

/-- A step of start other than the call of fn. -/
theorem child_step_local {F : Nat → Int} {P : List Thr.Fn} {c : CSt} {a : Thr.St} {g : Gh}
    {t b j ℓ : Nat} {fl : Bool} (hA : AReach P a) (hG : Good F c a g) (htn : t < c.n)
    (hh : allHS g (g.uh t) = some (.thr t b j ℓ)) (hcf : CF F c a t b j ℓ)
    (hc : c.code t ≠ startCode.drop 3) : SafeStep F P (step F fl c t) := by
  have hcf0 := hcf
  obtain ⟨hu0, hun, hjd, hra, hro, hAr, hjn, hl0, hln, hcase⟩ := hcf
  have ht0 : t ≠ 0 := by omega
  rcases hcase with ⟨hc1 | hc1, hjob, hjo⟩ | ⟨hc1 | hc1, hJ, hjo⟩ | ⟨hc1, hY, hdead, hal⟩ |
    ⟨hc1, hres, hdead, hal⟩
  · simp only [SafeStep, step, htn, ite_true, hc1, startCode, exec, hAr, CSt.acc, hra, hro]
    refine ⟨_, rfl, a, g, hA, good_child hG hh hcf0 ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?hcf⟩
    case hcf =>
      simp only [CF, JO, CSt.set, upd_apply, ite_true] at hjo ⊢
      refine ⟨hu0, hun, hjd, hra, hro, by simp [hAr], hjn, hl0, hln, .inl ⟨.inr (by simp [startCode]), hjob, hjo⟩⟩
    all_goals child_side
  · simp only [SafeStep, step, htn, ite_true, hc1, startCode, List.drop, exec, hAr, CSt.acc, hra, hro]
    refine ⟨_, rfl, a, g, hA, good_child hG hh hcf0 ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?hcf⟩
    case hcf =>
      simp only [CF, JO, CSt.set, upd_apply, ite_true] at hjo ⊢
      refine ⟨hu0, hun, hjd, hra, hro, by simp [hAr], hjn, hl0, hln, .inr (.inl ⟨.inl (by simp [startCode]), by simp [hjob], hjo⟩)⟩
    all_goals child_side
  · simp only [SafeStep, step, htn, ite_true, hc1, startCode, List.drop, exec, hAr, CSt.acc, hra, hro]
    refine ⟨_, rfl, a, g, hA, good_child hG hh hcf0 ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?hcf⟩
    case hcf =>
      simp only [CF, JO, upd_apply, ite_true] at hjo ⊢
      refine ⟨hu0, hun, hjd, hra, hro, by simp [hAr], hjn, hl0, hln, .inr (.inl ⟨.inr (by simp [startCode]), by simp [hJ], hjo⟩)⟩
    all_goals child_side
  · exact absurd hc1 hc
  · simp only [SafeStep, step, htn, ite_true, hc1, startCode, List.drop, exec, hAr, CSt.acc, hra, hro]
    refine ⟨_, rfl, a, g, hA, good_child hG hh hcf0 ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?hcf⟩
    case hcf =>
      simp only [CF, JO, upd_apply, ite_true]
      refine ⟨hu0, hun, hjd, hra, hro, hAr, hjn, hl0, hln, .inr (.inr (.inr ⟨by simp, by simp [hY], hdead, hal⟩))⟩
    all_goals child_side
  · simp only [SafeStep, step, htn, ite_true, hc1]
    exact ⟨_, rfl, a, g, hA, hG⟩

/-- The abstract `free(_Take(p))` of a spawned worker. -/
theorem abs_free {P : List Thr.Fn} {a : Thr.St} {ℓ j : Nat} (hn : ℓ < a.n)
    (hc : a.code ℓ = [.free 0]) (hl : a.loc ℓ 0 = .ptr j) (hal : a.alive j = true)
    (ho : a.owner j = ℓ) :
    Thr.step [] P a ℓ =
      .ok (({ a with code := Thr.upd a.code ℓ [], alive := Thr.upd a.alive j false } : Thr.St).setLoc ℓ 0 .null) := by
  simp [Thr.step, Thr.exec1, hn, hc, hl, hal, ho]

/-- The abstract `thread_join` of a thread that has finished. -/
theorem abs_join {P : List Thr.Fn} {a : Thr.St} {k ℓ : Nat} {rest : List Thr.Stmt} (hn : 0 < a.n)
    (hc : a.code 0 = .join k :: rest) (hl : a.loc 0 k = .tid ℓ) (hℓ : ℓ ≠ 0) (hd : a.code ℓ = []) :
    Thr.step [] P a 0 = .ok { a with code := Thr.upd a.code 0 rest } := by
  simp [Thr.step, Thr.exec1, hn, hc, hl, tupd_apply, hℓ, hd]

/-- Two handles with the same pthread are the same handle. -/
theorem Good.thr_inj {F : Nat → Int} {c : CSt} {a : Thr.St} {g : Gh} (hG : Good F c a g)
    {h u b j ℓ : Nat} (hh : allHS g h = some (.thr u b j ℓ)) : g.uh u = h := (hG.child _ _ _ _ _ hh).2

/-- Abstract threads of two handles: different handles, different threads. -/
theorem Good.l_ne {F : Nat → Int} {c : CSt} {a : Thr.St} {g : Gh} (hG : Good F c a g)
    {h h' : Nat} {s s' : HS} (hh : allHS g h = some s) (hh' : allHS g h' = some s') (hne : h ≠ h') :
    s.ℓ ≠ s'.ℓ := by
  intro e; apply hne; rw [← hG.lown h s hh, ← hG.lown h' s' hh', e]

/-- The abstract `thread_spawn(&h, worker, _Take(x))` by the calling thread. -/
theorem abs_spawn {prog : List COp} {a : Thr.St} {y k : Nat} {rest : List Thr.Stmt} (hn : 0 < a.n)
    (hc : a.code 0 = .spawn 1 y k :: rest) :
    ∃ a', Thr.step [] (absProg prog) a 0 = .ok a' ∧ a'.code 0 = rest ∧ a'.code a.n = [.free 0] ∧
      (∀ ℓ, ℓ ≠ 0 → ℓ ≠ a.n → a'.code ℓ = a.code ℓ) ∧ a'.loc 0 k = .tid a.n ∧
      (∀ z, z ≠ y → z ≠ k → a'.loc 0 z = a.loc 0 z) ∧ a'.loc a.n 0 = a.loc 0 y ∧
      (∀ ℓ, ℓ ≠ 0 → ℓ ≠ a.n → a'.loc ℓ = a.loc ℓ) ∧
      a'.owner = (fun b => if a.loc 0 y = .ptr b then a.n else a.owner b) ∧ a'.alive = a.alive ∧
      a'.next = a.next ∧ a'.n = a.n + 1 := by
  have h0 : a.n ≠ 0 := by omega
  refine ⟨_, by simp [Thr.step, Thr.exec1, hn, hc, absProg, workerF]; rfl, ?_⟩
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;> (try intros) <;>
    simp_all [Thr.St.setLoc, tupd_apply, Ne.symm h0]

/-- Every handle's abstract thread exists. -/
theorem Good.l_lt {F : Nat → Int} {c : CSt} {a : Thr.St} {g : Gh} (hG : Good F c a g)
    {h : Nat} {s : HS} (hh : allHS g h = some s) : 0 < s.ℓ ∧ s.ℓ < a.n := by
  cases s with
  | thr u b j ℓ => have := (hG.child _ _ _ _ _ hh).1; exact ⟨this.2.2.2.2.2.2.2.1, this.2.2.2.2.2.2.2.2.1⟩
  | inl j ℓ =>
    simp only [HS.ℓ]
    unfold allHS at hh; split at hh
    · have hpf := hG.pf
      rcases hp : g.pos <;> rw [hp] at hh hpf <;> simp [MPos.hs] at hh <;> subst_vars <;>
        simp [PF, JF, HFi] at hpf <;> omega
    · have := ((hG.hand _ _ hh).1 _ _ rfl).2; simp only [HFi] at this; omega

/-- start's `fn(_Take(r->job))`: the job dies, the abstract worker frees it. -/
theorem child_step_call {F : Nat → Int} {P : List Thr.Fn} {c : CSt} {a : Thr.St} {g : Gh}
    {t b j ℓ : Nat} {fl : Bool} (hA : AReach P a) (hG : Good F c a g) (htn : t < c.n)
    (hh : allHS g (g.uh t) = some (.thr t b j ℓ)) (hcf : CF F c a t b j ℓ)
    (hc : c.code t = startCode.drop 3) : SafeStep F P (step F fl c t) := by
  obtain ⟨hu0, hun, hjd, hra, hro, hAr, hjn, hl0, hln, hcase⟩ := hcf
  have ht0 : (0 : Nat) ≠ t := by omega
  have hl0' : (0 : Nat) ≠ ℓ := by omega
  obtain ⟨hJ, jal, jow, jac, jal0, jow0⟩ : c.loc t J = .job j ∧ JO c a t j ℓ := by
    rcases hcase with ⟨hc1 | hc1, -, -⟩ | ⟨-, h1, h2⟩ | ⟨hc1, -⟩ | ⟨hc1, -⟩ <;>
      first | exact ⟨h1, h2⟩ | (rw [hc] at hc1; simp [startCode] at hc1)
  have hlt : g.lh ℓ = g.uh t := hG.lown _ _ hh
  simp only [SafeStep, step, htn, ite_true, hc, startCode, List.drop, exec, hJ, jal, jow]
  refine ⟨_, rfl, _, g, AReach.step ℓ hA (abs_free hln jac jal0 (by rw [hG.aAlive]; exact jal) jow0), ?_⟩
  have hjv : ∀ j', c.jOwner j' ≠ t → j' ≠ j := by rintro j' h rfl; exact h jow
  constructor
  case code => simp only [CSt.set, upd_apply, ht0, ite_false]; exact hG.code
  case acode => simp only [Thr.St.setLoc, tupd_apply, hl0', ite_false]; exact hG.acode
  case pf =>
    refine PF_mono (c := c) (a := a) _ (by simp [CSt.set, upd_apply, ht0]) ?_ ?_ (fun _ h => h) (Nat.le_refl _) rfl
      (fun b h1 h2 => ⟨h2, h1, rfl⟩) (by simp [Thr.St.setLoc, tupd_apply, hl0']) rfl (Nat.le_refl _)
      ?_ hG.pf
    · intro j' h; have := hjv j' (by omega); simp [CSt.set, upd_apply, this]
    · intro j' h; simp only [CSt.set, upd_apply]; split <;> simp_all
    · intro ℓ' _ h; simp only [Thr.St.setLoc, tupd_apply]; split <;> simp_all
  case vars =>
    intro x hx; obtain ⟨h1, h2, h3, h4, h5, h6⟩ := hG.vars x hx
    have := hjv (g.jv x) (by omega)
    simp only [CSt.set, Thr.St.setLoc, upd_apply, tupd_apply, ht0, hl0', this, ite_false]
    exact ⟨h1, h2, h3, h4, h5, h6⟩
  case hand =>
    intro h s hs; obtain ⟨h1, h2⟩ := hG.hand h s hs
    refine ⟨fun j' ℓ' e => ?_, fun u b' j' ℓ' e => ?_⟩
    · obtain ⟨r1, r2, r3, r4, r5, r6, r7, r8, r9⟩ := h1 j' ℓ' e
      simp only [HFi, CSt.set, Thr.St.setLoc, upd_apply, tupd_apply, ht0, hl0', ite_false]
      refine ⟨r1, r2, ?_, r4, r5, r6, r7, r8, ?_⟩
      · split <;> simp_all
      · split <;> simp_all
    · obtain ⟨r1, r2, r3, r4⟩ := h2 u b' j' ℓ' e
      simp only [HFt, CSt.set, Thr.St.setLoc, upd_apply, tupd_apply, ht0, hl0', ite_false]
      exact ⟨r1, r2, r3, r4⟩
  case child =>
    intro h u b' j' ℓ' hh'
    have hu := hG.thr_inj hh'
    refine ⟨?_, hu⟩
    by_cases hut : u = t
    · subst hut; rw [← hu, hh] at hh'; cases hh'
      simp only [CF, CSt.set, Thr.St.setLoc, upd_apply, tupd_apply, ite_true]
      exact ⟨hu0, hun, hjd, hra, hro, by simp [hAr], hjn, hl0, hln,
        .inr (.inr (.inl ⟨by simp [startCode], by simp, by simp, by simp⟩))⟩
    · have hne : h ≠ g.uh t := by rintro rfl; rw [hh] at hh'; cases hh'; exact hut rfl
      have hℓ : ℓ' ≠ ℓ := hG.l_ne hh' hh hne
      obtain ⟨q1, q2, q3, q4, q5, q6, q7, q8, q9, q10⟩ := (hG.child _ _ _ _ _ hh').1
      simp only [CF, JO, CSt.set, Thr.St.setLoc, upd_apply, tupd_apply, hut, hℓ, ite_false]
      refine ⟨q1, q2, q3, q4, q5, q6, q7, q8, q9, ?_⟩
      simp only [JO] at q10
      rcases q10 with ⟨x1, x2, x3, x4, x5, x6, x7⟩ | ⟨x1, x2, x3, x4, x5, x6, x7⟩ | ⟨x1, x2, x3, x4⟩ |
        ⟨x1, x2, x3, x4⟩
      · have := hjv j' (by omega); simp only [this, ite_false]; exact .inl ⟨x1, x2, x3, x4, x5, x6, x7⟩
      · have := hjv j' (by omega); simp only [this, ite_false]; exact .inr (.inl ⟨x1, x2, x3, x4, x5, x6, x7⟩)
      · exact .inr (.inr (.inl ⟨x1, x2, by split <;> simp_all, x4⟩))
      · exact .inr (.inr (.inr ⟨x1, x2, by split <;> simp_all, x4⟩))
  case thr =>
    intro u h0 hn
    rcases hG.thr u h0 hn with h1 | h1
    · by_cases hut : u = t
      · subst hut; exact .inr ⟨_, _, _, hh⟩
      · left; simp only [CSt.set, upd_apply, hut, ite_false]; exact h1
    · exact .inr h1
  case freshJ =>
    intro j' hj'; simp only [CSt.set, upd_apply]; split
    · rfl
    · exact hG.freshJ j' hj'
  case jobs =>
    intro j' hj'; simp only [CSt.set, upd_apply] at hj'; split at hj'
    · simp at hj'
    · exact hG.jobs j' hj'
  case calls =>
    intro j'; have := hG.calls j'; simp only [CSt.set, upd_apply]
    split
    · subst_vars; simp only [jal, true_or, ite_true] at this; simp [this]; omega
    · exact this
  case aAlive =>
    funext j'; simp only [CSt.set, Thr.St.setLoc, upd_apply, tupd_apply, hG.aAlive]
  all_goals keep

end SafeC.ThrImpl
