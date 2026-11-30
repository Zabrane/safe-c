-- A `_Private` struct's fields are used only by `_Trusted` functions (rules.md section 7): `thread.h`'s
-- `thread_t` keeps a thread id and a "not yet joined" flag, and `thread_join` trusts the flag (joining a
-- thread twice is UB, POSIX `pthread_join`). The trusted functions keep "a set flag names a thread not
-- yet joined, and no other set flag names it"; a field write from outside breaks it.
namespace SafeC.Private

def upd {α : Type} (f : Nat → α) (x : Nat) (v : α) : Nat → α := fun y => if y = x then v else f y

/-- A handle's fields. -/
structure H where
  id : Nat
  live : Bool

/-- `running i`: thread `i` started and is not joined. Handles are variables `h`. -/
structure St where
  running : Nat → Bool
  next : Nat
  hs : Nat → H

def St.init : St := ⟨fun _ => false, 0, fun _ => ⟨0, false⟩⟩

inductive Stmt where
  | skip
  | seq (a b : Stmt)
  | branch (c : Bool) (a b : Stmt)
  /-- `h = thread_spawn(f, arg)` (trusted). -/
  | spawn (h : Nat)
  /-- `thread_join(h)` (trusted): traps on a handle whose flag is clear, else joins the id. -/
  | join (h : Nat)
  /-- `h.joinable = b;` outside `thread.h`. -/
  | setLive (h : Nat) (b : Bool)
  /-- `h.id = n;` outside `thread.h`. -/
  | setId (h n : Nat)

/-- `ub`: joining a thread that is not running (already joined, or never started). -/
inductive Out where
  | ok (st : St)
  | trap
  | ub

def Out.then (o : Out) (f : St → Out) : Out := match o with | .ok st => f st | o => o

def exec (st : St) : Stmt → Out
  | .skip => .ok st
  | .seq a b => (exec st a).then fun st' => exec st' b
  | .branch c a b => if c then exec st a else exec st b
  | .spawn h => .ok ⟨upd st.running st.next true, st.next + 1, upd st.hs h ⟨st.next, true⟩⟩
  | .join h =>
    let x := st.hs h
    if x.live then
      if st.running x.id then .ok ⟨upd st.running x.id false, st.next, upd st.hs h ⟨x.id, false⟩⟩ else .ub
    else .trap
  | .setLive h b => .ok { st with hs := upd st.hs h ⟨(st.hs h).id, b⟩ }
  | .setId h n => .ok { st with hs := upd st.hs h ⟨n, (st.hs h).live⟩ }

structure Rules where
  /-- `private-field`. -/
  privateOnly : Bool

def Rules.full : Rules := ⟨true⟩

def chk (R : Rules) : Stmt → Bool
  | .seq a b => chk R a && chk R b
  | .branch _ a b => chk R a && chk R b
  | .setLive .. => !R.privateOnly
  | .setId .. => !R.privateOnly
  | _ => true

/-- What `thread.h` keeps. -/
structure Inv (st : St) : Prop where
  run : ∀ h, (st.hs h).live = true → st.running (st.hs h).id = true
  uniq : ∀ h h', (st.hs h).live = true → (st.hs h').live = true → (st.hs h).id = (st.hs h').id → h = h'
  fresh : ∀ h, (st.hs h).live = true → (st.hs h).id < st.next

theorem exec_sound (s : Stmt) : ∀ st, chk Rules.full s = true → Inv st →
    exec st s = .trap ∨ ∃ st', exec st s = .ok st' ∧ Inv st' := by
  induction s with
  | skip => intro st _ I; exact .inr ⟨st, rfl, I⟩
  | seq a b iha ihb =>
    intro st h I; simp [chk] at h
    rcases iha st h.1 I with e | ⟨st1, e1, I1⟩
    · left; simp [exec, e, Out.then]
    rcases ihb st1 h.2 I1 with e | ⟨st2, e2, I2⟩
    · left; simp [exec, e1, e, Out.then]
    · right; exact ⟨st2, by simp [exec, e1, e2, Out.then], I2⟩
  | branch c a b iha ihb =>
    intro st h I; simp [chk] at h
    cases c
    · simpa [exec] using ihb st h.2 I
    · simpa [exec] using iha st h.1 I
  | spawn h =>
    intro st _ I; right
    refine ⟨_, rfl, ⟨?_, ?_, ?_⟩⟩
    · intro g hg; by_cases e : g = h
      · subst e; simp [upd]
      · simp [upd, e] at hg ⊢; have := I.fresh g hg; simp [Nat.ne_of_lt this, I.run g hg]
    · intro g g' hg hg' hid
      by_cases e : g = h <;> by_cases e' : g' = h <;> simp [upd, e, e'] at hg hg' hid
      · subst e e'; rfl
      · have := I.fresh g' hg'; omega
      · have := I.fresh g hg; omega
      · exact I.uniq g g' hg hg' hid
    · intro g hg; by_cases e : g = h
      · subst e; simp [upd]
      · simp [upd, e] at hg ⊢; have := I.fresh g hg; omega
  | join h =>
    intro st _ I
    simp only [exec]
    cases hl : (st.hs h).live
    · left; simp
    · have hr := I.run h hl
      simp only [hr, ↓reduceIte]; right
      refine ⟨_, rfl, ⟨?_, ?_, ?_⟩⟩
      · intro g hg; by_cases e : g = h
        · subst e; simp [upd] at hg
        · simp [upd, e] at hg ⊢
          have ne : (st.hs g).id ≠ (st.hs h).id := fun hid => e (I.uniq g h hg hl hid)
          simp [ne, I.run g hg]
      · intro g g' hg hg' hid
        by_cases e : g = h <;> by_cases e' : g' = h <;> simp [upd, e, e'] at hg hg' hid
        exact I.uniq g g' hg hg' hid
      · intro g hg; by_cases e : g = h
        · subst e; simp [upd] at hg
        · simp [upd, e] at hg ⊢; exact I.fresh g hg
  | setLive h b => intro st hc; simp [chk, Rules.full] at hc
  | setId h n => intro st hc; simp [chk, Rules.full] at hc

/-- Main theorem: a program that uses `thread_t`'s fields only through `thread.h` never joins a thread
twice or joins one that never started. -/
theorem private_sound (s : Stmt) (h : chk Rules.full s = true) : exec St.init s ≠ .ub := by
  rcases exec_sound s St.init h ⟨by simp [St.init], by simp [St.init], by simp [St.init]⟩ with e | ⟨_, e, _⟩ <;>
    rw [e] <;> simp

/-- `a = spawn; b = spawn; join(a); join(b); join(a);`: the second `join(a)` traps (the flag is clear). -/
def good : Stmt := .seq (.spawn 0) (.seq (.spawn 1) (.seq (.join 0) (.seq (.join 1) (.join 0))))
theorem good_accepted : chk Rules.full good = true := by decide
theorem good_sound : exec St.init good ≠ .ub := private_sound good good_accepted

/-- `t = spawn; join(t); t.joinable = true; join(t);`: accepted without the rule, and joins twice. -/
def bad : Stmt := .seq (.spawn 0) (.seq (.join 0) (.seq (.setLive 0 true) (.join 0)))
theorem need_privateOnly : chk Rules.full bad = false ∧ chk ⟨false⟩ bad = true ∧
    (match exec St.init bad with | .ub => True | _ => False) := by
  refine ⟨by decide, by decide, ?_⟩
  simp [bad, exec, Out.then, upd, St.init]

end SafeC.Private
