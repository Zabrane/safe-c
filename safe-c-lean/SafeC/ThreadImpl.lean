-- The code of `safe-c-std/thread.h` (spawn, start, join, mutex_lock,
-- mutex_unlock) in a small language with a heap, pthread primitives and
-- every interleaving, plus the client that calls it. ThreadImplSound proves
-- it memory safe and a refinement of the abstract `spawn`/`join` of Thread.
import SafeC.Thread

namespace SafeC.ThrImpl

/-- `f` with `x` mapped to `v`. -/
def upd {β α : Type} [DecidableEq β] (f : β → α) (x : β) (v : α) : β → α :=
  fun y => if y = x then v else f y

/-! ## Syntax

Locals are named by `Key`. The fields of a `struct NAME t` handle (`t->run`,
`t->id`, `t->result`) are locals of the thread that owns the handle: the
checker keeps a `thread_t` from being sent, so only that thread touches it. -/

inductive Key where
  /-- A local of a thread.h function (`r`, `id`, `job` in spawn; `arg` in start). -/
  | tmp (i : Nat)
  /-- The client's job variable `x` (`struct job *_Owned`). -/
  | job (x : Nat)
  /-- `t->run`, `t->id`, `t->result` of the client's handle `h`. -/
  | run (h : Nat)
  | id (h : Nat)
  | res (h : Nat)
  /-- The client's `int` that receives `join`'s result. -/
  | out (d : Nat)
  deriving DecidableEq, Repr

inductive Val where
  | null
  /-- A `struct NAME_run` block from calloc. -/
  | run (b : Nat)
  /-- A job block. -/
  | job (j : Nat)
  /-- A `pthread_t`. -/
  | tid (u : Nat)
  | int (z : Int)
  /-- The job function `fn` (there is one; its behaviour is the parameter `F`). -/
  | fn
  deriving DecidableEq, Repr

/-- The fields of `struct NAME_run`. -/
inductive Field where
  | fn
  | job
  | result
  deriving DecidableEq, Repr

inductive Instr where
  /-- `x = NULL` -/
  | setNull (x : Key)
  /-- `x = y` -/
  | mov (x y : Key)
  /-- `x = fn`: the function argument of spawn. -/
  | setFn (x : Key)
  /-- `x = calloc(1, sizeof *x)`: null on failure, else a zeroed block. -/
  | calloc (x : Key)
  /-- `free(x)` of a run block. -/
  | free (x : Key)
  /-- `x->f = y` -/
  | store (x : Key) (f : Field) (y : Key)
  /-- `x->f = NULL`: what `_Take(x->f)` leaves behind. -/
  | storeNull (x : Key) (f : Field)
  /-- `y = x->f` -/
  | load (y x : Key) (f : Field)
  /-- `if (x == 0) z else nz`. -/
  | br (x : Key) (z nz : List Instr)
  /-- `ok = pthread_create(&id, NULL, start, x)`. -/
  | create (ok id x : Key)
  /-- `pthread_join(id, NULL)` -/
  | join (id : Key)
  /-- `y = fn(x)`: the job function takes the job `x` and frees it. -/
  | call (y x : Key)
  /-- `pthread_mutex_lock(&l->m)` -/
  | lock (l : Nat)
  /-- `pthread_mutex_unlock(&l->m)` -/
  | unlock (l : Nat)
  /-- The client's `x = malloc(...)` of a job (not thread.h's code). -/
  | newJob (x : Key)
  /-- Ghost: handle `h` was given the job in `x`. -/
  | gSpawned (h : Nat) (x : Key)
  /-- Ghost: join of handle `h` returned the int in `x`. -/
  | gJoined (h : Nat) (x : Key)

/-! ## thread.h

The locals of spawn (`r`, the pthread_create result, the job parameter, the
fn parameter, `id`) and of start (`arg`, `r->fn`, the result). -/

abbrev R : Key := .tmp 0
abbrev OK : Key := .tmp 1
abbrev J : Key := .tmp 2
abbrev FN : Key := .tmp 3
abbrev ID : Key := .tmp 4
abbrev Y : Key := .tmp 5
abbrev A : Key := .tmp 6

