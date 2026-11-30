-- The step lemmas for ThreadImpl's calling thread: every instruction of
-- spawn and join, and the client's own, keeps the invariant and is not UB.
import SafeC.ThreadImplStep

namespace SafeC.ThrImpl

theorem Nat.eq_or_ne (a b : Nat) : a = b ∨ a ≠ b := by omega

theorem allHS_pos {g : Gh} {p' : MPos} (hh : p'.handle = g.pos.handle) (hhs : p'.hs = g.pos.hs)
    (h : Nat) : allHS { g with pos := p' } h = allHS g h := by
  simp only [allHS, hh, hhs]

/-- A step of the calling thread inside one op that changes only its own
locals and code, the fields of run blocks it owns, `hjob` of the current
handle, and `got` (keeping it right), and moves to a position with the same
handle, thread, block and job. -/
theorem good_t0 {F : Nat → Int} {c c' : CSt} {a : Thr.St} {g : Gh} (p' : MPos)
    (hG : Good F c a g)
    (ecode : c'.code 0 = p'.code ++ expand g.ops) (ecode' : ∀ u, u ≠ 0 → c'.code u = c.code u)
    (eloc : ∀ u, u ≠ 0 → c'.loc u = c.loc u)
    (ejob : ∀ y, g.J y = true → c'.loc 0 (.job y) = c.loc 0 (.job y))
    (ehnd : ∀ h, g.hs h ≠ none → c'.loc 0 (.run h) = c.loc 0 (.run h) ∧
      c'.loc 0 (.id h) = c.loc 0 (.id h) ∧ c'.loc 0 (.res h) = c.loc 0 (.res h) ∧ c'.hjob h = c.hjob h)
    (erf : ∀ b, c.rOwner b ≠ 0 → c'.rfld b = c.rfld b)
    (e1 : c'.rAlive = c.rAlive) (e2 : c'.rOwner = c.rOwner) (e3 : c'.rnext = c.rnext)
    (e4 : c'.jAlive = c.jAlive) (e5 : c'.jOwner = c.jOwner) (e6 : c'.jnext = c.jnext)
    (e7 : c'.n = c.n) (e8 : c'.joined = c.joined) (e9 : c'.calls = c.calls)
    (egot : ∀ j v, c'.got j = some v → v = F j)
    (hh : p'.handle = g.pos.handle) (hhs : p'.hs = g.pos.hs) (hb : p'.blk = g.pos.blk)
    (hj : p'.job = g.pos.job) (hap : p'.apre = g.pos.apre) (hsp : p'.spawnH = g.pos.spawnH)
    (hpf : PF F c' a g p') :
    Good F c' a { g with pos := p' } := by
  have hA := allHS_pos hh hhs
  constructor
  case code => exact ecode
  case acode => show a.code 0 = p'.apre ++ _; rw [hap]; exact hG.acode
  case pf => exact hpf
  case vars =>
    intro x hx; rw [ejob x hx, e4, e5]; exact hG.vars x hx
  case hand =>
    intro h s hs
    obtain ⟨r1, r2, r3, r4⟩ := ehnd h (by rw [hs]; simp)
    have := hG.hand h s hs
    simp only [HF, HFi, HFt, r1, r2, r3, r4, e4, e6] at this ⊢; exact this
  case hH2 => intro h hH; rw [hsp]; exact hG.hH2 h hH
  case hcur => intro h e; exact hG.hcur h (hh ▸ e)
  case child =>
    intro h u b j ℓ e; rw [hA] at e
    obtain ⟨hc, hu⟩ := hG.child h u b j ℓ e
    refine ⟨?_, hu⟩
    have hu0 : u ≠ 0 := by have := hc.1; omega
    have hb : c.rOwner b ≠ 0 := by rw [hc.2.2.2.2.1]; exact hu0
    simp only [CF, JO, ecode' u hu0, eloc u hu0, erf b hb, e1, e2, e4, e5, e6, e7, e8] at hc ⊢
    exact hc
  case lown => intro h s e; rw [hA] at e; exact hG.lown h s e
  case thr =>
    intro u h0 hn; rw [e7] at hn
    have hu0 : u ≠ 0 := by omega
    rcases hG.thr u h0 hn with h1 | h1
    · left; rw [e8, ecode' u hu0]; exact h1
    · right; rw [hA]; exact h1
  case freshU => intro u hu; rw [e8]; rw [e7] at hu; exact hG.freshU u hu
  case freshB => intro b hb; rw [e1]; rw [e3] at hb; exact hG.freshB b hb
  case freshJ => intro j hj; rw [e4]; rw [e6] at hj; exact hG.freshJ j hj
  case blocks =>
    intro b hb'; rw [e1] at hb'
    rcases hG.blocks b hb' with ⟨h, u, j, ℓ, e⟩ | e
    · left; exact ⟨h, u, j, ℓ, by rw [hA]; exact e⟩
    · right; show p'.blk = _; rw [hb]; exact e
  case jobs =>
    intro j hj'; rw [e4] at hj'
    rcases hG.jobs j hj' with e | e | ⟨h, u, b, ℓ, e⟩
    · exact .inl e
    · right; left; show p'.job = _; rw [hj]; exact e
    · right; right; exact ⟨h, u, b, ℓ, by rw [hA]; exact e⟩
  case calls => intro j; rw [e9, e4, e6]; exact hG.calls j
  case got => exact egot
  case aAlive => rw [e4]; exact hG.aAlive
  case aNext => rw [e6]; exact hG.aNext
  case n0 => rw [e7]; exact hG.n0
  all_goals keep

/-- A step of the calling thread that may free a run block it owns, may take
one abstract step of the calling thread that moves nothing (a join), and
leaves every handle's thread where it was (`allHS`). The parts that differ
per step are hypotheses. -/
theorem good_gen2 {F : Nat → Int} {c c' : CSt} {a a' : Thr.St} {g g' : Gh}
    (hG : Good F c a g)
    (ecode' : ∀ u, u ≠ 0 → c'.code u = c.code u) (eloc : ∀ u, u ≠ 0 → c'.loc u = c.loc u)
    (erf : ∀ b, c.rOwner b ≠ 0 → c'.rfld b = c.rfld b)
    (era : ∀ b, c.rOwner b ≠ 0 → c'.rAlive b = c.rAlive b)
    (era' : ∀ b, c'.rAlive b = true → c.rAlive b = true)
    (e2 : c'.rOwner = c.rOwner) (e3 : c'.rnext = c.rnext)
    (e4 : c'.jAlive = c.jAlive) (e5 : c'.jOwner = c.jOwner) (e6 : c'.jnext = c.jnext)
    (e7 : c'.n = c.n) (e8 : c'.joined = c.joined) (e9 : c'.calls = c.calls)
    (egot : ∀ j v, c'.got j = some v → v = F j)
    (ea1 : ∀ ℓ, ℓ ≠ 0 → a'.code ℓ = a.code ℓ) (ea2 : a'.loc = a.loc) (ea3 : a'.owner = a.owner)
    (ea4 : a'.n = a.n) (ea5 : a'.alive = a.alive) (ea6 : a'.next = a.next)
    (hvars : ∀ x, g'.J x = true → c'.loc 0 (.job x) = .job (g'.jv x) ∧ c'.jAlive (g'.jv x) = true ∧
      c'.jOwner (g'.jv x) = 0 ∧ a'.loc 0 (2 * x) = .ptr (g'.jv x) ∧ a'.owner (g'.jv x) = 0 ∧
      g'.jx (g'.jv x) = x)
    (hjv : ∀ j x, c.jAlive j = true → g.J x = true → g.jv x = j →
      (∃ x, g'.J x = true ∧ g'.jv x = j) ∨ g'.pos.job = some j)
    (guh : g'.uh = g.uh)
    (glh : g'.lh = g.lh) (hAll1 : ∀ h s, allHS g' h = some s → allHS g h = some s)
    (hAll2 : ∀ h u b j ℓ, allHS g h = some (.thr u b j ℓ) → allHS g' h = some (.thr u b j ℓ))
    (hcode : c'.code 0 = g'.pos.code ++ expand g'.ops)
    (hacode : a'.code 0 = g'.pos.apre ++ g'.ops.map trans)
    (hwf : WF g'.J g'.H g'.ops) (hpf : PF F c' a' g' g'.pos)
    (hhand : ∀ h s, g'.hs h = some s → HF F c' a' h s)
    (hH1 : ∀ h, g'.hs h ≠ none → g'.H h = true)
    (hH2 : ∀ h, g'.H h = true → g'.hs h ≠ none ∨ g'.pos.spawnH = some h)
    (hcur : ∀ h, g'.pos.handle = some h → g'.hs h = none)
    (hblk : ∀ b, c'.rAlive b = true → g.pos.blk = some b → g'.pos.blk = some b)
    (hjb : ∀ j, c.jAlive j = true → g.pos.job = some j → g'.pos.job = some j) :
    Good F c' a' g' := by
  constructor
  case code => exact hcode
  case acode => exact hacode
  case wf => exact hwf
  case pf => exact hpf
  case vars =>
    exact hvars
  case hand => exact hhand
  case hH1 => exact hH1
  case hH2 => exact hH2
  case hcur => exact hcur
  case child =>
    intro h u b j ℓ e; replace e := hAll1 _ _ e
    obtain ⟨hc, hu⟩ := hG.child h u b j ℓ e
    refine ⟨?_, by rw [guh]; exact hu⟩
    have hu0 : u ≠ 0 := by have := hc.1; omega
    have hb : c.rOwner b ≠ 0 := by rw [hc.2.2.2.2.1]; exact hu0
    have hl0 : ℓ ≠ 0 := by have := hc.2.2.2.2.2.2.2.1; omega
    simp only [CF, JO, ecode' u hu0, eloc u hu0, erf b hb, era b hb, e2, e4, e5, e6, e7, e8,
      ea1 ℓ hl0, ea2, ea3, ea4] at hc ⊢
    exact hc
  case lown => intro h s e; rw [glh]; exact hG.lown h s (hAll1 _ _ e)
  case thr =>
    intro u h0 hn; rw [e7] at hn
    have hu0 : u ≠ 0 := by omega
    rcases hG.thr u h0 hn with h1 | h1
    · left; rw [e8, ecode' u hu0]; exact h1
    · right; rw [guh]; obtain ⟨b, j, ℓ, e⟩ := h1; exact ⟨b, j, ℓ, hAll2 _ _ _ _ _ e⟩
  case freshU => intro u hu; rw [e8]; rw [e7] at hu; exact hG.freshU u hu
  case freshB =>
    intro b hb; rw [e3] at hb; have := hG.freshB b hb
    cases h : c'.rAlive b
    · rfl
    · rw [era' b h] at this; cases this
  case freshJ => intro j hj; rw [e4]; rw [e6] at hj; exact hG.freshJ j hj
  case blocks =>
    intro b hb'
    rcases hG.blocks b (era' b hb') with ⟨h, u, j, ℓ, e⟩ | e
    · left; exact ⟨h, u, j, ℓ, hAll2 _ _ _ _ _ e⟩
    · right; exact hblk b hb' e
  case jobs =>
    intro j hj'; rw [e4] at hj'
    rcases hG.jobs j hj' with ⟨x, e1, e2⟩ | e | ⟨h, u, b, ℓ, e⟩
    · exact (hjv j x hj' e1 e2).elim .inl (fun e => .inr (.inl e))
    · right; left; exact hjb j hj' e
    · right; right; exact ⟨h, u, b, ℓ, hAll2 _ _ _ _ _ e⟩
  case calls => intro j; rw [e9, e4, e6]; exact hG.calls j
  case got => exact egot
  case aAlive => rw [e4, ea5]; exact hG.aAlive
  case aNext => rw [e6, ea6]; exact hG.aNext
  case aN => rw [ea4]; exact hG.aN
  case n0 => rw [e7]; exact hG.n0

/-- `good_gen2` for a step that leaves the job variables alone. -/
theorem good_gen {F : Nat → Int} {c c' : CSt} {a a' : Thr.St} {g g' : Gh}
    (hG : Good F c a g)
    (ecode' : ∀ u, u ≠ 0 → c'.code u = c.code u) (eloc : ∀ u, u ≠ 0 → c'.loc u = c.loc u)
    (erf : ∀ b, c.rOwner b ≠ 0 → c'.rfld b = c.rfld b)
    (era : ∀ b, c.rOwner b ≠ 0 → c'.rAlive b = c.rAlive b)
    (era' : ∀ b, c'.rAlive b = true → c.rAlive b = true)
    (e2 : c'.rOwner = c.rOwner) (e3 : c'.rnext = c.rnext)
    (e4 : c'.jAlive = c.jAlive) (e5 : c'.jOwner = c.jOwner) (e6 : c'.jnext = c.jnext)
    (e7 : c'.n = c.n) (e8 : c'.joined = c.joined) (e9 : c'.calls = c.calls)
    (egot : ∀ j v, c'.got j = some v → v = F j)
    (ea1 : ∀ ℓ, ℓ ≠ 0 → a'.code ℓ = a.code ℓ) (ea2 : a'.loc = a.loc) (ea3 : a'.owner = a.owner)
    (ea4 : a'.n = a.n) (ea5 : a'.alive = a.alive) (ea6 : a'.next = a.next)
    (gJ : g'.J = g.J) (gjv : g'.jv = g.jv) (gjx : g'.jx = g.jx) (guh : g'.uh = g.uh)
    (glh : g'.lh = g.lh) (hAll1 : ∀ h s, allHS g' h = some s → allHS g h = some s)
    (hAll2 : ∀ h u b j ℓ, allHS g h = some (.thr u b j ℓ) → allHS g' h = some (.thr u b j ℓ))
    (ejob : ∀ y, g.J y = true → c'.loc 0 (.job y) = c.loc 0 (.job y))
    (hcode : c'.code 0 = g'.pos.code ++ expand g'.ops)
    (hacode : a'.code 0 = g'.pos.apre ++ g'.ops.map trans)
    (hwf : WF g'.J g'.H g'.ops) (hpf : PF F c' a' g' g'.pos)
    (hhand : ∀ h s, g'.hs h = some s → HF F c' a' h s)
    (hH1 : ∀ h, g'.hs h ≠ none → g'.H h = true)
    (hH2 : ∀ h, g'.H h = true → g'.hs h ≠ none ∨ g'.pos.spawnH = some h)
    (hcur : ∀ h, g'.pos.handle = some h → g'.hs h = none)
    (hblk : ∀ b, c'.rAlive b = true → g.pos.blk = some b → g'.pos.blk = some b)
    (hjb : ∀ j, c.jAlive j = true → g.pos.job = some j → g'.pos.job = some j) :
    Good F c' a' g' :=
  good_gen2 hG ecode' eloc erf era era' e2 e3 e4 e5 e6 e7 e8 e9 egot ea1 ea2 ea3 ea4 ea5 ea6
    (fun x hx => by
      rw [gJ] at hx; rw [ejob x hx, e4, e5, ea2, ea3, gjv, gjx]; exact hG.vars x hx)
    (fun j x _ e1 e2 => .inl ⟨x, by rw [gJ]; exact e1, by rw [gjv]; exact e2⟩)
    guh glh hAll1 hAll2 hcode hacode hwf hpf hhand hH1 hH2 hcur hblk hjb

theorem step0_eq {F : Nat → Int} {fl : Bool} {c : CSt} {i : Instr} {rest : List Instr} (hn : 0 < c.n)
    (hc : c.code 0 = i :: rest) :
    step F fl c 0 = exec F fl c { c with code := upd c.code 0 rest } 0 i := by
  simp [step, hn, hc]

set_option hygiene false in
/-- The side conditions of `good_t0` for a concrete step on handle `h`. -/
macro "t0_side" : tactic => `(tactic| first
  | rfl
  | (intro u hu; simp [CSt.set, upd_apply, hu]; done)
  | (intro _ _; simp [CSt.set, upd_apply]; done)
  | (intro _ _; rfl)
  | exact hG.got
  | (intro h' hh'; have hne : h' ≠ h := fun e => hh' (e ▸ hG.hcur h rfl);
     simp [CSt.set, upd_apply, hne]; done)
  | (simp [CSt.set, upd_apply, MPos.code, spawnTail, thrCode, okCode, badCode, inlCode, joinCode,
      jinCode, jthCode]; done)
  | (simp only [PF, SC, SC4, MB, HFi, HFt, JF]; simp [CSt.set, upd_apply, hpf]; done)
  | (intro y hy; have : y ≠ x := by rintro rfl; simp_all
     simp [CSt.set, upd_apply, this]; done)
  | (intro y hy; have : y ≠ b := by rintro rfl; simp_all
     simp [upd_apply, this]; done)
  | (simp only [PF, JF, HFi, HFt, CSt.set]; simpa [upd_apply] using hpf))

set_option hygiene false in
/-- A step of the calling thread that `good_t0` covers, moving to `p'`. -/
macro "loc0 " p:term : tactic => `(tactic| (
  have hpf := hG.pf
  simp [PF, SC, SC4, MB, HFi, HFt, JF] at hpf
  rw [step0_eq hG.n0 (by rw [hG.code]; rfl)]
  try simp only [exec, CSt.acc, hpf, isZero, ite_true, true_and]
  refine ⟨_, rfl, a, _, hA, good_t0 $p hG ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_ ?_
    ?_ ?_⟩
  all_goals t0_side))

set_option hygiene false in
/-- The side conditions of `good_gen` that hold for every step using it. -/
macro "gen_side" : tactic => `(tactic| first
  | rfl
  | exact hG.wf | exact hG.acode | trivial
  | exact hG.got
  | (intro u hu; simp [CSt.set, upd_apply, hu]; done)
  | (intro _ _; rfl)
  | (intro _ _; simp [CSt.set, upd_apply]; done)
  | (intro _ e; cases e)
  | (intro _ _ e; cases e)
  | (simp [CSt.set, upd_apply, MPos.code, spawnTail, thrCode, okCode, badCode, inlCode, joinCode,
      jinCode, jthCode]; done))

section
variable {F : Nat → Int} {prog : List COp} {c : CSt} {a : Thr.St} {fl : Bool} {ops : List COp}
  {J H : Nat → Bool} {jv jx uh lh : Nat → Nat} {hs : Nat → Option HS}

/-- Spawn's last step, `t->run = r`: the handle now has its thread. -/
theorem st_o2 {h j u b ℓ : Nat} (hA : AReach (absProg prog) a)
    (hG : Good F c a ⟨ops, .o2 h j u b ℓ, J, H, jv, jx, hs, uh, lh⟩) :
    SafeStep F (absProg prog) (step F fl c 0) := by
  have hpf : PF F c a _ (.o2 h j u b ℓ) := hG.pf
  simp only [PF, HFt] at hpf
  obtain ⟨p1, p2, ⟨p3, p4⟩, p5⟩ := hpf
  have hc : hs h = none := hG.hcur h rfl
  have hall : ∀ h', allHS ⟨ops, .bnd, J, H, jv, jx, upd hs h (some (.thr u b j ℓ)), uh, lh⟩ h' =
      allHS ⟨ops, .o2 h j u b ℓ, J, H, jv, jx, hs, uh, lh⟩ h' := by
    intro h'; rcases Nat.eq_or_ne h' h with rfl | e
    · simp [allHS, MPos.handle, MPos.hs, upd_apply, *]
    · simp [allHS, MPos.handle, upd_apply, e, Ne.symm e]
  rw [step0_eq hG.n0 (by rw [hG.code]; rfl)]
  refine ⟨_, rfl, a, ⟨ops, .bnd, J, H, jv, jx, upd hs h (some (.thr u b j ℓ)), uh, lh⟩, hA, ?_⟩
  apply good_gen hG
  case hAll1 => intro h' s e; rwa [hall] at e
  case hAll2 => intro h' _ _ _ _ e; rwa [hall]
  case hhand =>
    intro h' s e; rcases Nat.eq_or_ne h' h with rfl | hne
    · simp [upd_apply] at e; subst e; simp [HF, HFt, CSt.set, upd_apply, p1, p2, p3, p4]; intros; omega
    · simp [upd_apply, hne] at e; have := hG.hand h' s e
      simpa [HF, HFi, HFt, CSt.set, upd_apply, hne] using this
  case hH1 =>
    intro h' e; rcases Nat.eq_or_ne h' h with rfl | hne
    · exact p5
    · simp [upd_apply, hne] at e; exact hG.hH1 h' (by simp [e])
  case hH2 =>
    intro h' e; rcases Nat.eq_or_ne h' h with rfl | hne
    · simp [upd_apply]
    · rcases hG.hH2 h' e with e' | e'
      · simp [upd_apply, hne, e']
      · simp [MPos.spawnH] at e'; exact absurd e'.symm hne
  all_goals gen_side

/-- Join's ghost step: what it returned is fn's result for the job. -/
theorem st_jg {h d j : Nat} (hA : AReach (absProg prog) a)
    (hG : Good F c a ⟨ops, .jg h d j, J, H, jv, jx, hs, uh, lh⟩) :
    SafeStep F (absProg prog) (step F fl c 0) := by
  have hpf : PF F c a _ (.jg h d j) := hG.pf
  obtain ⟨p1, p2⟩ := hpf
  have hc : hs h = none := hG.hcur h rfl
  have hall : ∀ h', allHS ⟨ops, .bnd, J, H, jv, jx, hs, uh, lh⟩ h' =
      allHS ⟨ops, .jg h d j, J, H, jv, jx, hs, uh, lh⟩ h' := by
    intro h'; rcases Nat.eq_or_ne h' h with rfl | e
    · simp [allHS, MPos.handle, MPos.hs, *]
    · simp [allHS, MPos.handle, Ne.symm e]
  rw [step0_eq hG.n0 (by rw [hG.code]; rfl)]
  simp only [exec, p1]
  refine ⟨_, rfl, a, ⟨ops, .bnd, J, H, jv, jx, hs, uh, lh⟩, hA, ?_⟩
  apply good_gen hG
  case egot =>
    intro j' v e; simp only [upd_apply] at e; split at e
    · cases e; subst_vars; rfl
    · exact hG.got _ _ e
  case hAll1 => intro h' s e; rwa [hall] at e
  case hAll2 => intro h' _ _ _ _ e; rwa [hall]
  case hhand => intro h' s e; have := hG.hand h' s e; exact this
  case hH1 => exact hG.hH1
  case hH2 =>
    intro h' e; rcases hG.hH2 h' e with e' | e'
    · exact .inl e'
    · simp [MPos.spawnH] at e'
  all_goals gen_side

/-- Join's first step, `r = _Take(t->run)` (the read half). -/
theorem st_join0 {h d : Nat} (hA : AReach (absProg prog) a)
    (hG : Good F c a ⟨.join h d :: ops, .bnd, J, H, jv, jx, hs, uh, lh⟩) :
    SafeStep F (absProg prog) (step F fl c 0) := by
  have hwf := hG.wf
  simp only [WF] at hwf
  obtain ⟨hHh, hwf⟩ := hwf
  obtain ⟨s, hs1⟩ : ∃ s, hs h = some s := by
    rcases hG.hH2 h hHh with e | e
    · exact Option.ne_none_iff_exists'.1 e
    · cases e
  have hall : ∀ h', allHS ⟨ops, .j1 h d s, J, upd H h false, jv, jx, upd hs h none, uh, lh⟩ h' =
      allHS ⟨.join h d :: ops, .bnd, J, H, jv, jx, hs, uh, lh⟩ h' := by
    intro h'; rcases Nat.eq_or_ne h' h with rfl | e
    · simp [allHS, MPos.handle, MPos.hs, *]
    · simp [allHS, MPos.handle, upd_apply, e, Ne.symm e]
  rw [step0_eq hG.n0 (by rw [hG.code]; rfl)]
  refine ⟨_, rfl, a, ⟨ops, .j1 h d s, J, upd H h false, jv, jx, upd hs h none, uh, lh⟩, hA, ?_⟩
  apply good_gen hG
  case hAll1 => intro h' s e; rwa [hall] at e
  case hAll2 => intro h' _ _ _ _ e; rwa [hall]
  case hwf => exact hwf
  case hpf =>
    obtain ⟨q1, q2⟩ := hG.hand h s hs1
    refine ⟨fun j ℓ e => ?_, fun u b j ℓ e => ?_⟩
    · obtain ⟨r1, r2⟩ := q1 j ℓ e; simp only [HFi, CSt.set] at r2 ⊢; simpa [upd_apply, r1] using r2
    · obtain ⟨r1, r2, r3⟩ := q2 u b j ℓ e; simp only [HFt, CSt.set] at r3 ⊢; simpa [upd_apply, r1, r2] using r3
  case hhand =>
    intro h' s' e; rcases Nat.eq_or_ne h' h with rfl | hne
    · simp [upd_apply] at e
    · simp [upd_apply, hne] at e; have := hG.hand h' s' e; simpa [HF, HFi, HFt, CSt.set, upd_apply] using this
  case hH1 =>
    intro h' e; rcases Nat.eq_or_ne h' h with rfl | hne
    · simp [upd_apply] at e
    · simp [upd_apply, hne] at e ⊢; exact hG.hH1 h' (by simp [e])
  case hH2 =>
    intro h' e; rcases Nat.eq_or_ne h' h with rfl | hne
    · simp [upd_apply] at e
    · simp [upd_apply, hne] at e ⊢; rcases hG.hH2 h' e with e' | e'
      · exact .inl e'
      · cases e'
  case hcur => intro h' e; simp [MPos.handle] at e; subst e; simp [upd_apply]
  case hacode => exact hG.acode
  all_goals gen_side

/-- The call `NAME_spawn(&h, fn, _Take(x))`: the job goes to spawn's parameter. -/
theorem st_spawn0 {h x : Nat} (hA : AReach (absProg prog) a)
    (hG : Good F c a ⟨.spawn h x :: ops, .bnd, J, H, jv, jx, hs, uh, lh⟩) :
    SafeStep F (absProg prog) (step F fl c 0) := by
  have hwf := hG.wf
  simp only [WF] at hwf
  obtain ⟨hJx, hHh, hwf⟩ := hwf
  have hsh : hs h = none := by
    cases e : hs h
    · rfl
    · exact absurd (hG.hH1 h (by simp [e])) (by simp [hHh])
  obtain ⟨v1, v2, v3, v4, v5, v6⟩ := hG.vars x hJx
  have hjn : jv x < c.jnext := by
    rcases Nat.lt_or_ge (jv x) c.jnext with h1 | h1
    · exact h1
    · have := hG.freshJ _ h1; simp_all
  have hall : ∀ h', allHS ⟨ops, .s1 h x (jv x), upd J x false, upd H h true, jv, jx, hs, uh, lh⟩ h' =
      allHS ⟨.spawn h x :: ops, .bnd, J, H, jv, jx, hs, uh, lh⟩ h' := by
    intro h'; rcases Nat.eq_or_ne h' h with rfl | e
    · simp [allHS, MPos.handle, MPos.hs, *]
    · simp [allHS, MPos.handle, Ne.symm e]
  rw [step0_eq hG.n0 (by rw [hG.code]; rfl)]
  refine ⟨_, rfl, a, ⟨ops, .s1 h x (jv x), upd J x false, upd H h true, jv, jx, hs, uh, lh⟩, hA, ?_⟩
  apply good_gen2 hG
  case hvars =>
    intro y hy; have hyx : y ≠ x := by rintro rfl; simp [upd_apply] at hy
    simp only [upd_apply, hyx, ite_false] at hy
    simpa [CSt.set, upd_apply] using hG.vars y hy
  case hjv =>
    intro j y _ hy e; rcases Nat.eq_or_ne y x with rfl | hyx
    · right; subst e; rfl
    · left; exact ⟨y, by simp only [upd_apply, hyx, ite_false]; exact hy, e⟩
  case hAll1 => intro h' s e; rwa [hall] at e
  case hAll2 => intro h' _ _ _ _ e; rwa [hall]
  case hwf => exact hwf
  case hpf =>
    simp only [PF, SC]
    exact ⟨by simp [CSt.set, upd_apply, v1], v2, v3, hjn, v6, by simp [upd_apply], by simp [upd_apply], v4, v5⟩
  case hhand => intro h' s e; have := hG.hand h' s e; simpa [HF, HFi, HFt, CSt.set, upd_apply] using this
  case hH1 =>
    intro h' e; have := hG.hH1 h' e; simp only [upd_apply]; split <;> simp_all
  case hH2 =>
    intro h' e; rcases Nat.eq_or_ne h' h with rfl | hne
    · simp [MPos.spawnH]
    · simp only [upd_apply, hne, ite_false] at e; rcases hG.hH2 h' e with e' | e'
      · exact .inl e'
      · cases e'
  case hcur => intro h' e; simp [MPos.handle] at e; subst e; exact hsh
  case hacode => exact hG.acode
  all_goals gen_side

/-- Bad path's last step, `free(r)`: the handle ran inline. -/
theorem st_f4 {h j b ℓ : Nat} (hA : AReach (absProg prog) a)
    (hG : Good F c a ⟨ops, .f4 h j b ℓ, J, H, jv, jx, hs, uh, lh⟩) :
    SafeStep F (absProg prog) (step F fl c 0) := by
  have hpf : PF F c a _ (.f4 h j b ℓ) := hG.pf
  obtain ⟨p1, ⟨p2, p3⟩, p4, p5, p6⟩ := hpf
  have hc : hs h = none := hG.hcur h rfl
  have hall : ∀ h', allHS ⟨ops, .bnd, J, H, jv, jx, upd hs h (some (.inl j ℓ)), uh, lh⟩ h' =
      allHS ⟨ops, .f4 h j b ℓ, J, H, jv, jx, hs, uh, lh⟩ h' := by
    intro h'; rcases Nat.eq_or_ne h' h with rfl | e
    · simp [allHS, MPos.handle, MPos.hs, upd_apply, *]
    · simp [allHS, MPos.handle, upd_apply, e, Ne.symm e]
  rw [step0_eq hG.n0 (by rw [hG.code]; rfl)]
  simp only [exec, p1, p2, p3, ite_true]
  refine ⟨_, rfl, a, ⟨ops, .bnd, J, H, jv, jx, upd hs h (some (.inl j ℓ)), uh, lh⟩, hA, ?_⟩
  apply good_gen hG
  case era => intro b' hb'; have : b' ≠ b := by rintro rfl; exact hb' p3
              simp [upd_apply, this]
  case era' => intro b' e; simp only [upd_apply] at e; split at e
               · cases e
               · exact e
  case hAll1 => intro h' s e; rwa [hall] at e
  case hAll2 => intro h' _ _ _ _ e; rwa [hall]
  case hhand =>
    intro h' s e; rcases Nat.eq_or_ne h' h with rfl | hne
    · simp [upd_apply] at e; subst e
      refine ⟨fun j' ℓ' e => ?_, fun _ _ _ _ e => by cases e⟩
      cases e; exact ⟨p4, p5⟩
    · simp [upd_apply, hne] at e; exact hG.hand h' s e
  case hH1 =>
    intro h' e; rcases Nat.eq_or_ne h' h with rfl | hne
    · exact p6
    · simp [upd_apply, hne] at e; exact hG.hH1 h' (by simp [e])
  case hH2 =>
    intro h' e; rcases Nat.eq_or_ne h' h with rfl | hne
    · simp [upd_apply]
    · rcases hG.hH2 h' e with e' | e'
      · simp [upd_apply, hne, e']
      · simp [MPos.spawnH] at e'; exact absurd e'.symm hne
  case hblk => intro b' e e'; simp [MPos.blk] at e'; subst e'; simp [upd_apply] at e
  all_goals gen_side

/-- Join's `free(r)` after pthread_join. -/
theorem st_jt4 {h d b j : Nat} (hA : AReach (absProg prog) a)
    (hG : Good F c a ⟨ops, .jt4 h d b j, J, H, jv, jx, hs, uh, lh⟩) :
    SafeStep F (absProg prog) (step F fl c 0) := by
  have hpf : PF F c a _ (.jt4 h d b j) := hG.pf
  obtain ⟨p1, ⟨p2, p3⟩, p4, p5⟩ := hpf
  rw [step0_eq hG.n0 (by rw [hG.code]; rfl)]
  simp only [exec, p1, p2, p3, ite_true]
  refine ⟨_, rfl, a, ⟨ops, .jg h d j, J, H, jv, jx, hs, uh, lh⟩, hA, ?_⟩
  apply good_gen hG
  case era => intro b' hb'; have : b' ≠ b := by rintro rfl; exact hb' p3
              simp [upd_apply, this]
  case era' => intro b' e; simp only [upd_apply] at e; split at e
               · cases e
               · exact e
  case hAll1 => intro h' s e; simpa [allHS, MPos.handle, MPos.hs] using e
  case hAll2 => intro h' _ _ _ _ e; simpa [allHS, MPos.handle, MPos.hs] using e
  case hpf => exact ⟨p4, p5⟩
  case hhand => exact hG.hand
  case hH1 => exact hG.hH1
  case hH2 => exact hG.hH2
  case hcur => exact hG.hcur
  case hblk => intro b' e e'; simp [MPos.blk] at e'; subst e'; simp [upd_apply] at e
  all_goals gen_side

/-- What the inline call of fn does to the state, for spawn's two inline
paths (no run block; pthread_create failed). The abstract spawn and the
abstract worker's whole run happen at this step. `g'` is the ghost state
after: it differs from `g` in the position, in handle `h` (now `inl`), and in
`lh` at the new abstract thread. -/
theorem good_inline {F : Nat → Int} {prog : List COp} {c : CSt} {a : Thr.St} {g g' : Gh}
    {h x j : Nat} {rest : List Instr} (hA : AReach (absProg prog) a) (hG : Good F c a g)
    (hsc : SC4 c a g h x j) (hcur : g.pos.handle = some h) (hphs : g.pos.hs = none)
    (hpj : g.pos.job = some j) (hap : g.pos.apre = [trans (.spawn h x)])
    (gops : g'.ops = g.ops) (gJ : g'.J = g.J) (gH : g'.H = g.H) (gjv : g'.jv = g.jv)
    (gjx : g'.jx = g.jx) (guh : g'.uh = g.uh) (glh : g'.lh = upd g.lh a.n h)
    (gh : allHS g' h = some (.inl j a.n)) (go : ∀ h', h' ≠ h → allHS g' h' = allHS g h')
    (gblk : g'.pos.blk = g.pos.blk) (gap : g'.pos.apre = [])
    (hcode : rest = g'.pos.code ++ expand g'.ops) (hpf' : ∀ (c' : CSt) (a' : Thr.St), HFi F c' a' h j a.n → c'.loc 0 (.run h) = .null → c'.loc 0 R = c.loc 0 R → c'.rAlive = c.rAlive → c'.rOwner = c.rOwner → PF F c' a' g' g'.pos)
    (hhs : ∀ h' s, g'.hs h' = some s → (h' ≠ h ∧ g.hs h' = some s) ∨ (h' = h ∧ s = .inl j a.n))
    (hH1 : ∀ h, g'.hs h ≠ none → g'.H h = true)
    (hH2 : ∀ h, g'.H h = true → g'.hs h ≠ none ∨ g'.pos.spawnH = some h)
    (hcu : ∀ h, g'.pos.handle = some h → g'.hs h = none) :
    ∃ a', AReach (absProg prog) a' ∧
      Good F (CSt.set { c with code := upd c.code 0 rest, jAlive := upd c.jAlive j false, calls := upd c.calls j (c.calls j + 1) }
        0 (.res h) (.int (F j))) a' g' := by
  obtain ⟨⟨s1, s2, s3, s4, s5, s6, s7, s8, s9⟩, s10, s11⟩ := hsc
  have hn0 : (0 : Nat) ≠ a.n := by have := hG.aN; omega
  obtain ⟨a1, ha1, b1, b2, b3, b4, b5, b6, b7, b8, b9, b10, b11⟩ :=
    abs_spawn (prog := prog) hG.aN (by rw [hG.acode, hap]; rfl)
  have hfr := abs_free (P := absProg prog) (a := a1) (ℓ := a.n) (j := j) (by omega) b2
    (by rw [b6, s8]) (by rw [b9, hG.aAlive]; exact s2) (by rw [b8]; simp [s8])
  refine ⟨_, AReach.step a.n (AReach.step 0 hA ha1) hfr, ?_⟩
  -- Facts about the abstract state after, `a2`.
  have hjx : ∀ y, g.J y = true → g.jv y ≠ j := by
    intro y hy e; have := (hG.vars y hy).2.2.2.2.2; rw [e, s5] at this; subst this; rw [s6] at hy; cases hy
  have hℓ : ∀ h' s, h' ≠ h → allHS g h' = some s → s.ℓ ≠ a.n := by
    intro h' s _ e; have := hG.l_lt e; omega
  constructor
  case code => simp [CSt.set, upd_apply, hcode]
  case acode => simp [Thr.St.setLoc, tupd_apply, hn0, b1, gap, gops]
  case wf => rw [gJ, gH, gops]; exact hG.wf
  case pf =>
    refine hpf' _ _ ?_ ?_ ?_ ?_ ?_
    · simp [HFi, CSt.set, upd_apply, Thr.St.setLoc, tupd_apply, hn0, s4, s10, b4, b11]; omega
    · simp [CSt.set, upd_apply, s11]
    · simp [CSt.set, upd_apply]
    · rfl
    · rfl
  case vars =>
    intro y hy; rw [gJ] at hy; obtain ⟨v1, v2, v3, v4, v5, v6⟩ := hG.vars y hy
    have hyj := hjx y hy
    have hyx : y ≠ x := by rintro rfl; rw [s6] at hy; cases hy
    have : 2 * y ≠ 2 * x := by omega
    have : 2 * y ≠ 2 * h + 1 := by omega
    rw [gjv, gjx]
    simp [CSt.set, upd_apply, Thr.St.setLoc, tupd_apply, hn0, hyj, Ne.symm hyj, v1, v2, v3, v5, v6, b5 _ ‹2 * y ≠ 2 * x› ‹_›,
      v4, b8, s8]
  case hand =>
    intro h' s e'
    rcases hhs h' s e' with ⟨hne, e⟩ | ⟨rfl, rfl⟩
    rotate_left
    · refine ⟨fun j' ℓ' e => ?_, fun _ _ _ _ e => by cases e⟩
      cases e
      simp [HFi, CSt.set, upd_apply, Thr.St.setLoc, tupd_apply, hn0, s11, s4, s10, b4, b11]
      omega
    obtain ⟨q1, q2⟩ := hG.hand h' s e
    have hne' : allHS g h' = some s := by simp [allHS, hcur, Ne.symm hne, e]
    have hl := hℓ h' s hne hne'
    have : 2 * h' + 1 ≠ 2 * x := by omega
    have : 2 * h' + 1 ≠ 2 * h + 1 := by omega
    refine ⟨fun j' ℓ' e' => ?_, fun u b j' ℓ' e' => ?_⟩
    · subst e'; obtain ⟨r1, r2, r3, r4, r5, r6, r7, r8, r9⟩ := q1 j' ℓ' rfl
      simp only [HS.ℓ] at hl
      simp [HFi, CSt.set, upd_apply, Thr.St.setLoc, tupd_apply, hn0, r1, r2, r3, r4, r5, r6,
        b5 _ ‹2 * h' + 1 ≠ 2 * x› ‹_›, hl, b3 ℓ' (by omega) hl, r9, b11]
      all_goals first | omega | (intro; subst_vars; simp_all)
    · obtain ⟨r1, r2, r3, r4⟩ := q2 u b j' ℓ' e'
      simp [HFt, CSt.set, upd_apply, Thr.St.setLoc, tupd_apply, hn0, r1, r2, r3,
        b5 _ ‹2 * h' + 1 ≠ 2 * x› ‹_›, r4]
  case hH1 => exact hH1
  case hH2 => exact hH2
  case hcur => exact hcu
  case child =>
    intro h' u b j' ℓ' e
    have hne : h' ≠ h := by rintro rfl; rw [gh] at e; cases e
    rw [go h' hne] at e
    obtain ⟨⟨q1, q2, q3, q4, q5, q6, q7, q8, q9, q10⟩, hu⟩ := hG.child _ _ _ _ _ e
    refine ⟨?_, by rw [guh]; exact hu⟩
    have hl : ℓ' ≠ a.n := hℓ h' _ hne e
    have hu0 : u ≠ 0 := by omega
    have hl0 : ℓ' ≠ 0 := by omega
    simp only [CF, JO, CSt.set, Thr.St.setLoc, upd_apply, tupd_apply, hu0, hl, ite_false,
      b3 ℓ' hl0 hl, b7 ℓ' hl0 hl, b11] at q10 ⊢
    refine ⟨q1, q2, q3, q4, q5, q6, q7, q8, by omega, ?_⟩
    rcases q10 with ⟨x1, x2, x3, x4, x5, x6, x7⟩ | ⟨x1, x2, x3, x4, x5, x6, x7⟩ | ⟨x1, x2, x3, x4⟩ |
      ⟨x1, x2, x3, x4⟩
    · have : j' ≠ j := by rintro rfl; rw [s3] at x4; exact hu0 x4.symm
      left; refine ⟨x1, x2, ?_⟩; simp [this, Ne.symm this, b8, s8, x3, x4, x5, x6, x7]
    · have : j' ≠ j := by rintro rfl; rw [s3] at x4; exact hu0 x4.symm
      right; left; refine ⟨x1, x2, ?_⟩; simp [this, Ne.symm this, b8, s8, x3, x4, x5, x6, x7]
    · right; right; left; simp [x1, x2, x3, x4]
    · right; right; right; simp [x1, x2, x3, x4]
  case lown =>
    intro h' s e; rw [glh]
    rcases Nat.eq_or_ne h' h with rfl | hne
    · rw [gh] at e; cases e; simp [upd_apply, HS.ℓ]
    · rw [go h' hne] at e; have := hℓ h' s hne e; simp [upd_apply, this]; exact hG.lown h' s e
  case thr =>
    intro u h0 hn
    rcases hG.thr u h0 hn with h1 | ⟨b, j', ℓ', e⟩
    · left; have : u ≠ 0 := by omega
      simp [CSt.set, upd_apply, this, h1]
    · right; rw [guh]
      have hne : g.uh u ≠ h := by rintro e'; rw [e'] at e; simp [allHS, hcur, hphs] at e
      exact ⟨b, j', ℓ', by rw [go _ hne]; exact e⟩
  case freshU => exact hG.freshU
  case freshB => exact hG.freshB
  case freshJ =>
    intro j' hj'; simp only [CSt.set, upd_apply]; split
    · rfl
    · exact hG.freshJ j' hj'
  case blocks =>
    intro b hb
    rcases hG.blocks b hb with ⟨h', u, j', ℓ', e⟩ | e
    · have hne : h' ≠ h := by rintro rfl; simp [allHS, hcur, hphs] at e
      left; exact ⟨h', u, j', ℓ', by rw [go _ hne]; exact e⟩
    · right; rw [gblk]; exact e
  case jobs =>
    intro j' hj'; simp only [CSt.set, upd_apply] at hj'; split at hj'
    · cases hj'
    · rcases hG.jobs j' hj' with ⟨y, e1, e2⟩ | e | ⟨h', u, b, ℓ', e⟩
      · left; exact ⟨y, by rw [gJ]; exact e1, by rw [gjv]; exact e2⟩
      · rw [hpj] at e; cases e; contradiction
      · have hne : h' ≠ h := by rintro rfl; simp [allHS, hcur, hphs] at e
        right; right; exact ⟨h', u, b, ℓ', by rw [go _ hne]; exact e⟩
  case calls =>
    intro j'; have := hG.calls j'; simp only [CSt.set, upd_apply]
    split
    · subst_vars; simp [s2] at this; simp [this]; omega
    · exact this
  case got => exact hG.got
  case aAlive =>
    funext j'; simp [CSt.set, Thr.St.setLoc, upd_apply, tupd_apply, b9, hG.aAlive]
  case aNext => simp [Thr.St.setLoc, CSt.set, b10, hG.aNext]
  case aN => simp [Thr.St.setLoc, b11]
  case n0 => exact hG.n0

/-- calloc failed: `t->result = fn(job)` on this thread. -/
theorem st_i1 {h x j : Nat} (hA : AReach (absProg prog) a)
    (hG : Good F c a ⟨ops, .i1 h x j, J, H, jv, jx, hs, uh, lh⟩) :
    SafeStep F (absProg prog) (step F fl c 0) := by
  have hsc : SC4 c a _ h x j := hG.pf
  have hcu : hs h = none := hG.hcur h rfl
  rw [step0_eq hG.n0 (by rw [hG.code]; rfl)]
  simp only [exec, hsc.1.1, hsc.1.2.1, hsc.1.2.2.1, ite_true]
  obtain ⟨a', hA', hG'⟩ := good_inline
    (g' := ⟨ops, .bnd, J, H, jv, jx, upd hs h (some (.inl j a.n)), uh, upd lh a.n h⟩) (rest := expand ops)
    hA hG hsc rfl rfl rfl rfl rfl rfl rfl rfl rfl rfl rfl
    (by simp [allHS, MPos.handle, upd_apply])
    (fun h' hne => by simp [allHS, MPos.handle, upd_apply, hne, Ne.symm hne])
    rfl rfl rfl (fun _ _ _ _ _ _ _ => trivial)
    (fun h' s e => by
      rcases Nat.eq_or_ne h' h with rfl | hne
      · simp [upd_apply] at e; exact .inr ⟨rfl, e.symm⟩
      · simp [upd_apply, hne] at e; exact .inl ⟨hne, e⟩)
    (fun h' e => by
      rcases Nat.eq_or_ne h' h with rfl | hne
      · exact hsc.1.2.2.2.2.2.2.1
      · simp [upd_apply, hne] at e; exact hG.hH1 h' (by simp [e]))
    (fun h' e => by
      rcases Nat.eq_or_ne h' h with rfl | hne
      · simp [upd_apply]
      · rcases hG.hH2 h' e with e' | e'
        · simp [upd_apply, hne, e']
        · simp [MPos.spawnH] at e'; exact absurd e'.symm hne)
    (fun _ e => by cases e)
  exact ⟨_, rfl, a', _, hA', hG'⟩

/-- pthread_create failed: `t->result = fn(_Take(r->job))` on this thread. -/
theorem st_f3 {h x j b : Nat} (hA : AReach (absProg prog) a)
    (hG : Good F c a ⟨ops, .f3 h x j b, J, H, jv, jx, hs, uh, lh⟩) :
    SafeStep F (absProg prog) (step F fl c 0) := by
  have hpf : PF F c a _ (.f3 h x j b) := hG.pf
  obtain ⟨hsc, hR, hmb⟩ := hpf
  have hcu : hs h = none := hG.hcur h rfl
  rw [step0_eq hG.n0 (by rw [hG.code]; rfl)]
  simp only [exec, hsc.1.1, hsc.1.2.1, hsc.1.2.2.1, ite_true]
  obtain ⟨a', hA', hG'⟩ := good_inline
    (g' := ⟨ops, .f4 h j b a.n, J, H, jv, jx, hs, uh, upd lh a.n h⟩) (rest := .free R :: expand ops)
    hA hG hsc rfl rfl rfl rfl rfl rfl rfl rfl rfl rfl rfl
    (by simp [allHS, MPos.handle, MPos.hs])
    (fun h' hne => by simp [allHS, MPos.handle, Ne.symm hne])
    rfl rfl rfl
    (fun c' a' hi hr eR ea eo => ⟨by rw [eR]; exact hR, by simp only [MB, ea, eo]; exact hmb, hr, hi, hsc.1.2.2.2.2.2.2.1⟩)
    (fun h' s e => .inl ⟨fun e' => (by subst e'; simp only at e; rw [hcu] at e; cases e), e⟩)
    hG.hH1
    (fun h' e => by
      rcases hG.hH2 h' e with e' | e'
      · exact .inl e'
      · exact .inr e')
    (fun h' e => by simp [MPos.handle] at e; subst e; exact hcu)
  exact ⟨_, rfl, a', _, hA', hG'⟩

/-- The client's `x = malloc(...)` of a job, and the abstract `new`. -/
theorem st_new {x : Nat} (hA : AReach (absProg prog) a)
    (hG : Good F c a ⟨.newJob x :: ops, .bnd, J, H, jv, jx, hs, uh, lh⟩) :
    SafeStep F (absProg prog) (step F fl c 0) := by
  have hwf := hG.wf
  simp only [WF] at hwf
  obtain ⟨hJx, hwf⟩ := hwf
  have hfr : c.jAlive c.jnext = false := hG.freshJ _ (Nat.le_refl _)
  have hnx := hG.aNext
  have hlt : ∀ j, c.jAlive j = true → j ≠ c.jnext := by rintro j h rfl; rw [hfr] at h; cases h
  rw [step0_eq hG.n0 (by rw [hG.code]; rfl)]
  refine ⟨_, rfl, _, ⟨ops, .bnd, upd J x true, H, upd jv x c.jnext, upd jx c.jnext x, hs, uh, lh⟩,
    AReach.step 0 hA (by simp [Thr.step, hG.aN, hG.acode, MPos.apre, trans, Thr.exec1]; rfl), ?_⟩
  constructor
  case code => simp [CSt.set, upd_apply, MPos.code]
  case acode => simp [Thr.St.setLoc, tupd_apply, MPos.apre]
  case wf => exact hwf
  case pf => trivial
  case vars =>
    intro y hy; rcases Nat.eq_or_ne y x with rfl | hyx
    · simp [CSt.set, Thr.St.setLoc, upd_apply, tupd_apply, hnx]
    · simp only [upd_apply, hyx, ite_false] at hy
      obtain ⟨v1, v2, v3, v4, v5, v6⟩ := hG.vars y hy
      simp only at v1 v2 v3 v4 v5 v6
      have := hlt _ v2
      have : 2 * y ≠ 2 * x := by omega
      simp [CSt.set, Thr.St.setLoc, upd_apply, tupd_apply, *]
  case hand =>
    intro h s e; obtain ⟨q1, q2⟩ := hG.hand h s e
    have : 2 * h + 1 ≠ 2 * x := by omega
    refine ⟨fun j ℓ e' => ?_, fun u b j ℓ e' => ?_⟩
    · obtain ⟨r1, r2, r3, r4, r5, r6, r7, r8, r9⟩ := q1 j ℓ e'
      have : j ≠ c.jnext := by omega
      have : ℓ ≠ 0 := by omega
      simp [HFi, CSt.set, Thr.St.setLoc, upd_apply, tupd_apply, *]; omega
    · obtain ⟨r1, r2, r3, r4⟩ := q2 u b j ℓ e'
      simp [HFt, CSt.set, Thr.St.setLoc, upd_apply, tupd_apply, *]
  case hH1 => exact hG.hH1
  case hH2 => exact hG.hH2
  case hcur => exact hG.hcur
  case child =>
    intro h u b j ℓ e
    obtain ⟨⟨q1, q2, q3, q4, q5, q6, q7, q8, q9, q10⟩, hu⟩ := hG.child h u b j ℓ e
    refine ⟨?_, hu⟩
    have hu0 : u ≠ 0 := by omega
    have hl0 : ℓ ≠ 0 := by omega
    have hjn : j ≠ c.jnext := by omega
    simp only [CF, JO, CSt.set, Thr.St.setLoc, upd_apply, tupd_apply, hu0, hl0, hjn, hnx, ite_false] at q10 ⊢
    exact ⟨q1, q2, q3, q4, q5, q6, by omega, q8, q9, q10⟩
  case lown => exact hG.lown
  case thr =>
    intro u h0 hn
    have hu0 : u ≠ 0 := by omega
    rcases hG.thr u h0 hn with h1 | h1
    · left; simp [CSt.set, upd_apply, hu0, h1]
    · exact .inr h1
  case freshU => exact hG.freshU
  case freshB => exact hG.freshB
  case freshJ =>
    intro j hj; simp only [CSt.set] at hj
    have : j ≠ c.jnext := by omega
    simp [CSt.set, upd_apply, this]; exact hG.freshJ j (by omega)
  case blocks => exact hG.blocks
  case jobs =>
    intro j hj; simp only [CSt.set, upd_apply] at hj; split at hj
    · subst_vars; left; exact ⟨x, by simp [upd_apply], by simp [upd_apply]⟩
    · rcases hG.jobs j hj with ⟨y, e1, e2⟩ | e | ⟨h, u, b, ℓ, e⟩
      · simp only at e1 e2
        have hyx : y ≠ x := by rintro rfl; rw [hJx] at e1; cases e1
        left; exact ⟨y, by simp [upd_apply, hyx, e1], by simp [upd_apply, hyx, e2]⟩
      · cases e
      · right; right; exact ⟨h, u, b, ℓ, e⟩
  case calls =>
    intro j; have := hG.calls j; simp only [CSt.set, upd_apply]
    split
    · subst_vars; simp [hfr] at this; simp [this]
    · rename_i hj; rw [this]
      by_cases h1 : c.jAlive j = true
      · simp [h1]
      · have : (c.jnext ≤ j) = (c.jnext + 1 ≤ j) := by apply propext; omega
        simp [h1, this]
  case got => exact hG.got
  case aAlive => funext j; simp [CSt.set, Thr.St.setLoc, upd_apply, tupd_apply, hG.aAlive, hnx]
  case aNext => simp [CSt.set, Thr.St.setLoc, hnx]
  case aN => exact hG.aN
  case n0 => exact hG.n0

/-- calloc succeeded: a fresh run block, owned by the calling thread. -/
theorem st_s5 {h x j : Nat} (hA : AReach (absProg prog) a)
    (hG : Good F c a ⟨ops, .s5 h x j, J, H, jv, jx, hs, uh, lh⟩) :
    SafeStep F (absProg prog) (step F false c 0) := by
  have hsc : SC4 c a _ h x j := hG.pf
  have hfb : c.rAlive c.rnext = false := hG.freshB _ (Nat.le_refl _)
  have hlt : ∀ b, c.rAlive b = true → b ≠ c.rnext := by rintro b h rfl; rw [hfb] at h; cases h
  rw [step0_eq hG.n0 (by rw [hG.code]; rfl)]
  refine ⟨_, rfl, a, ⟨ops, .s6b h x j c.rnext, J, H, jv, jx, hs, uh, lh⟩, hA, ?_⟩
  constructor
  case code => simp [CSt.set, upd_apply, MPos.code]
  case acode => exact hG.acode
  case wf => exact hG.wf
  case pf =>
    obtain ⟨⟨s1, s2, s3, s4, s5, s6, s7, s8, s9⟩, s10, s11⟩ := hsc
    simp only at s5 s6 s7
    simp [PF, SC4, SC, MB, CSt.set, upd_apply, s1, s2, s3, s4, s5, s6, s7, s8, s9, s10, s11]
  case vars => intro y hy; have := hG.vars y hy; simpa [CSt.set, upd_apply] using this
  case hand =>
    intro h' s e; have := hG.hand h' s e; simpa [HF, HFi, HFt, CSt.set, upd_apply] using this
  case hH1 => exact hG.hH1
  case hH2 => exact hG.hH2
  case hcur => exact hG.hcur
  case child =>
    intro h' u b j' ℓ e
    obtain ⟨⟨q1, q2, q3, q4, q5, q6, q7, q8, q9, q10⟩, hu⟩ := hG.child h' u b j' ℓ e
    refine ⟨?_, hu⟩
    have hu0 : u ≠ 0 := by omega
    have hb := hlt b q4
    simp only [CF, JO, CSt.set, upd_apply, hu0, hb, ite_false] at q10 ⊢
    exact ⟨q1, q2, q3, q4, q5, q6, q7, q8, q9, q10⟩
  case lown => exact hG.lown
  case thr =>
    intro u h0 hn
    have hu0 : u ≠ 0 := by omega
    rcases hG.thr u h0 hn with h1 | h1
    · left; simp [CSt.set, upd_apply, hu0, h1]
    · exact .inr h1
  case freshU => exact hG.freshU
  case freshB =>
    intro b hb; simp only [CSt.set] at hb
    have : b ≠ c.rnext := by omega
    simp [CSt.set, upd_apply, this]; exact hG.freshB b (by omega)
  case freshJ => exact hG.freshJ
  case blocks =>
    intro b hb; simp only [CSt.set, upd_apply] at hb; split at hb
    · subst_vars; right; rfl
    · rcases hG.blocks b hb with e | e
      · exact .inl e
      · cases e
  case jobs =>
    intro j' hj'; rcases hG.jobs j' hj' with e | e | e
    · exact .inl e
    · exact .inr (.inl e)
    · exact .inr (.inr e)
  all_goals keep

/-- pthread_create succeeded: thread `c.n` starts on the block, which (with
the job it holds) now belongs to it. The abstract spawn happens here. -/
theorem st_t4 {h x j b : Nat} (hA : AReach (absProg prog) a)
    (hG : Good F c a ⟨ops, .t4 h x j b, J, H, jv, jx, hs, uh, lh⟩) :
    SafeStep F (absProg prog) (step F false c 0) := by
  have hpf : PF F c a _ (.t4 h x j b) := hG.pf
  obtain ⟨⟨⟨s1, s2, s3, s4, s5, s6, s7, s8, s9⟩, s10, s11⟩, hR, ⟨m1, m2⟩, hrj⟩ := hpf
  simp only at s5 s6 s7
  have hcu : hs h = none := hG.hcur h rfl
  have hn0 : (0 : Nat) ≠ a.n := by have := hG.aN; omega
  have hc0 : (0 : Nat) ≠ c.n := by have := hG.n0; omega
  obtain ⟨a1, ha1, b1, b2, b3, b4, b5, b6, b7, b8, b9, b10, b11⟩ :=
    abs_spawn (prog := prog) hG.aN (by rw [hG.acode]; rfl)
  have hjx : ∀ y, J y = true → jv y ≠ j := by
    intro y hy e; have := (hG.vars y hy).2.2.2.2.2; simp only at this; rw [e, s5] at this; subst this
    rw [s6] at hy; cases hy
  have hℓ : ∀ h' s, h' ≠ h → allHS ⟨ops, .t4 h x j b, J, H, jv, jx, hs, uh, lh⟩ h' = some s →
      s.ℓ ≠ a.n := by
    intro h' s _ e; have := hG.l_lt e; omega
  have hjo : ∀ j', c.rfld b .job = .job j' ∧ c.jOwner j' = 0 ↔ j' = j := by
    intro j'; rw [hrj]; constructor
    · rintro ⟨e, -⟩; cases e; rfl
    · rintro rfl; exact ⟨rfl, s3⟩
  have hrb : ∀ b', (b' = b ∧ c.rOwner b = 0) ↔ b' = b := by
    intro b'; constructor
    · exact And.left
    · rintro rfl; exact ⟨rfl, m2⟩
  have hother : ∀ h', h' ≠ h → allHS ⟨ops, .t5 h j c.n b a.n, J, H, jv, jx, hs, upd uh c.n h, upd lh a.n h⟩ h' =
      allHS ⟨ops, .t4 h x j b, J, H, jv, jx, hs, uh, lh⟩ h' := by
    intro h' hne; simp [allHS, MPos.handle, Ne.symm hne]
  have hnone : allHS ⟨ops, .t4 h x j b, J, H, jv, jx, hs, uh, lh⟩ h = none := by
    simp [allHS, MPos.handle, MPos.hs]
  have hlt0 : ∀ u, 0 < u → u < c.n → u ≠ c.n := by intros; omega
  rw [step0_eq hG.n0 (by rw [hG.code]; rfl)]
  simp only [exec, hR]
  refine ⟨_, rfl, a1, ⟨ops, .t5 h j c.n b a.n, J, H, jv, jx, hs, upd uh c.n h, upd lh a.n h⟩,
    AReach.step 0 hA ha1, ?_⟩
  constructor
  case code => simp [CSt.set, upd_apply, hc0, MPos.code]
  case acode => simp [b1, MPos.apre]
  case wf => exact hG.wf
  case pf =>
    simp only [PF, HFt]
    simp [CSt.set, upd_apply, hc0, hR, s10, b4, s7]
  case vars =>
    intro y hy; obtain ⟨v1, v2, v3, v4, v5, v6⟩ := hG.vars y hy
    simp only at v1 v2 v3 v4 v5 v6 hy
    have hyj := hjx y hy
    have hyx : y ≠ x := by rintro rfl; rw [s6] at hy; cases hy
    have e1 : 2 * y ≠ 2 * x := by omega
    have e2 : 2 * y ≠ 2 * h + 1 := by omega
    have e3 : ¬ (c.rfld b .job = .job (jv y) ∧ c.jOwner (jv y) = 0) := by rw [hjo]; exact hyj
    simp [CSt.set, upd_apply, hc0, v1, v2, v3, hrj, b5 _ e1 e2, v4, b8, s8, Ne.symm hyj, v5, v6]
  case hand =>
    intro h' s e
    have hne : h' ≠ h := by rintro rfl; simp only at e; rw [hcu] at e; cases e
    obtain ⟨q1, q2⟩ := hG.hand h' s e
    have hne' : allHS ⟨ops, .t4 h x j b, J, H, jv, jx, hs, uh, lh⟩ h' = some s := by
      rw [← hother h' hne]; simp [allHS, MPos.handle, Ne.symm hne]; exact e
    have hl := hℓ h' s hne hne'
    have e1 : 2 * h' + 1 ≠ 2 * x := by omega
    have e2 : 2 * h' + 1 ≠ 2 * h + 1 := by omega
    refine ⟨fun j' ℓ' e' => ?_, fun u b' j' ℓ' e' => ?_⟩
    · subst e'; obtain ⟨r1, r2, r3, r4, r5, r6, r7, r8, r9⟩ := q1 j' ℓ' rfl
      simp only [HS.ℓ] at hl
      simp [HFi, CSt.set, upd_apply, hc0, r1, r2, r3, r4, r5, r6, b5 _ e1 e2, b3 ℓ' (by omega) hl,
        r9, b11]
      omega
    · obtain ⟨r1, r2, r3, r4⟩ := q2 u b' j' ℓ' e'
      simp [HFt, CSt.set, upd_apply, hc0, r1, r2, r3, b5 _ e1 e2, r4]
  case hH1 => exact hG.hH1
  case hH2 => exact hG.hH2
  case hcur => exact hG.hcur
  case child =>
    intro h' u b' j' ℓ' e
    rcases Nat.eq_or_ne h' h with rfl | hne
    · simp [allHS, MPos.handle, MPos.hs] at e
      obtain ⟨rfl, rfl, rfl, rfl⟩ := e
      refine ⟨?_, by simp [upd_apply]⟩
      simp only [CF, JO, CSt.set, upd_apply, hc0, Ne.symm hc0, ite_true, ite_false, hrb, hjo]
      refine ⟨by omega, by omega, hG.freshU _ (Nat.le_refl _), m1, by simp, by simp, s4, by omega, by omega,
        .inl ⟨.inl (by simp), hrj, s2, by simp, b2, by rw [b6, s8], by rw [b8]; simp [s8]⟩⟩
    · rw [hother h' hne] at e
      obtain ⟨⟨q1, q2, q3, q4, q5, q6, q7, q8, q9, q10⟩, hu⟩ := hG.child _ _ _ _ _ e
      have hun : u ≠ c.n := by omega
      have hu0 : u ≠ 0 := by omega
      have hb : b' ≠ b := by rintro rfl; rw [m2] at q5; exact hu0 q5.symm
      have hl : ℓ' ≠ a.n := hℓ h' _ hne e
      have hl0 : ℓ' ≠ 0 := by omega
      refine ⟨?_, by simp only at hu ⊢; simp [upd_apply, hun, hu]⟩
      simp only [CF, JO, CSt.set, upd_apply, hu0, hun, hb, ite_false, hrb, hjo, b3 ℓ' hl0 hl,
        b7 ℓ' hl0 hl, b11, b8] at q10 ⊢
      refine ⟨q1, by omega, q3, q4, q5, q6, q7, q8, by omega, ?_⟩
      rcases q10 with ⟨x1, x2, x3, x4, x5, x6, x7⟩ | ⟨x1, x2, x3, x4, x5, x6, x7⟩ | ⟨x1, x2, x3, x4⟩ |
        ⟨x1, x2, x3, x4⟩
      · have : j' ≠ j := by rintro rfl; rw [s3] at x4; exact hu0 x4.symm
        left; refine ⟨x1, x2, ?_⟩; simp [this, Ne.symm this, s8, x3, x4, x5, x6, x7]
      · have : j' ≠ j := by rintro rfl; rw [s3] at x4; exact hu0 x4.symm
        right; left; refine ⟨x1, x2, ?_⟩; simp [this, Ne.symm this, s8, x3, x4, x5, x6, x7]
      · right; right; left; simp [x1, x2, x3, x4]
      · right; right; right; simp [x1, x2, x3, x4]
  case lown =>
    intro h' s e
    rcases Nat.eq_or_ne h' h with rfl | hne
    · simp [allHS, MPos.handle, MPos.hs] at e; subst e; simp [upd_apply, HS.ℓ]
    · rw [hother h' hne] at e; have := hℓ h' s hne e; simp [upd_apply, this]; exact hG.lown h' s e
  case thr =>
    intro u h0 hn; simp only [CSt.set] at hn
    rcases Nat.eq_or_ne u c.n with rfl | hun
    · right; refine ⟨b, j, a.n, ?_⟩; simp [upd_apply, allHS, MPos.handle, MPos.hs]
    · have hu0 : u ≠ 0 := by omega
      rcases hG.thr u h0 (by omega) with h1 | ⟨b', j', ℓ', e⟩
      · left; simp [CSt.set, upd_apply, hu0, hun, h1]
      · right
        have hne : uh u ≠ h := by rintro e'; simp only at e; rw [e', hnone] at e; cases e
        refine ⟨b', j', ℓ', ?_⟩
        simp only [upd_apply, hun, ite_false]; rw [hother _ hne]; exact e
  case freshU => intro u hu; simp only [CSt.set] at hu ⊢; exact hG.freshU u (by omega)
  case freshB => exact hG.freshB
  case freshJ => exact hG.freshJ
  case blocks =>
    intro b' hb'
    rcases hG.blocks b' hb' with ⟨h', u, j', ℓ', e⟩ | e
    · have hne : h' ≠ h := by rintro rfl; rw [hnone] at e; cases e
      left; exact ⟨h', u, j', ℓ', by rw [hother h' hne]; exact e⟩
    · simp [MPos.blk] at e; subst e
      left; exact ⟨h, c.n, j, a.n, by simp [allHS, MPos.handle, MPos.hs]⟩
  case jobs =>
    intro j' hj'
    rcases hG.jobs j' hj' with e | e | ⟨h', u, b', ℓ', e⟩
    · exact .inl e
    · simp [MPos.job] at e; subst e
      right; right; exact ⟨h, c.n, b, a.n, by simp [allHS, MPos.handle, MPos.hs]⟩
    · have hne : h' ≠ h := by rintro rfl; rw [hnone] at e; cases e
      right; right; exact ⟨h', u, b', ℓ', by rw [hother h' hne]; exact e⟩
  case calls => exact hG.calls
  case got => exact hG.got
  case aAlive => rw [b9]; exact hG.aAlive
  case aNext => rw [b10]; exact hG.aNext
  case aN => rw [b11]; omega
  case n0 => simp [CSt.set]

/-- start's code is never empty before its last step. -/
theorem CF_done {F : Nat → Int} {c : CSt} {a : Thr.St} {u b j ℓ : Nat} (hcf : CF F c a u b j ℓ)
    (hd : c.code u = []) : c.rfld b .result = .int (F j) ∧ c.jAlive j = false ∧ a.code ℓ = [] := by
  obtain ⟨-, -, -, -, -, -, -, -, -, h⟩ := hcf
  rcases h with ⟨h1 | h1, -⟩ | ⟨h1 | h1, -⟩ | ⟨h1, -⟩ | ⟨-, h2, h3, h4⟩ <;>
    first | (rw [hd] at h1; simp [startCode] at h1) | exact ⟨h2, h3, h4⟩

/-- `pthread_join(t->id, NULL)`: blocks until start has returned, then the
run block (and anything else the thread owned) belongs to the caller. The
abstract join happens here. -/
theorem st_jt1 {h d u b j ℓ : Nat} (hA : AReach (absProg prog) a)
    (hG : Good F c a ⟨ops, .jt1 h d u b j ℓ, J, H, jv, jx, hs, uh, lh⟩) :
    SafeStep F (absProg prog) (step F fl c 0) := by
  have hpf : PF F c a _ (.jt1 h d u b j ℓ) := hG.pf
  obtain ⟨hR, hid, hjb, hal⟩ := hpf
  have hthis : allHS ⟨ops, .jt1 h d u b j ℓ, J, H, jv, jx, hs, uh, lh⟩ h = some (.thr u b j ℓ) := by
    simp [allHS, MPos.handle, MPos.hs]
  obtain ⟨hcf, huh⟩ := hG.child _ _ _ _ _ hthis
  simp only at huh
  have hcf0 := hcf
  obtain ⟨q1, q2, q3, q4, q5, q6, q7, q8, q9, -⟩ := hcf
  have hu0 : u ≠ 0 := by omega
  have hl0 : ℓ ≠ 0 := by omega
  rw [step0_eq hG.n0 (by rw [hG.code]; rfl)]
  simp only [exec, hid, q2, q3, hu0, ne_eq, upd_apply, and_true, not_false_eq_true, ite_true, ite_false]
  by_cases hd : c.code u = []
  rotate_left
  · simp only [hd, ite_false]; exact ⟨_, rfl, a, _, hA, hG⟩
  obtain ⟨r1, r2, r3⟩ := CF_done hcf0 hd
  simp only [hd, ite_true]
  refine ⟨_, rfl, _, ⟨ops, .jt2 h d b j, J, H, jv, jx, hs, uh, lh⟩,
    AReach.step 0 hA (abs_join hG.aN hG.acode hal hl0 r3), ?_⟩
  have hother : ∀ h', h' ≠ h → allHS ⟨ops, .jt2 h d b j, J, H, jv, jx, hs, uh, lh⟩ h' =
      allHS ⟨ops, .jt1 h d u b j ℓ, J, H, jv, jx, hs, uh, lh⟩ h' := by
    intro h' hne; simp [allHS, MPos.handle, Ne.symm hne]
  have hnone : allHS ⟨ops, .jt2 h d b j, J, H, jv, jx, hs, uh, lh⟩ h = none := by
    simp [allHS, MPos.handle, MPos.hs]
  have huniq : ∀ h' u' b' j' ℓ', allHS ⟨ops, .jt1 h d u b j ℓ, J, H, jv, jx, hs, uh, lh⟩ h' =
      some (.thr u' b' j' ℓ') → h' ≠ h → u' ≠ u := by
    rintro h' u' b' j' ℓ' e hne rfl; exact hne ((hG.child _ _ _ _ _ e).2.symm.trans huh)
  constructor
  case code => simp [upd_apply, MPos.code]
  case acode => simp [tupd_apply, MPos.apre]
  case wf => exact hG.wf
  case pf => simp [PF, MB, hR, q4, q5, r1, hjb]
  case vars =>
    intro y hy; obtain ⟨v1, v2, v3, v4, v5, v6⟩ := hG.vars y hy
    simp only at v1 v2 v3 v4 v5 v6
    simp [v1, v2, v3, v4, v5, v6, Ne.symm hu0]
  case hand =>
    intro h' s e; obtain ⟨p1, p2⟩ := hG.hand h' s e
    refine ⟨fun j' ℓ' e' => ?_, fun u' b' j' ℓ' e' => p2 u' b' j' ℓ' e'⟩
    obtain ⟨t1, t2, t3, t4, t5, t6, t7, t8, t9⟩ := p1 j' ℓ' e'
    have : ℓ' ≠ 0 := by omega
    simp [HFi, tupd_apply, this, t1, t2, t3, t4, t5, t6, t7, t8, t9]
  case hH1 => exact hG.hH1
  case hH2 => exact hG.hH2
  case hcur => exact hG.hcur
  case child =>
    intro h' u' b' j' ℓ' e
    have hne : h' ≠ h := by rintro rfl; rw [hnone] at e; cases e
    rw [hother h' hne] at e
    have hu' := huniq _ _ _ _ _ e hne
    obtain ⟨⟨w1, w2, w3, w4, w5, w6, w7, w8, w9, w10⟩, hu⟩ := hG.child _ _ _ _ _ e
    refine ⟨?_, hu⟩
    have hl' : ℓ' ≠ 0 := by omega
    have hu0' : u' ≠ 0 := by omega
    simp only [CF, JO, upd_apply, tupd_apply, hu', hu0', hl', w5, ite_false] at w10 ⊢
    refine ⟨w1, w2, w3, w4, by simp [], w6, w7, w8, w9, ?_⟩
    rcases w10 with ⟨x1, x2, x3, x4, x5, x6, x7⟩ | ⟨x1, x2, x3, x4, x5, x6, x7⟩ | x | x
    · exact .inl ⟨x1, x2, x3, by simp [x4, hu'], x5, x6, x7⟩
    · exact .inr (.inl ⟨x1, x2, x3, by simp [x4, hu'], x5, x6, x7⟩)
    · exact .inr (.inr (.inl x))
    · exact .inr (.inr (.inr x))
  case lown =>
    intro h' s e
    have hne : h' ≠ h := by rintro rfl; rw [hnone] at e; cases e
    rw [hother h' hne] at e; exact hG.lown h' s e
  case thr =>
    intro u' h0 hn
    rcases Nat.eq_or_ne u' u with rfl | hne
    · left; simp [upd_apply, hd, hu0]
    · have hu0' : u' ≠ 0 := by omega
      rcases hG.thr u' h0 hn with h1 | ⟨b', j', ℓ', e⟩
      · left; simp [upd_apply, hne, hu0', h1]
      · right
        have hne' : uh u' ≠ h := by
          intro e'; simp only at e e'; rw [e', hthis] at e; cases e; exact hne rfl
        exact ⟨b', j', ℓ', by rw [hother _ hne']; exact e⟩
  case freshU =>
    intro u' hu'; simp only at hu'; have : u' ≠ u := by omega
    simp [upd_apply, this]; exact hG.freshU u' hu'
  case freshB => exact hG.freshB
  case freshJ => exact hG.freshJ
  case blocks =>
    intro b' hb'
    rcases hG.blocks b' hb' with ⟨h', u', j', ℓ', e⟩ | e
    · rcases Nat.eq_or_ne h' h with rfl | hne
      · rw [hthis] at e; cases e; right; rfl
      · left; exact ⟨h', u', j', ℓ', by rw [hother h' hne]; exact e⟩
    · cases e
  case jobs =>
    intro j' hj'
    rcases hG.jobs j' hj' with e | e | ⟨h', u', b', ℓ', e⟩
    · exact .inl e
    · cases e
    · rcases Nat.eq_or_ne h' h with rfl | hne
      · rw [hthis] at e; cases e; rw [r2] at hj'; cases hj'
      · right; right; exact ⟨h', u', b', ℓ', by rw [hother h' hne]; exact e⟩
  case calls => exact hG.calls
  case got => exact hG.got
  case aAlive => exact hG.aAlive
  case aNext => exact hG.aNext
  case aN => exact hG.aN
  case n0 => exact hG.n0

/-- Join of an inline handle, `return t->result`: the abstract join. -/
theorem st_ji {h d j ℓ : Nat} (hA : AReach (absProg prog) a)
    (hG : Good F c a ⟨ops, .ji h d j ℓ, J, H, jv, jx, hs, uh, lh⟩) :
    SafeStep F (absProg prog) (step F fl c 0) := by
  have hpf : PF F c a _ (.ji h d j ℓ) := hG.pf
  obtain ⟨p1, p2, p3, p4, p5, p6, p7, p8⟩ := hpf
  have hℓ : ℓ ≠ 0 := by omega
  rw [step0_eq hG.n0 (by rw [hG.code]; rfl)]
  refine ⟨_, rfl, _, ⟨ops, .jg h d j, J, H, jv, jx, hs, uh, lh⟩,
    AReach.step 0 hA (abs_join hG.aN hG.acode p5 hℓ p8), ?_⟩
  apply good_gen hG
  case ea1 => intro ℓ' hℓ'; simp [tupd_apply, hℓ']
  case hAll1 =>
    intro h' s e; have hc := hG.hcur h rfl
    rcases Nat.eq_or_ne h' h with rfl | hne
    · simp [allHS, MPos.handle, MPos.hs] at e
    · simpa [allHS, MPos.handle, MPos.hs, Ne.symm hne] using e
  case hAll2 =>
    intro h' _ _ _ _ e; rcases Nat.eq_or_ne h' h with rfl | hne
    · simp [allHS, MPos.handle, MPos.hs] at e
    · simpa [allHS, MPos.handle, MPos.hs, Ne.symm hne] using e
  case hacode => simp [tupd_apply, MPos.apre]
  case hpf => simp [PF, CSt.set, upd_apply, p1, p4]
  case hhand =>
    intro h' s e; have := hG.hand h' s e
    have hc := hG.hcur h rfl
    have hne : h' ≠ h := by rintro rfl; simp_all
    obtain ⟨q1, q2⟩ := this
    refine ⟨fun j' ℓ' e => ?_, fun u b j' ℓ' e => ?_⟩
    · obtain ⟨r1, r2, r3, r4, r5, r6, r7, r8, r9⟩ := q1 j' ℓ' e
      simp only [HFi]
      have : ℓ' ≠ 0 := by omega
      simp [CSt.set, upd_apply, tupd_apply, r1, r2, r3, r4, r5, r6, r7, r8, r9, this]
    · obtain ⟨r1, r2, r3, r4⟩ := q2 u b j' ℓ' e
      simp [HFt, CSt.set, upd_apply, r1, r2, r3, r4]
  case hH1 => exact hG.hH1
  case hH2 => exact hG.hH2
  case hcur => exact hG.hcur
  all_goals gen_side

end

/-- Every step of the calling thread. -/
theorem step0 {F : Nat → Int} {prog : List COp} {c : CSt} {a : Thr.St} {fl : Bool}
    {ops : List COp} {pos : MPos} {J H : Nat → Bool} {jv jx uh lh : Nat → Nat} {hs : Nat → Option HS}
    (hA : AReach (absProg prog) a) (hG : Good F c a ⟨ops, pos, J, H, jv, jx, hs, uh, lh⟩) :
    SafeStep F (absProg prog) (step F fl c 0) := by
  cases pos with
  | bnd =>
    cases ops with
    | nil =>
      have hc : c.code 0 = [] := hG.code
      exact ⟨c, by simp [step, hG.n0, hc], a, _, hA, hG⟩
    | cons o ops =>
      cases o with
      | newJob x => exact st_new hA hG
      | spawn h x => exact st_spawn0 hA hG
      | join h d => exact st_join0 hA hG
  | s1 h x j => loc0 (.s2 h x j)
  | s2 h x j => loc0 (.s3 h x j)
  | s3 h x j => loc0 (.s4 h x j)
  | s4 h x j => loc0 (.s5 h x j)
  | s5 h x j =>
    cases fl
    · exact st_s5 hA hG
    · loc0 (.s6n h x j)
  | s6n h x j => loc0 (.i1 h x j)
  | s6b h x j b => loc0 (.t1 h x j b)
  | i1 h x j => exact st_i1 hA hG
  | t1 h x j b => loc0 (.t2 h x j b)
  | t2 h x j b => loc0 (.t3 h x j b)
  | t3 h x j b => loc0 (.t4 h x j b)
  | t4 h x j b =>
    cases fl
    · exact st_t4 hA hG
    · loc0 (.t5f h x j b)
  | t5f h x j b => loc0 (.f1 h x j b)
  | f1 h x j b => loc0 (.f2 h x j b)
  | f2 h x j b => loc0 (.f3 h x j b)
  | f3 h x j b => exact st_f3 hA hG
  | f4 h j b ℓ => exact st_f4 hA hG
  | t5 h j u b ℓ => loc0 (.o1 h j u b ℓ)
  | o1 h j u b ℓ => loc0 (.o2 h j u b ℓ)
  | o2 h j u b ℓ => exact st_o2 hA hG
  | j1 h d s => loc0 (.j2 h d s)
  | j2 h d s =>
    cases s with
    | inl j ℓ => loc0 (.ji h d j ℓ)
    | thr u b j ℓ => loc0 (.jt1 h d u b j ℓ)
  | ji h d j ℓ => exact st_ji hA hG
  | jt1 h d u b j ℓ => exact st_jt1 hA hG
  | jt2 h d b j => loc0 (.jt3 h d b j)
  | jt3 h d b j => loc0 (.jt4 h d b j)
  | jt4 h d b j => exact st_jt4 hA hG
  | jg h d j => exact st_jg hA hG

end SafeC.ThrImpl

