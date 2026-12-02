-- The theorems for ThreadImpl: thread.h's spawn, start and join, run by a
-- client the compiler accepts, under every schedule and every pattern of
-- calloc and pthread_create failures, are memory safe and refine the abstract
-- spawn/join of Thread.lean; mutex_lock/mutex_unlock refine abstract lock/unlock.
import SafeC.ThreadImplMain

namespace SafeC.ThrImpl

/-! ## One step of any thread -/

theorem step_safe {F : Nat → Int} {prog : List COp} {c : CSt} {a : Thr.St} {g : Gh} {fl : Bool}
    (hA : AReach (absProg prog) a) (hG : Good F c a g) (t : Nat) :
    SafeStep F (absProg prog) (step F fl c t) := by
  by_cases htn : t < c.n
  rotate_left
  · exact ⟨c, by simp [step, htn], a, g, hA, hG⟩
  rcases Nat.eq_zero_or_pos t with rfl | ht0
  · obtain ⟨ops, pos, J, H, jv, jx, hs, uh, lh⟩ := g
    exact step0 hA hG
  rcases hG.thr t ht0 htn with ⟨-, hc⟩ | ⟨b, j, ℓ, hh⟩
  · exact ⟨c, by simp [step, htn, hc], a, g, hA, hG⟩
  have hcf := (hG.child _ _ _ _ _ hh).1
  by_cases h3 : c.code t = startCode.drop 3
  · exact child_step_call hA hG htn hh hcf h3
  · exact child_step_local hA hG htn hh hcf h3

/-! ## The initial state -/

theorem good_init (F : Nat → Int) (prog : List COp) (hwf : WF (fun _ => false) (fun _ => false) prog) :
    Good F (init prog) (Thr.init (absProg prog))
      ⟨prog, .bnd, fun _ => false, fun _ => false, fun _ => 0, fun _ => 0, fun _ => none,
        fun _ => 0, fun _ => 0⟩ := by
  constructor
  case code => simp [init, MPos.code]
  case acode => simp [Thr.init, absProg, MPos.apre]
  case wf => exact hwf
  case pf => trivial
  case calls => intro j; simp [init]
  all_goals first
    | (intros; simp_all [init, Thr.init, allHS, MPos.handle]; done)
    | (simp [init, Thr.init]; done)
    | (intros; simp_all [allHS, MPos.handle]; done)
    | (intro u h0 hn; simp [init] at hn; omega)
    | rfl

/-- Every reachable state of the implementation is ok and keeps the invariant. -/
theorem run_inv (F : Nat → Int) (prog : List COp) (hwf : WF (fun _ => false) (fun _ => false) prog)
    (sched : Nat → Nat) (fail : Nat → Bool) (k : Nat) :
    ∃ c, run F prog sched fail k = .ok c ∧ Inv F prog c := by
  induction k with
  | zero => exact ⟨_, rfl, _, _, .init, good_init F prog hwf⟩
  | succ k ih =>
    obtain ⟨c, hc, a, g, hA, hG⟩ := ih
    obtain ⟨c', hs, hn⟩ := step_safe (fl := fail k) hA hG (sched k)
    exact ⟨c', by simp [run, hc, hs], hn⟩

/-! ## Memory safety -/

/-- **Memory safety of thread.h.** For every client the compiler accepts
(`WF`), every schedule and every pattern of calloc and pthread_create
failures, no step is UB: no use after free or double free of a run block or
a job, no access to a run block or job that is not ordered after every
earlier access by pthread_create or pthread_join (so no race on
`r->result`), no bad pthread_join. No step traps either. -/
theorem thread_impl_safe (F : Nat → Int) (prog : List COp)
    (hwf : WF (fun _ => false) (fun _ => false) prog) (sched : Nat → Nat) (fail : Nat → Bool)
    (k : Nat) : ∃ c, run F prog sched fail k = .ok c :=
  (run_inv F prog hwf sched fail k).imp fun _ h => h.1

/-! ## Refinement -/