/-- `NAME_start(arg)`: `r = arg; r->result = r->fn(_Take(r->job)); return NULL;`.
The thread ends when the list runs out. -/
def startCode : List Instr :=
  [.load FN A .fn, .load J A .job, .storeNull A .job, .call Y J, .store A .result Y]

/-- `if (!r) { t->result = fn(job); return; }` -/
def inlCode (h : Nat) : List Instr := [.call (.res h) J]

/-- `t->id = id; t->run = r;` -/
def okCode (h : Nat) : List Instr := [.mov (.id h) ID, .mov (.run h) R]

/-- `t->result = fn(_Take(r->job)); free(r); return;` -/
def badCode (h : Nat) : List Instr := [.load J R .job, .storeNull R .job, .call (.res h) J, .free R]

/-- `r->fn = fn; r->job = job; if (pthread_create(&id, NULL, start, r) != 0) ...` -/
def thrCode (h : Nat) : List Instr :=
  [.setFn FN, .store R .fn FN, .store R .job J, .create OK ID R, .br OK (okCode h) (badCode h)]

/-- `t->run = NULL; t->id = NULL; r = calloc(1, sizeof *r); if (!r) ... else ...` -/
def spawnTail (h : Nat) : List Instr :=
  [.setNull (.run h), .setNull (.id h), .calloc R, .br R (inlCode h) (thrCode h)]

/-- The call `NAME_spawn(&h, fn, _Take(x))`: the job moves out of `x` into
spawn's parameter, then spawn's body. -/
def spawnCode (h x : Nat) : List Instr :=
  .mov J (.job x) :: .setNull (.job x) :: .gSpawned h J :: spawnTail h

/-- `return t->result;` -/
def jinCode (h d : Nat) : List Instr := [.mov (.out d) (.res h)]

/-- `pthread_join(t->id, NULL); t->id = NULL; result = r->result; free(r); return result;` -/
def jthCode (h d : Nat) : List Instr :=
  [.join (.id h), .setNull (.id h), .load (.out d) R .result, .free R]

/-- `d = NAME_join(&h)`: `r = _Take(t->run); if (!r) ... else ...`. -/
def joinCode (h d : Nat) : List Instr :=
  [.mov R (.run h), .setNull (.run h), .br R (jinCode h d) (jthCode h d), .gJoined h (.out d)]

/-! ## The client

The calling thread (thread 0) runs a list of these. Spawned threads run
`start`; the job function is one atomic step (see `call`). The client does no
`mutex_lock`/`mutex_unlock`: they touch nothing but the mutex, and
ThreadImplSound proves them for any thread in any state. -/

inductive COp where
  /-- `x = malloc(sizeof *x)` -/
  | newJob (x : Nat)
  /-- `NAME_spawn(&h, fn, _Take(x))` -/
  | spawn (h x : Nat)
  /-- `d = NAME_join(&h)` -/
  | join (h d : Nat)
  deriving DecidableEq, Repr

def opCode : COp → List Instr
  | .newJob x => [.newJob (.job x)]
  | .spawn h x => spawnCode h x
  | .join h d => joinCode h d

def expand : List COp → List Instr
  | [] => []
  | o :: os => opCode o ++ expand os

/-- What the compiler guarantees about the client, given the state before the
rest: which job variables hold a job (`J`) and which handles were spawned and
not yet joined (`H`). A spawn takes a full job variable and an idle handle; a
join takes a spawned handle; at the end every handle is joined and every job
was handed off. -/
def WF : (Nat → Bool) → (Nat → Bool) → List COp → Prop
  | J, H, [] => ∀ x, J x = false ∧ H x = false
  | J, H, .newJob x :: ops => J x = false ∧ WF (upd J x true) H ops
  | J, H, .spawn h x :: ops => J x = true ∧ H h = false ∧ WF (upd J x false) (upd H h true) ops
  | J, H, .join h _ :: ops => H h = true ∧ WF J (upd H h false) ops

/-! ## State -/

