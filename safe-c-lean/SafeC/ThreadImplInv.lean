-- The invariant for ThreadImpl: where the calling thread is in thread.h's
-- code, what each handle holds, and the abstract Thread.lean state it maps to.
import SafeC.ThreadImpl

namespace SafeC.ThrImpl

/-- Abstract states reachable from `Thr.init P` by `Thr.step` (no globals). -/
inductive AReach (P : List Thr.Fn) : Thr.St → Prop
  | init : AReach P (Thr.init P)
  | step {a a' : Thr.St} (t : Nat) : AReach P a → Thr.step [] P a t = .ok a' → AReach P a'

/-- A handle spawned and not yet joined. `ℓ` is the abstract thread the
abstract spawn made. -/
inductive HS where
  /-- No thread was started: fn ran on the caller, `t->result` holds it. -/
  | inl (j ℓ : Nat)
  /-- Thread `u` runs start on run block `b` with job `j`. -/
  | thr (u b j ℓ : Nat)
  deriving DecidableEq

def HS.ℓ : HS → Nat
  | .inl _ ℓ => ℓ
  | .thr _ _ _ ℓ => ℓ

/-- Where the calling thread is: between two client ops (`bnd`), or partway
through spawn or join of handle `h`. One position per instruction of
spawnCode/joinCode. `x` is the client's job variable, `j` the job, `b` the run
block, `u` the pthread, `ℓ` the abstract thread. -/
inductive MPos where
  | bnd
  | s1 (h x j : Nat) | s2 (h x j : Nat) | s3 (h x j : Nat) | s4 (h x j : Nat) | s5 (h x j : Nat)
  | s6n (h x j : Nat) | s6b (h x j b : Nat) | i1 (h x j : Nat)
  | t1 (h x j b : Nat) | t2 (h x j b : Nat) | t3 (h x j b : Nat) | t4 (h x j b : Nat)
  | t5f (h x j b : Nat) | f1 (h x j b : Nat) | f2 (h x j b : Nat) | f3 (h x j b : Nat)
  | f4 (h j b ℓ : Nat)
  | t5 (h j u b ℓ : Nat) | o1 (h j u b ℓ : Nat) | o2 (h j u b ℓ : Nat)
  | j1 (h d : Nat) (s : HS) | j2 (h d : Nat) (s : HS)
  | ji (h d j ℓ : Nat) | jt1 (h d u b j ℓ : Nat)
  | jt2 (h d b j : Nat) | jt3 (h d b j : Nat) | jt4 (h d b j : Nat) | jg (h d j : Nat)

/-- What is left of the current op's code. -/
def MPos.code : MPos → List Instr
  | .bnd => []
  | .s1 h x _ => .setNull (.job x) :: .gSpawned h J :: spawnTail h
  | .s2 h _ _ => .gSpawned h J :: spawnTail h
  | .s3 h _ _ => spawnTail h
  | .s4 h _ _ => [.setNull (.id h), .calloc R, .br R (inlCode h) (thrCode h)]
  | .s5 h _ _ => [.calloc R, .br R (inlCode h) (thrCode h)]
  | .s6n h _ _ | .s6b h _ _ _ => [.br R (inlCode h) (thrCode h)]
  | .i1 h _ _ => inlCode h
  | .t1 h _ _ _ => thrCode h
  | .t2 h _ _ _ => [.store R .fn FN, .store R .job J, .create OK ID R, .br OK (okCode h) (badCode h)]
  | .t3 h _ _ _ => [.store R .job J, .create OK ID R, .br OK (okCode h) (badCode h)]
  | .t4 h _ _ _ => [.create OK ID R, .br OK (okCode h) (badCode h)]
  | .t5f h _ _ _ | .t5 h _ _ _ _ => [.br OK (okCode h) (badCode h)]
  | .f1 h _ _ _ => badCode h
  | .f2 h _ _ _ => [.storeNull R .job, .call (.res h) J, .free R]
  | .f3 h _ _ _ => [.call (.res h) J, .free R]
  | .f4 _ _ _ _ => [.free R]
  | .o1 h _ _ _ _ => okCode h
  | .o2 h _ _ _ _ => [.mov (.run h) R]
  | .j1 h d _ => [.setNull (.run h), .br R (jinCode h d) (jthCode h d), .gJoined h (.out d)]
  | .j2 h d _ => [.br R (jinCode h d) (jthCode h d), .gJoined h (.out d)]
  | .ji h d _ _ => [.mov (.out d) (.res h), .gJoined h (.out d)]
  | .jt1 h d _ _ _ _ => [.join (.id h), .setNull (.id h), .load (.out d) R .result, .free R, .gJoined h (.out d)]
  | .jt2 h d _ _ => [.setNull (.id h), .load (.out d) R .result, .free R, .gJoined h (.out d)]
  | .jt3 h d _ _ => [.load (.out d) R .result, .free R, .gJoined h (.out d)]
  | .jt4 h d _ _ => [.free R, .gJoined h (.out d)]
  | .jg h d _ => [.gJoined h (.out d)]

/-- What is left of the current op in the abstract program. The abstract
spawn happens where the job leaves the calling thread: at a successful
pthread_create, or (no thread) at the inline call of fn, together with the
abstract thread's whole run. The abstract join happens at pthread_join, or
(inline) where join reads `t->result`. -/
def MPos.apre : MPos → List Thr.Stmt
  | .s1 h x _ | .s2 h x _ | .s3 h x _ | .s4 h x _ | .s5 h x _ | .s6n h x _ | .s6b h x _ _
  | .i1 h x _ | .t1 h x _ _ | .t2 h x _ _ | .t3 h x _ _ | .t4 h x _ _ | .t5f h x _ _
  | .f1 h x _ _ | .f2 h x _ _ | .f3 h x _ _ => [trans (.spawn h x)]
  | .j1 h d _ | .j2 h d _ | .ji h d _ _ | .jt1 h d _ _ _ _ => [trans (.join h d)]
  | _ => []

/-- The handle the current op works on. -/
def MPos.handle : MPos → Option Nat
  | .bnd => none
  | .s1 h .. | .s2 h .. | .s3 h .. | .s4 h .. | .s5 h .. | .s6n h .. | .s6b h .. | .i1 h ..
  | .t1 h .. | .t2 h .. | .t3 h .. | .t4 h .. | .t5f h .. | .f1 h .. | .f2 h .. | .f3 h ..
  | .f4 h .. | .t5 h .. | .o1 h .. | .o2 h .. | .j1 h .. | .j2 h .. | .ji h .. | .jt1 h ..
  | .jt2 h .. | .jt3 h .. | .jt4 h .. | .jg h .. => some h

/-- The current op is a spawn of this handle. -/
def MPos.spawnH : MPos → Option Nat
  | .s1 h .. | .s2 h .. | .s3 h .. | .s4 h .. | .s5 h .. | .s6n h .. | .s6b h .. | .i1 h ..
  | .t1 h .. | .t2 h .. | .t3 h .. | .t4 h .. | .t5f h .. | .f1 h .. | .f2 h .. | .f3 h ..
  | .f4 h .. | .t5 h .. | .o1 h .. | .o2 h .. => some h
  | _ => none

/-- The state of the current handle, once it has a thread (real or inline). -/
def MPos.hs : MPos → Option HS
  | .f4 _ j _ ℓ => some (.inl j ℓ)
  | .t5 _ j u b ℓ | .o1 _ j u b ℓ | .o2 _ j u b ℓ => some (.thr u b j ℓ)
  | .j1 _ _ s | .j2 _ _ s => some s
  | .ji _ _ j ℓ => some (.inl j ℓ)
  | .jt1 _ _ u b j ℓ => some (.thr u b j ℓ)
  | _ => none

/-- A run block the calling thread owns. -/
def MPos.blk : MPos → Option Nat
  | .s6b _ _ _ b | .t1 _ _ _ b | .t2 _ _ _ b | .t3 _ _ _ b | .t4 _ _ _ b | .t5f _ _ _ b
  | .f1 _ _ _ b | .f2 _ _ _ b | .f3 _ _ _ b | .f4 _ _ b _ | .jt2 _ _ b _ | .jt3 _ _ b _
  | .jt4 _ _ b _ => some b
  | _ => none

/-- A job the calling thread holds, on its way into a handle. -/
def MPos.job : MPos → Option Nat
  | .s1 _ _ j | .s2 _ _ j | .s3 _ _ j | .s4 _ _ j | .s5 _ _ j | .s6n _ _ j | .s6b _ _ j _ | .i1 _ _ j
  | .t1 _ _ j _ | .t2 _ _ j _ | .t3 _ _ j _ | .t4 _ _ j _ | .t5f _ _ j _ | .f1 _ _ j _
  | .f2 _ _ j _ | .f3 _ _ j _ => some j
  | _ => none

/-- Ghost state of the proof: the client ops after the current one, the
position in the current one, the static state after it (`WF`), what each job
variable holds (`jv`, and back from job to variable, `jx`), the state of each
handle not being worked on, and which handle each pthread (`uh`) and each
abstract thread (`lh`) belongs to. The back maps are functions, so two handles
never share a thread. -/
structure Gh where
  ops : List COp
  pos : MPos
  J : Nat → Bool
  H : Nat → Bool
  jv : Nat → Nat
  jx : Nat → Nat
  hs : Nat → Option HS
  uh : Nat → Nat
  lh : Nat → Nat

/-- Every live handle, the current one included. -/
def allHS (g : Gh) (h : Nat) : Option HS := if g.pos.handle = some h then g.pos.hs else g.hs h

section
variable (F : Nat → Int) (c : CSt) (a : Thr.St) (g : Gh)

/-- The job of a thread that has not called fn yet: alive, its own, and
abstract thread `ℓ` has `free(job)` left with the same job. -/
def JO (u j ℓ : Nat) : Prop :=
  c.jAlive j = true ∧ c.jOwner j = u ∧ a.code ℓ = [.free 0] ∧ a.loc ℓ 0 = .ptr j ∧ a.owner j = ℓ

/-- Thread `u` runs start on block `b` with job `j`, at one of its steps. -/
def CF (u b j ℓ : Nat) : Prop :=
  0 < u ∧ u < c.n ∧ c.joined u = false ∧ c.rAlive b = true ∧ c.rOwner b = u ∧
  c.loc u A = .run b ∧ j < c.jnext ∧ 0 < ℓ ∧ ℓ < a.n ∧
  (((c.code u = startCode ∨ c.code u = startCode.drop 1) ∧ c.rfld b .job = .job j ∧ JO c a u j ℓ) ∨
   ((c.code u = startCode.drop 2 ∨ c.code u = startCode.drop 3) ∧ c.loc u J = .job j ∧ JO c a u j ℓ) ∨
   (c.code u = startCode.drop 4 ∧ c.loc u Y = .int (F j) ∧ c.jAlive j = false ∧ a.code ℓ = []) ∨
   (c.code u = [] ∧ c.rfld b .result = .int (F j) ∧ c.jAlive j = false ∧ a.code ℓ = []))

/-- An inline handle's facts, `t->run` aside: `t->result` is fn's result. -/
def HFi (h j ℓ : Nat) : Prop :=
  c.loc 0 (.res h) = .int (F j) ∧ c.jAlive j = false ∧ j < c.jnext ∧ c.hjob h = j ∧
  a.loc 0 (2 * h + 1) = .tid ℓ ∧ 0 < ℓ ∧ ℓ < a.n ∧ a.code ℓ = []

def HFt (h j ℓ : Nat) : Prop := c.hjob h = j ∧ a.loc 0 (2 * h + 1) = .tid ℓ

/-- A handle between ops. -/
def HF (h : Nat) (s : HS) : Prop :=
  (∀ j ℓ, s = .inl j ℓ → c.loc 0 (.run h) = .null ∧ HFi F c a h j ℓ) ∧
  (∀ u b j ℓ, s = .thr u b j ℓ → c.loc 0 (.run h) = .run b ∧ c.loc 0 (.id h) = .tid u ∧ HFt c a h j ℓ)

/-- In the join of `h`, after `r = t->run`. -/
def JF (h : Nat) (s : HS) : Prop :=
  (∀ j ℓ, s = .inl j ℓ → c.loc 0 R = .null ∧ HFi F c a h j ℓ) ∧
  (∀ u b j ℓ, s = .thr u b j ℓ → c.loc 0 R = .run b ∧ c.loc 0 (.id h) = .tid u ∧ HFt c a h j ℓ)

/-- Spawn of `h` from job variable `x` with job `j`, before the abstract
spawn: the abstract job variable still holds the job. -/
def SC (h x j : Nat) : Prop :=
  c.loc 0 J = .job j ∧ c.jAlive j = true ∧ c.jOwner j = 0 ∧ j < c.jnext ∧ g.jx j = x ∧
  g.J x = false ∧ g.H h = true ∧ a.loc 0 (2 * x) = .ptr j ∧ a.owner j = 0

def SC4 (h x j : Nat) : Prop := SC c a g h x j ∧ c.hjob h = j ∧ c.loc 0 (.run h) = .null

def MB (b : Nat) : Prop := c.rAlive b = true ∧ c.rOwner b = 0

/-- What holds at each position. -/
def PF : MPos → Prop
  | .bnd => True
  | .s1 h x j | .s2 h x j => SC c a g h x j
  | .s3 h x j => SC c a g h x j ∧ c.hjob h = j
  | .s4 h x j | .s5 h x j | .i1 h x j => SC4 c a g h x j
  | .s6n h x j => SC4 c a g h x j ∧ c.loc 0 R = .null
  | .s6b h x j b | .t1 h x j b | .t2 h x j b | .t3 h x j b | .f2 h x j b | .f3 h x j b =>
    SC4 c a g h x j ∧ c.loc 0 R = .run b ∧ MB c b
  | .t4 h x j b | .f1 h x j b => SC4 c a g h x j ∧ c.loc 0 R = .run b ∧ MB c b ∧ c.rfld b .job = .job j
  | .t5f h x j b =>
    SC4 c a g h x j ∧ c.loc 0 R = .run b ∧ MB c b ∧ c.rfld b .job = .job j ∧ c.loc 0 OK = .int 1
  | .f4 h j b ℓ => c.loc 0 R = .run b ∧ MB c b ∧ c.loc 0 (.run h) = .null ∧ HFi F c a h j ℓ ∧ g.H h = true
  | .t5 h j u b ℓ =>
    c.loc 0 OK = .int 0 ∧ c.loc 0 ID = .tid u ∧ c.loc 0 R = .run b ∧ HFt c a h j ℓ ∧ g.H h = true
  | .o1 h j u b ℓ => c.loc 0 ID = .tid u ∧ c.loc 0 R = .run b ∧ HFt c a h j ℓ ∧ g.H h = true
  | .o2 h j u b ℓ => c.loc 0 (.id h) = .tid u ∧ c.loc 0 R = .run b ∧ HFt c a h j ℓ ∧ g.H h = true
  | .j1 h _ s | .j2 h _ s => JF F c a h s
  | .ji h _ j ℓ => HFi F c a h j ℓ
  | .jt1 h _ u b j ℓ => c.loc 0 R = .run b ∧ c.loc 0 (.id h) = .tid u ∧ HFt c a h j ℓ
  | .jt2 h _ b j | .jt3 h _ b j =>
    c.loc 0 R = .run b ∧ MB c b ∧ c.rfld b .result = .int (F j) ∧ c.hjob h = j
  | .jt4 h d b j => c.loc 0 R = .run b ∧ MB c b ∧ c.loc 0 (.out d) = .int (F j) ∧ c.hjob h = j
  | .jg h d j => c.loc 0 (.out d) = .int (F j) ∧ c.hjob h = j

end

structure Good (F : Nat → Int) (c : CSt) (a : Thr.St) (g : Gh) : Prop where
  code : c.code 0 = g.pos.code ++ expand g.ops
  acode : a.code 0 = g.pos.apre ++ g.ops.map trans
  wf : WF g.J g.H g.ops
  pf : PF F c a g g.pos
  vars : ∀ x, g.J x = true → c.loc 0 (.job x) = .job (g.jv x) ∧ c.jAlive (g.jv x) = true ∧
    c.jOwner (g.jv x) = 0 ∧ a.loc 0 (2 * x) = .ptr (g.jv x) ∧ a.owner (g.jv x) = 0 ∧ g.jx (g.jv x) = x
  hand : ∀ h s, g.hs h = some s → HF F c a h s
  hH1 : ∀ h, g.hs h ≠ none → g.H h = true
  hH2 : ∀ h, g.H h = true → g.hs h ≠ none ∨ g.pos.spawnH = some h
  hcur : ∀ h, g.pos.handle = some h → g.hs h = none
  child : ∀ h u b j ℓ, allHS g h = some (.thr u b j ℓ) → CF F c a u b j ℓ ∧ g.uh u = h
  lown : ∀ h s, allHS g h = some s → g.lh s.ℓ = h
  thr : ∀ u, 0 < u → u < c.n →
    (c.joined u = true ∧ c.code u = []) ∨ ∃ b j ℓ, allHS g (g.uh u) = some (.thr u b j ℓ)
  freshU : ∀ u, c.n ≤ u → c.joined u = false
  freshB : ∀ b, c.rnext ≤ b → c.rAlive b = false
  freshJ : ∀ j, c.jnext ≤ j → c.jAlive j = false
  blocks : ∀ b, c.rAlive b = true →
    (∃ h u j ℓ, allHS g h = some (.thr u b j ℓ)) ∨ g.pos.blk = some b
  jobs : ∀ j, c.jAlive j = true → (∃ x, g.J x = true ∧ g.jv x = j) ∨ g.pos.job = some j ∨
    ∃ h u b ℓ, allHS g h = some (.thr u b j ℓ)
  calls : ∀ j, c.calls j = if c.jAlive j = true ∨ c.jnext ≤ j then 0 else 1
  got : ∀ j v, c.got j = some v → v = F j
  aAlive : a.alive = c.jAlive
  aNext : a.next = c.jnext
  aN : 0 < a.n
  n0 : 0 < c.n

/-- The invariant: some reachable abstract state and some ghost state fit. -/
def Inv (F : Nat → Int) (prog : List COp) (c : CSt) : Prop :=
  ∃ a g, AReach (absProg prog) a ∧ Good F c a g

end SafeC.ThrImpl