/-- fn runs at most once on each job, at every point of every run. -/
theorem thread_impl_once (F : Nat → Int) (prog : List COp)
    (hwf : WF (fun _ => false) (fun _ => false) prog) (sched : Nat → Nat) (fail : Nat → Bool)
    (k : Nat) (c : CSt) (hc : run F prog sched fail k = .ok c) (j : Nat) : c.calls j ≤ 1 := by
  obtain ⟨c', hc', _, _, _, hG⟩ := run_inv F prog hwf sched fail k
  rw [hc] at hc'; cases hc'
  rw [hG.calls j]; split <;> omega

/-- Every join returns fn's result for the job its handle was given:
`got j` is set by the step that ends `NAME_join`, from the value it returns. -/
theorem thread_impl_join_result (F : Nat → Int) (prog : List COp)
    (hwf : WF (fun _ => false) (fun _ => false) prog) (sched : Nat → Nat) (fail : Nat → Bool)
    (k : Nat) (c : CSt) (hc : run F prog sched fail k = .ok c) (j : Nat) (v : Int)
    (hv : c.got j = some v) : v = F j := by
  obtain ⟨c', hc', _, _, _, hG⟩ := run_inv F prog hwf sched fail k
  rw [hc] at hc'; cases hc'
  exact hG.got j v hv

theorem expand_eq_nil {ops : List COp} (h : expand ops = []) : ops = [] := by
  cases ops with
  | nil => rfl
  | cons o os => cases o <;> simp [expand, opCode, spawnCode, joinCode] at h

