-- A global holds no owner (rules.md section 4): the leak checker is per function, and a global's
-- state at a function's entry is unknown to it, so an owner put in a global can be overwritten by a
-- later call and lost. With the rule, every function ends with every block it allocated freed or
-- handed on, and no block outlives a call. Without it, `g = _Take(x)` called twice leaks.
namespace SafeC.GlobalOwn

def upd {α : Type} (f : Nat → α) (x : Nat) (v : α) : Nat → α := fun y => if y = x then v else f y

/-- Locals and globals hold a block or null. `alive b`: block `b` is allocated and not freed. -/
structure St where
  alive : Nat → Bool
  next : Nat
  loc : Nat → Option Nat
  glob : Nat → Option Nat

/-- A function body. Functions take no arguments; `main` is any sequence of calls. -/
inductive Stmt where
  | skip
  | seq (a b : Stmt)
  | branch (c : Bool) (a b : Stmt)
  /-- `x = malloc(...)` for an owner `x`. -/
  | new (x : Nat)
  /-- `free(_Take(x))`: `free(NULL)` does nothing. -/
  | free (x : Nat)
  /-- `x = _Take(y)`. -/
  | move (x y : Nat)
  /-- `*x`. -/
  | use (x : Nat)
  /-- `g = _Take(x)` for a global owner `g`. -/
  | setG (g x : Nat)
  /-- `x = _Take(g)` for a global owner `g`. -/
  | getG (x g : Nat)

/-- `ub`: double free or use after free. -/
inductive Out where
  | ok (st : St)
  | trap
  | ub

def Out.then (o : Out) (f : St → Out) : Out := match o with | .ok st => f st | o => o

def exec (st : St) : Stmt → Out
  | .skip => .ok st
  | .seq a b => (exec st a).then fun st' => exec st' b
  | .branch c a b => if c then exec st a else exec st b
  | .new x => .ok { st with alive := upd st.alive st.next true, next := st.next + 1,
                            loc := upd st.loc x (some st.next) }
  | .free x =>
    match st.loc x with
    | none => .ok st
    | some b => if st.alive b then .ok { st with alive := upd st.alive b false, loc := upd st.loc x none }
                else .ub
  | .move x y => .ok { st with loc := upd (upd st.loc x (st.loc y)) y none }
  | .use x =>
    match st.loc x with
    | none => .trap
    | some b => if st.alive b then .ok st else .ub
  | .setG g x => .ok { st with glob := upd st.glob g (st.loc x), loc := upd st.loc x none }
  | .getG x g => .ok { st with loc := upd st.loc x (st.glob g), glob := upd st.glob g none }

/-- A call starts with every local null; globals and the heap carry over. -/
def St.enter (st : St) : St := { st with loc := fun _ => none }

/-- Run the calls `cs` of functions `fs` in order; a call to a function that does not exist does nothing. -/
def run (fs : List Stmt) : St → List Nat → Out
  | st, [] => .ok st
  | st, c :: cs => (exec st.enter (fs[c]?.getD .skip)).then fun st' => run fs st' cs

def St.init : St := ⟨fun _ => false, 0, fun _ => none, fun _ => none⟩

/-! ## The checker

Per function, as the leak checker: `H` is the set of locals that hold an owner. Without the rule a
global owner is a place to hand an owner on (`g = _Take(x)`) or take one from (`x = _Take(g)`), as an
owning field is, but its state at entry is unknown, so a store cannot be checked against it. -/

structure Rules where
  /-- `global-owner`: no global is an owner. -/
  noOwnerGlobal : Bool

def Rules.full : Rules := ⟨true⟩

def rm (H : List Nat) (x : Nat) : List Nat := H.filter (· ≠ x)

def chk (R : Rules) (H : List Nat) : Stmt → Option (List Nat)
  | .skip => some H
  | .seq a b => (chk R H a).bind fun H' => chk R H' b
  | .branch _ a b =>
    match chk R H a, chk R H b with
    | some Ha, some Hb => if Ha = Hb then some Ha else none
    | _, _ => none
  | .new x => if x ∈ H then none else some (x :: H)
  | .free x => if x ∈ H then some (rm H x) else none
  | .move x y => if x ∉ H ∧ y ∈ H ∧ x ≠ y then some (x :: rm H y) else none
  | .use x => if x ∈ H then some H else none
  | .setG _ x => if R.noOwnerGlobal then none else if x ∈ H then some (rm H x) else none
  | .getG x _ => if R.noOwnerGlobal then none else if x ∈ H then none else some (x :: H)

/-- A function is accepted when it ends holding nothing. -/
def chkFn (R : Rules) (s : Stmt) : Bool := chk R [] s == some []