structure CSt where
  /-- Run blocks (calloc'd `struct NAME_run`): live, ghost owner thread, fields. -/
  rAlive : Nat → Bool
  rOwner : Nat → Nat
  rfld : Nat → Field → Val
  rnext : Nat
  /-- Job blocks: live, ghost owner thread. -/
  jAlive : Nat → Bool
  jOwner : Nat → Nat
  jnext : Nat
  /-- Threads `0 .. n - 1` exist; each has its remaining code and locals. -/
  n : Nat
  code : Nat → List Instr
  loc : Nat → Key → Val
  /-- `pthread_join` already returned for this thread. -/
  joined : Nat → Bool
  /-- Who holds each mutex. -/
  holder : Nat → Option Nat
  /-- Ghost: how many times fn ran on each job. -/
  calls : Nat → Nat
  /-- Ghost: what join returned for each job. -/
  got : Nat → Option Int
  /-- Ghost: the job handle `h` was given. -/
  hjob : Nat → Nat

def CSt.set (c : CSt) (t : Nat) (x : Key) (v : Val) : CSt :=
  { c with loc := upd c.loc t (upd (c.loc t) x v) }

inductive UB where
  | useAfterFree
  | doubleFree
  /-- An access to a block another thread owns: not ordered by pthread_create
  or pthread_join. -/
  | race
  /-- `pthread_join` of something that is not a joinable thread: never
  created, already joined, or the caller itself. -/
  | badJoin
  /-- Relocking a default mutex the thread holds, or unlocking one it does
  not: undefined for `PTHREAD_MUTEX_INITIALIZER` mutexes. -/
  | mutexMisuse
  deriving DecidableEq, Repr

inductive Out where
  | ok (c : CSt)
  | trap
  | ub (k : UB)

/-! ## Semantics

The pthread primitives, calloc and free are given their POSIX meaning here;
that is the trust that stays. Ownership of blocks is ghost state, as in
Thread.lean: a block belongs to one thread, and touching a block another
thread owns is a race. Ownership moves only along the two happens-before
edges pthread gives: `pthread_create` hands the new thread its argument
block and the job that block points to (everything the creator wrote before
the call is visible to it), and `pthread_join` hands the joiner everything
the joined thread owned (everything it wrote is visible after the join). So
an access by the owner is ordered after every earlier access by anyone. -/

/-- Thread `t` touches run block `b`. -/
def CSt.acc (c : CSt) (t b : Nat) (k : Out) : Out :=
  if c.rAlive b = true then (if c.rOwner b = t then k else .ub .race) else .ub .useAfterFree

def isZero : Val → Bool
  | .null => true
  | .int 0 => true
  | _ => false

/-- Instruction `i` of thread `t`. `c` has `t`'s code advanced; `c0` is the
state before, which a blocked instruction returns. `fail` says whether a
calloc or pthread_create here fails. `F j` is what fn returns for job `j`. -/
def exec (F : Nat → Int) (fail : Bool) (c0 c : CSt) (t : Nat) : Instr → Out
  | .setNull x => .ok (c.set t x .null)
  | .mov x y => .ok (c.set t x (c.loc t y))
  | .setFn x => .ok (c.set t x .fn)
  | .calloc x =>
    if fail then .ok (c.set t x .null) else
    .ok ({ c with rAlive := upd c.rAlive c.rnext true, rOwner := upd c.rOwner c.rnext t,
                  rfld := upd c.rfld c.rnext (fun _ => .null), rnext := c.rnext + 1 }.set t x (.run c.rnext))
  | .free x =>
    match c.loc t x with
    | .null => .ok c
    | .run b =>
      if c.rAlive b = true then
        (if c.rOwner b = t then .ok { c with rAlive := upd c.rAlive b false } else .ub .race)
      else .ub .doubleFree
    | _ => .trap
  | .store x f y =>
    match c.loc t x with
    | .run b => c.acc t b (.ok { c with rfld := upd c.rfld b (upd (c.rfld b) f (c.loc t y)) })
    | _ => .trap
  | .storeNull x f =>
    match c.loc t x with
    | .run b => c.acc t b (.ok { c with rfld := upd c.rfld b (upd (c.rfld b) f .null) })
    | _ => .trap
  | .load y x f =>
    match c.loc t x with
    | .run b => c.acc t b (.ok (c.set t y (c.rfld b f)))
    | _ => .trap
  | .br x z nz =>
    .ok { c with code := upd c.code t ((if isZero (c.loc t x) then z else nz) ++ c.code t) }
  | .create ok id x =>
    if fail then .ok (c.set t ok (.int 1)) else
    match c.loc t x with
    | .run b =>
      let u := c.n
      -- The new thread gets the argument block and the job it points to, if
      -- the creator owns them.
      .ok (({ c with n := u + 1, code := upd c.code u startCode,
                     loc := upd c.loc u (fun k => if k = A then .run b else .null),
                     rOwner := fun b' => if b' = b ∧ c.rOwner b = t then u else c.rOwner b',
                     jOwner := fun j => if c.rfld b .job = Val.job j ∧ c.jOwner j = t then u else c.jOwner j
                  }.set t id (.tid u)).set t ok (.int 0))
    | _ => .trap
  | .join id =>
    match c.loc t id with
    | .tid u =>
      if u < c.n ∧ u ≠ t ∧ c.joined u = false then
        if c.code u = [] then
          .ok { c with joined := upd c.joined u true,
                       rOwner := fun b => if c.rOwner b = u then t else c.rOwner b,
                       jOwner := fun j => if c.jOwner j = u then t else c.jOwner j }
        else .ok c0
      else .ub .badJoin
    | _ => .ub .badJoin
  | .call y x =>
    match c.loc t x with
    | .job j =>
      if c.jAlive j = true then
        (if c.jOwner j = t then
          .ok ({ c with jAlive := upd c.jAlive j false, calls := upd c.calls j (c.calls j + 1) }.set t y (.int (F j)))
        else .ub .race)
      else .ub .useAfterFree
    | _ => .trap
  | .lock l =>
    match c.holder l with
    | none => .ok { c with holder := upd c.holder l (some t) }
    | some u => if u = t then .ub .mutexMisuse else .ok c0
  | .unlock l => if c.holder l = some t then .ok { c with holder := upd c.holder l none } else .ub .mutexMisuse
  | .newJob x =>
    .ok ({ c with jAlive := upd c.jAlive c.jnext true, jOwner := upd c.jOwner c.jnext t,
                  jnext := c.jnext + 1 }.set t x (.job c.jnext))
  | .gSpawned h x =>
    match c.loc t x with
    | .job j => .ok { c with hjob := upd c.hjob h j }
    | _ => .ok c
  | .gJoined h x =>
    match c.loc t x with
    | .int v => .ok { c with got := upd c.got (c.hjob h) (some v) }
    | _ => .ok c

/-- One step of thread `t`; a finished, missing or blocked thread does nothing. -/
def step (F : Nat → Int) (fail : Bool) (c : CSt) (t : Nat) : Out :=
  if t < c.n then
    match c.code t with
    | [] => .ok c
    | i :: rest => exec F fail c { c with code := upd c.code t rest } t i
  else .ok c

def init (prog : List COp) : CSt :=
  { rAlive := fun _ => false, rOwner := fun _ => 0, rfld := fun _ _ => .null, rnext := 0,
    jAlive := fun _ => false, jOwner := fun _ => 0, jnext := 0, n := 1,
    code := fun t => if t = 0 then expand prog else [], loc := fun _ _ => .null,
    joined := fun _ => false, holder := fun _ => none, calls := fun _ => 0,
    got := fun _ => none, hjob := fun _ => 0 }

/-- `sched k` runs at step `k`; `fail k` says whether a calloc or
pthread_create at step `k` fails. Every interleaving and every pattern of
allocation and thread-creation failures is some pair. -/
def run (F : Nat → Int) (prog : List COp) (sched : Nat → Nat) (fail : Nat → Bool) : Nat → Out
  | 0 => .ok (init prog)
  | k + 1 =>
    match run F prog sched fail k with
    | .ok c => step F (fail k) c (sched k)
    | o => o

/-! ## The abstract program

The same client in Thread.lean's language: job variable `x` is local `2x`,
handle `h` is local `2h+1`, and the job function is function 1, which frees
its parameter. -/

def trans : COp → Thr.Stmt
  | .newJob x => .new (2 * x)
  | .spawn h x => .spawn 1 (2 * x) (2 * h + 1)
  | .join h _ => .join (2 * h + 1)

def workerF : Thr.Fn := ⟨[.own], [], [.free 0]⟩

def absProg (prog : List COp) : List Thr.Fn := [⟨[], [], prog.map trans⟩, workerF]

end SafeC.ThrImpl