/-- When the calling thread has run the whole client: every job was run by
fn exactly once and is gone, no run block is left (no leak), and every
pthread was joined. -/
theorem thread_impl_end (F : Nat → Int) (prog : List COp)
    (hwf : WF (fun _ => false) (fun _ => false) prog) (sched : Nat → Nat) (fail : Nat → Bool)
    (k : Nat) (c : CSt) (hc : run F prog sched fail k = .ok c) (hend : c.code 0 = []) :
    (∀ b, c.rAlive b = false) ∧ (∀ j, j < c.jnext → c.calls j = 1 ∧ c.jAlive j = false) ∧
      ∀ u, 0 < u → u < c.n → c.joined u = true := by
  obtain ⟨c', hc', a, g, _, hG⟩ := run_inv F prog hwf sched fail k
  rw [hc] at hc'; cases hc'
  have hcode := hG.code
  rw [hend] at hcode
  have hpos : g.pos = .bnd := by
    have := (List.append_eq_nil_iff.1 hcode.symm).1
    cases hp : g.pos <;> rw [hp] at this <;> simp [MPos.code, spawnTail, inlCode, thrCode, okCode,
      badCode] at this ⊢
  have hops : g.ops = [] := expand_eq_nil (List.append_eq_nil_iff.1 hcode.symm).2
  have hwf' := hG.wf
  rw [hops] at hwf'
  have hnone : ∀ h, allHS g h = none := by
    intro h; simp only [allHS, hpos, MPos.handle]
    cases e : g.hs h
    · rfl
    · have := hG.hH1 h (by simp [e]); rw [(hwf' h).2] at this; cases this
  have hdead : ∀ j, c.jAlive j = false := by
    intro j; cases e : c.jAlive j
    · rfl
    · rcases hG.jobs j e with ⟨x, hx, -⟩ | hj | ⟨h, _, _, _, e'⟩
      · rw [(hwf' x).1] at hx; cases hx
      · rw [hpos] at hj; cases hj
      · rw [hnone] at e'; cases e'
  refine ⟨fun b => ?_, fun j hj => ?_, fun u h0 hn => ?_⟩
  · cases e : c.rAlive b
    · rfl
    · rcases hG.blocks b e with ⟨h, _, _, _, e'⟩ | e'
      · rw [hnone] at e'; cases e'
      · rw [hpos] at e'; cases e'
  · have := hG.calls j; rw [hdead j] at this; simp [Nat.not_le.2 hj] at this; exact ⟨this, hdead j⟩
  · rcases hG.thr u h0 hn with ⟨h1, -⟩ | ⟨_, _, _, e⟩
    · exact h1
    · rw [hnone] at e; cases e

/-- Abstract runs only look at the schedule before the step they reach. -/
theorem thr_run_congr {P : List Thr.Fn} {s1 s2 : Nat → Nat} (k : Nat) (h : ∀ i, i < k → s1 i = s2 i) :
    Thr.run [] P s1 k = Thr.run [] P s2 k := by
  induction k with
  | zero => rfl
  | succ k ih =>
    simp only [Thr.run]; rw [ih (fun i hi => h i (by omega)), h k (by omega)]

theorem AReach.run {P : List Thr.Fn} {a : Thr.St} (hA : AReach P a) :
    ∃ sched k, Thr.run [] P sched k = .ok a := by
  induction hA with
  | init => exact ⟨fun _ => 0, 0, rfl⟩
  | step t _ hs ih =>
    obtain ⟨sched, k, hk⟩ := ih
    refine ⟨fun i => if i < k then sched i else t, k + 1, ?_⟩
    simp only [Thr.run]
    rw [thr_run_congr k (s2 := sched) (fun i hi => by simp [hi]), hk]
    simp [hs]

/-- **Refinement.** Every state the implementation reaches, under any
schedule and any failures, is matched by a state the abstract program of
Thread.lean (the same client, with `thread_spawn`/`thread_join` and a worker
that frees its job) reaches under some schedule, with the same live jobs.
The proof is a simulation: each implementation step is zero or one abstract
steps, except the inline call of fn (no run block, or pthread_create failed),
which is the abstract spawn followed at once by the abstract worker's whole
run. When the client is done, so is the abstract main thread. -/
theorem thread_impl_refines (F : Nat → Int) (prog : List COp)
    (hwf : WF (fun _ => false) (fun _ => false) prog) (sched : Nat → Nat) (fail : Nat → Bool)
    (k : Nat) (c : CSt) (hc : run F prog sched fail k = .ok c) :
    ∃ asched ak a, Thr.run [] (absProg prog) asched ak = .ok a ∧ a.alive = c.jAlive ∧
      a.next = c.jnext ∧ (c.code 0 = [] → a.code 0 = []) := by
  obtain ⟨c', hc', a, g, hA, hG⟩ := run_inv F prog hwf sched fail k
  rw [hc] at hc'; cases hc'
  obtain ⟨asched, ak, hr⟩ := hA.run
  refine ⟨asched, ak, a, hr, hG.aAlive, hG.aNext, fun hend => ?_⟩
  have hcode := hG.code
  rw [hend] at hcode
  have h1 := (List.append_eq_nil_iff.1 hcode.symm)
  have hpos : g.pos = .bnd := by
    cases hp : g.pos <;> rw [hp] at h1 <;> simp [MPos.code, spawnTail, inlCode, thrCode, okCode,
      badCode] at h1 ⊢
  rw [hG.acode, hpos, expand_eq_nil h1.2]; rfl

/-! ## Mutex

`mutex_lock(l)` is `pthread_mutex_lock(&l->m)` and `mutex_unlock(l)` is
`pthread_mutex_unlock(&l->m)`; in the model each is the one instruction
`lock l`/`unlock l` with POSIX semantics for a default mutex. -/

/-- `mutex_lock` by a thread that does not hold the mutex: it takes a free
mutex and blocks on a held one, as the abstract `lock` does, and the holders
stay equal. -/
theorem mutex_lock_refines {F : Nat → Int} {fl : Bool} {G : List Thr.GK} {P : List Thr.Fn}
    (c0 c : CSt) (a0 a : Thr.St) (t l : Nat) (hh : a.holder = c.holder) (hnot : c.holder l ≠ some t) :
    (c.holder l = none ∧ exec F fl c0 c t (.lock l) = .ok { c with holder := upd c.holder l (some t) } ∧
      Thr.exec1 G P a0 a t (.lock l) = .ok { a with holder := Thr.upd a.holder l (some t) } ∧
      Thr.upd a.holder l (some t) = upd c.holder l (some t)) ∨
    (c.holder l ≠ none ∧ exec F fl c0 c t (.lock l) = .ok c0 ∧ Thr.exec1 G P a0 a t (.lock l) = .ok a0) := by
  cases e : c.holder l with
  | none =>
    left; refine ⟨rfl, by simp [exec, e], by simp [Thr.exec1, hh, e], ?_⟩
    funext y; simp [tupd_apply, upd_apply, hh]
  | some u =>
    have : u ≠ t := by rintro rfl; exact hnot e
    right; exact ⟨by simp, by simp [exec, e, this], by simp [Thr.exec1, hh, e]⟩

/-- `mutex_unlock` by the holder releases it, as the abstract `unlock` does. -/
theorem mutex_unlock_refines {F : Nat → Int} {fl : Bool} {G : List Thr.GK} {P : List Thr.Fn}
    (c0 c : CSt) (a0 a : Thr.St) (t l : Nat) (hh : a.holder = c.holder) (hheld : c.holder l = some t) :
    exec F fl c0 c t (.unlock l) = .ok { c with holder := upd c.holder l none } ∧
      Thr.exec1 G P a0 a t (.unlock l) = .ok { a with holder := Thr.upd a.holder l none } ∧
      Thr.upd a.holder l none = upd c.holder l none := by
  refine ⟨by simp [exec, hheld], by simp [Thr.exec1, hh, hheld], ?_⟩
  funext y; simp [tupd_apply, upd_apply, hh]

/-- The two uses POSIX leaves undefined for a default mutex, relocking it
and unlocking one the thread does not hold, are exactly the ones the
abstract checker rejects (and the abstract semantics deadlocks or traps on). -/
theorem mutex_misuse {F : Nat → Int} {fl : Bool} (c0 c : CSt) (t l : Nat) :
    (c.holder l = some t → exec F fl c0 c t (.lock l) = .ub .mutexMisuse) ∧
    (c.holder l ≠ some t → exec F fl c0 c t (.unlock l) = .ub .mutexMisuse) ∧
    (∀ R G P D (A : Thr.Abs), A.held.contains l = true → Thr.chk1 R G P D A (.lock l) = none) ∧
    (∀ R G P D (A : Thr.Abs), A.held.contains l = false → Thr.chk1 R G P D A (.unlock l) = none) := by
  refine ⟨fun h => by simp [exec, h], fun h => by simp [exec, h], fun R G P D A h => by
    simp at h; simp [Thr.chk1, h], fun R G P D A h => by simp at h; simp [Thr.chk1, h]⟩

/-- A mutex step changes nothing thread.h's invariant reads. -/
theorem Good.holder {F : Nat → Int} {c : CSt} {a : Thr.St} {g : Gh} (hG : Good F c a g)
    (hd : Nat → Option Nat) : Good F { c with holder := hd } a g :=
  ⟨hG.code, hG.acode, hG.wf, hG.pf, hG.vars, hG.hand, hG.hH1, hG.hH2, hG.hcur, hG.child, hG.lown,
    hG.thr, hG.freshU, hG.freshB, hG.freshJ, hG.blocks, hG.jobs, hG.calls, hG.got, hG.aAlive,
    hG.aNext, hG.aN, hG.n0⟩

/-! ## The hypotheses are not vacuous

A client the compiler accepts, and runs of it down each of spawn's three
paths, computed by the kernel: the thread path (thread 1 runs while the
caller waits in join), calloc failing, and pthread_create failing (step 11 is
the create). Each ends with fn run once, its result returned, and no run
block left. -/

def demo : List COp := [.newJob 0, .spawn 0 0, .join 0 0]

theorem demo_wf : WF (fun _ => false) (fun _ => false) demo := by
  simp [demo, WF, upd_apply]

def demoEnd (o : Out) : Bool :=
  match o with
  | .ok c => (c.code 0).isEmpty && c.calls 0 == 1 && c.got 0 == some 7 && !c.rAlive 0
  | _ => false

example : demoEnd (run (fun _ => 7) demo (fun k => k % 2) (fun _ => false) 60) = true := by decide
example : demoEnd (run (fun _ => 7) demo (fun _ => 0) (fun _ => true) 30) = true := by decide
example : demoEnd (run (fun _ => 7) demo (fun _ => 0) (fun k => k == 11) 30) = true := by decide

#print axioms thread_impl_safe
#print axioms thread_impl_once
#print axioms thread_impl_join_result
#print axioms thread_impl_end
#print axioms thread_impl_refines
#print axioms mutex_lock_refines
#print axioms mutex_unlock_refines
#print axioms mutex_misuse

end SafeC.ThrImpl