/-! ## Soundness -/

/-- Exactly the locals in `H` hold a live block, no two the same, and every live block is held. -/
structure Inv (H : List Nat) (st : St) : Prop where
  held : ∀ x, x ∈ H → ∃ b, st.loc x = some b ∧ st.alive b = true
  null : ∀ x, x ∉ H → st.loc x = none
  uniq : ∀ x y b, st.loc x = some b → st.loc y = some b → x = y
  owned : ∀ b, st.alive b = true → ∃ x, st.loc x = some b
  fresh : ∀ b, st.alive b = true → b < st.next
  freshL : ∀ x b, st.loc x = some b → b < st.next

theorem mem_rm {H : List Nat} {x y : Nat} : x ∈ rm H y ↔ x ∈ H ∧ x ≠ y := by
  simp [rm, List.mem_filter]

theorem exec_sound (s : Stmt) : ∀ (H H' : List Nat) (st : St), chk Rules.full H s = some H' → Inv H st →
    (exec st s = .trap) ∨ ∃ st', exec st s = .ok st' ∧ Inv H' st' ∧ st'.glob = st.glob := by
  induction s with
  | skip => intro H H' st h I; simp [chk] at h; subst h; exact .inr ⟨st, rfl, I, rfl⟩
  | seq a b iha ihb =>
    intro H H' st h I
    simp only [chk, Option.bind_eq_some_iff] at h
    obtain ⟨H1, h1, h2⟩ := h
    rcases iha H H1 st h1 I with ht | ⟨st1, e1, I1, g1⟩
    · left; simp [exec, ht, Out.then]
    rcases ihb H1 H' st1 h2 I1 with ht | ⟨st2, e2, I2, g2⟩
    · left; simp [exec, e1, ht, Out.then]
    · right; exact ⟨st2, by simp [exec, e1, e2, Out.then], I2, g2.trans g1⟩
  | branch c a b iha ihb =>
    intro H H' st h I
    simp only [chk] at h
    cases ea : chk Rules.full H a <;> cases eb : chk Rules.full H b <;> simp [ea, eb] at h
    rename_i Ha Hb
    obtain ⟨rfl, rfl⟩ := h
    cases c
    · simpa [exec] using ihb H Ha st eb I
    · simpa [exec] using iha H Ha st ea I
  | new x =>
    intro H H' st h I
    simp only [chk] at h
    split at h
    · cases h
    rename_i hx; cases h; right
    refine ⟨_, rfl, ⟨?_, ?_, ?_, ?_, ?_, ?_⟩, rfl⟩
    · intro y hy; by_cases e : y = x
      · subst e; exact ⟨st.next, by simp [upd]⟩
      · have hy' : y ∈ H := by simpa [e] using hy
        obtain ⟨b, h1, h2⟩ := I.held y hy'
        exact ⟨b, by simp [upd, e, h1], by have := I.freshL y b h1; simp [upd, Nat.ne_of_lt this, h2]⟩
    · intro y hy; have e : y ≠ x := fun e => hy (by simp [e])
      have : y ∉ H := fun m => hy (by simp [m])
      simp [upd, e, I.null y this]
    · intro y z b hy hz
      simp only [upd] at hy hz
      by_cases ey : y = x <;> by_cases ez : z = x <;> simp [ey, ez] at hy hz
      · subst ey ez; rfl
      · subst ey; subst hy; exact absurd (I.freshL z _ hz) (Nat.lt_irrefl _)
      · subst ez; subst hz; exact absurd (I.freshL y _ hy) (Nat.lt_irrefl _)
      · exact I.uniq y z b hy hz
    · intro b hb; simp only [upd] at hb
      by_cases eb : b = st.next
      · subst eb; exact ⟨x, by simp [upd]⟩
      · simp [eb] at hb; obtain ⟨y, hy⟩ := I.owned b hb
        have ey : y ≠ x := by intro e; subst e; rw [I.null y hx] at hy; cases hy
        exact ⟨y, by simp [upd, ey, hy]⟩
    · intro b hb; simp only [upd] at hb ⊢
      by_cases eb : b = st.next
      · omega
      · simp [eb] at hb; have := I.fresh b hb; omega
    · intro y b hy; simp only [upd] at hy ⊢
      by_cases ey : y = x
      · simp [ey] at hy; omega
      · simp [ey] at hy; have := I.freshL y b hy; omega
  | free x =>
    intro H H' st h I
    simp only [chk] at h
    split at h
    · rename_i hx; cases h; right
      obtain ⟨b, hb, ha⟩ := I.held x hx
      refine ⟨{ st with alive := upd st.alive b false, loc := upd st.loc x none }, by simp [exec, hb, ha], ⟨?_, ?_, ?_, ?_, ?_, ?_⟩, rfl⟩
      · intro y hy; rw [mem_rm] at hy
        obtain ⟨c, h1, h2⟩ := I.held y hy.1
        have : c ≠ b := by intro e; subst e; exact hy.2 (I.uniq y x c h1 hb)
        exact ⟨c, by simp [upd, hy.2, h1], by simp [upd, this, h2]⟩
      · intro y hy; simp only [upd]; by_cases e : y = x
        · simp [e]
        · simp [e]; exact I.null y (fun m => hy (mem_rm.2 ⟨m, e⟩))
      · intro y z c hy hz; simp only [upd] at hy hz
        by_cases ey : y = x <;> by_cases ez : z = x <;> simp [ey, ez] at hy hz
        exact I.uniq y z c hy hz
      · intro c hc; simp only [upd] at hc
        by_cases ec : c = b
        · simp [ec] at hc
        · simp [ec] at hc; obtain ⟨y, hy⟩ := I.owned c hc
          have ey : y ≠ x := by intro e; subst e; rw [hb] at hy; cases hy; exact ec rfl
          exact ⟨y, by simp [upd, ey, hy]⟩
      · intro c hc; simp only [upd] at hc
        by_cases ec : c = b
        · simp [ec] at hc
        · simp [ec] at hc; exact I.fresh c hc
      · intro y c hy; simp only [upd] at hy
        by_cases ey : y = x
        · simp [ey] at hy
        · simp [ey] at hy; exact I.freshL y c hy
    · cases h
  | move x y =>
    intro H H' st h I
    simp only [chk] at h
    split at h
    · rename_i hc; obtain ⟨hx, hy, hne⟩ := hc; cases h; right
      obtain ⟨b, hb, ha⟩ := I.held y hy
      have lx := I.null x hx
      refine ⟨_, rfl, ⟨?_, ?_, ?_, ?_, ?_, ?_⟩, rfl⟩
      · intro z hz; simp only [List.mem_cons, mem_rm] at hz
        rcases hz with e | ⟨hz, ez⟩
        · subst e; exact ⟨b, by simp [upd, hne, hb], ha⟩
        · have ezx : z ≠ x := by intro e; subst e; exact hx hz
          obtain ⟨c, h1, h2⟩ := I.held z hz
          exact ⟨c, by simp [upd, ez, ezx, h1], h2⟩
      · intro z hz; simp only [List.mem_cons, mem_rm, not_or, not_and] at hz
        simp only [upd]; by_cases ez : z = y
        · simp [ez]
        · have ezx : z ≠ x := hz.1
          simp [ez, ezx]; exact I.null z (fun m => hz.2 m ez)
      · intro z w c hz hw; simp only [upd] at hz hw
        by_cases ezy : z = y <;> by_cases ewy : w = y <;> simp [ezy, ewy] at hz hw
        by_cases ezx : z = x <;> by_cases ewx : w = x <;> simp [ezx, ewx] at hz hw
        · subst ezx ewx; rfl
        · subst ezx; rw [hb] at hz; cases hz; exact absurd (I.uniq w y b hw hb) ewy
        · subst ewx; rw [hb] at hw; cases hw; exact absurd (I.uniq z y b hz hb) ezy
        · exact I.uniq z w c hz hw
      · intro c hc; obtain ⟨z, hz⟩ := I.owned c hc
        by_cases ezy : z = y
        · subst ezy; rw [hb] at hz; cases hz; exact ⟨x, by simp [upd, hne, hb]⟩
        · have ezx : z ≠ x := by intro e; subst e; rw [lx] at hz; cases hz
          exact ⟨z, by simp [upd, ezy, ezx, hz]⟩
      · exact I.fresh
      · intro z c hz; simp only [upd] at hz
        by_cases ezy : z = y
        · simp [ezy] at hz
        · by_cases ezx : z = x
          · simp [ezy, ezx] at hz; first | exact I.freshL y c hz | exact I.freshL y c hz.2
          · simp [ezy, ezx] at hz; exact I.freshL z c hz
    · cases h
  | use x =>
    intro H H' st h I
    simp only [chk] at h
    split at h
    · rename_i hx; cases h; right
      obtain ⟨b, hb, ha⟩ := I.held x hx
      exact ⟨st, by simp [exec, hb, ha], I, rfl⟩
    · cases h
  | setG g x => intro H H' st h; simp [chk, Rules.full] at h
  | getG x g => intro H H' st h; simp [chk, Rules.full] at h

/-- No block is allocated: what holds between calls when no global is an owner. -/
def Empty (st : St) : Prop := ∀ b, st.alive b = false

/-- Main theorem: when every function passes the checker with no global owner, then for any sequence of
calls, the run has no double free and no use after free (`ub`), and after each call every block it
allocated is freed, so nothing leaks across calls. -/
theorem globalOwn_sound (fs : List Stmt) (hfs : ∀ s ∈ fs, chkFn Rules.full s = true) :
    ∀ (cs : List Nat) (st : St), Empty st → run fs st cs = .trap ∨ ∃ st', run fs st cs = .ok st' ∧ Empty st' := by
  intro cs
  induction cs with
  | nil => intro st e; exact .inr ⟨st, rfl, e⟩
  | cons c cs ih =>
    intro st e
    have hs : chkFn Rules.full (fs[c]?.getD .skip) = true := by
      cases h : fs[c]? with
      | none => rfl
      | some s => exact hfs s (List.mem_of_getElem? h)
    have hc : chk Rules.full [] (fs[c]?.getD .skip) = some [] := by simpa [chkFn] using hs
    have I0 : Inv [] st.enter := ⟨by simp, by simp [St.enter], by simp [St.enter],
      fun b hb => by simp [St.enter, e b] at hb, fun b hb => by simp [St.enter, e b] at hb,
      by simp [St.enter]⟩
    rcases exec_sound _ [] [] st.enter hc I0 with ht | ⟨st1, e1, I1, _⟩
    · left; simp [run, ht, Out.then]
    · have E1 : Empty st1 := by
        intro b; cases hb : st1.alive b
        · rfl
        · obtain ⟨x, hx⟩ := I1.owned b hb; rw [I1.null x (by simp)] at hx; cases hx
      have := ih st1 E1
      simpa [run, e1, Out.then] using this

/-- The same with "never `ub`" spelled out, from the start state. -/
theorem globalOwn_no_ub (fs : List Stmt) (hfs : ∀ s ∈ fs, chkFn Rules.full s = true) (cs : List Nat) :
    run fs St.init cs ≠ .ub := by
  rcases globalOwn_sound fs hfs cs St.init (fun _ => rfl) with h | ⟨st', h, _⟩ <;> rw [h] <;> simp

/-! ## Accepted programs -/

/-- `void f(void) { int *_Owned a = malloc(4); int *_Owned b = _Take(a); *b; if (c) { free(_Take(b)); }
else { free(_Take(b)); } }`, called any number of times. -/
def okFn : Stmt := .seq (.new 0) (.seq (.move 1 0) (.seq (.use 1) (.branch true (.free 1) (.free 1))))

theorem okFn_accepted : chkFn Rules.full okFn = true := by decide

theorem ok_sound (cs : List Nat) : run [okFn, .skip] St.init cs ≠ .ub :=
  globalOwn_no_ub _ (by intro s hs; simp at hs; rcases hs with rfl | rfl <;> decide) cs

/-! ## Holes: the rule is needed -/

/-- `int *_Owned g; void f(void) { int *_Owned x = malloc(4); g = _Take(x); }`: the per-function check
accepts it with the rule off (the owner is handed on to `g`), and two calls leave block 0 allocated
with no local or global holding it. -/
def leakFn : Stmt := .seq (.new 0) (.setG 0 0)

theorem leakFn_rejected : chkFn Rules.full leakFn = false := by decide
theorem leakFn_accepted_without : chkFn ⟨false⟩ leakFn = true := by decide

/-- Block 0 is lost: allocated, and no global or local holds it. -/
def Lost (st : St) (b : Nat) : Prop := st.alive b = true ∧ (∀ g, st.glob g ≠ some b) ∧ (∀ x, st.loc x ≠ some b)

theorem need_noOwnerGlobal : ∃ st, run [leakFn] St.init [0, 0] = .ok st ∧ Lost st 0 := by
  refine ⟨_, rfl, ?_, ?_, ?_⟩
  · decide
  · intro g; simp [run, exec, Out.then, upd, St.enter, St.init]; split <;> simp
  · intro x; simp [run, exec, Out.then, upd, St.enter, St.init]

/-- `void g2(void) { int *_Owned x = _Take(g); free(_Take(x)); }` is also accepted with the rule off;
it is safe here (the take nulls `g`), so the hole is the leak, not a double free. -/
def takeFn : Stmt := .seq (.getG 0 0) (.free 0)
theorem takeFn_accepted_without : chkFn ⟨false⟩ takeFn = true := by decide

end SafeC.GlobalOwn
