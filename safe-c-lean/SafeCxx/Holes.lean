-- Safe C++ borrow rules: known bug patterns are rejected, their safe neighbours accepted, and the two
-- readings of rules 3 and 4 that the model had to fix are shown unsound.
import SafeCxx.Sound
namespace SafeCxx

open Ins

def cap : Nat := 4
def v : Base := .var 0
def s : Base := .var 1
def vv : Base := .var 2
def w : Base := .var 3
def x : Base := .var 4
def fV : Nat := 0
def fW : Nat := 1
def fB : Nat := 2

def pl (b : Base) (os : List Op := []) : Ex := ⟨.place b, os⟩
def ld (b : Base) (os : List Op := []) : Loan := applyOps cap os ⟨b, []⟩

/-! ## Invalidation (rule 4) -/

/-- `int& r = v[0]; v.push_back(1); r;` -/
theorem elem_then_push : check cap [bor 0 (pl v [.own]), modify (pl v), use 0] = false := by decide +kernel
theorem elem_no_push : check cap [bor 0 (pl v [.own]), use 0] = true := by decide +kernel

/-- `int& r = s.v[0]; s.v.push_back(1); r;` is rejected; `s.w.push_back(1)` instead is not (fields are disjoint). -/
theorem field_elem_push : check cap [bor 0 (pl s [.fld fV, .own]), modify (pl s [.fld fV]), use 0] = false := by decide +kernel
theorem field_elem_other : check cap [bor 0 (pl s [.fld fV, .own]), modify (pl s [.fld fW]), use 0] = true := by decide +kernel

/-- `int& r = vv[0][0]; vv[0].push_back({}); r;` -/
theorem nested_push : check cap [bor 0 (pl vv [.own, .own]), modify (pl vv [.own]), use 0] = false := by decide +kernel

/-- `auto& r = s.get(); s.b.push_back(1); r;`: a method result `s.*` may be inside `s.b`. -/
theorem method_then_field : check cap [bor 0 (pl s [.own]), modify (pl s [.fld fB]), use 0] = false := by decide +kernel

/-- `std::span<int> sp = v; auto it = sp.begin(); v.push_back(1); *it;`: the iterator adds nothing to `v.*`. -/
theorem iter_from_view : check cap [bor 0 (pl v [.own]), bor 1 ⟨.held 0, [.thru]⟩, modify (pl v), use 1] = false := by decide +kernel
theorem iter_from_view_loan : (applyOps cap [.thru] (ld v [.own])) = ld v [.own] := by decide +kernel

/-- `vector<int>& r = v; v.push_back(1); r;`: the object itself stays put. -/
theorem whole_then_push : check cap [bor 0 (pl v), modify (pl v), use 0] = true := by decide +kernel

/-- A path past the cap: `s.a.b.c.d` with cap 4 saturates, and any change under it invalidates it. -/
theorem capped : check cap [bor 0 (pl s [.fld 0, .fld 1, .fld 2, .fld 3, .fld 4]), modify (pl s [.fld 0, .fld 1, .fld 2, .fld 3]), use 0] = false := by decide +kernel

/-! ## Call exclusivity (rule 5) -/

/-- `f(v, v[0])` with `f(vector<int>&, const int&)`. -/
theorem call_alias : callOk [⟨true, [ld v]⟩, ⟨false, [ld v [.own]]⟩] = false := by decide +kernel
theorem call_disjoint : callOk [⟨true, [ld v]⟩, ⟨false, [ld w [.own]]⟩] = true := by decide +kernel
theorem call_fields : callOk [⟨true, [ld s [.fld fV]]⟩, ⟨false, [ld s [.fld fW, .own]]⟩] = true := by decide +kernel
theorem call_both_const : callOk [⟨false, [ld v]⟩, ⟨false, [ld v [.own]]⟩] = true := by decide +kernel

/-! ## Scope (rule 6) -/

/-- `int* p; { int x; p = &x; } *p;` -/
theorem scope_end : check cap [bor 0 (pl x), endScope x, use 0] = false := by decide +kernel
/-- `try { int x; p = &x; throw 1; } catch (...) { *p; }`: the throw ends the scope of `x`. -/
theorem scope_throw : check cap [bor 0 (pl x [.fld 0]), endScope x, endScope v, use 0] = false := by decide +kernel
/-- Borrowing a variable whose scope ended gives a dead borrow. -/
theorem scope_late : check cap [endScope x, bor 0 (pl x), use 0] = false := by decide +kernel
theorem scope_other : check cap [bor 0 (pl x), endScope v, use 0] = true := by decide +kernel

/-! ## Rule 4 as stated is unsound

`struct S { vector<int> v; vector<int>& vec() { return v; } int& first() { return v[0]; } };`
`int& r = s.first(); s.vec().push_back(1); r;`: both calls borrow from the owner `s`, so both loans are
`s.*`. Rule 4 as stated sees no difference between `Q = s.*` and `P = s.*` and keeps `r`, but `r` points
into the buffer `push_back` replaced. The `*` in each stands for a different place. -/

def firstThenVec : List Ins := [bor 0 (pl s [.own]), modify (pl s [.own]), use 0]

theorem firstThenVec_stated : checkStated cap firstThenVec = true := by decide +kernel
theorem firstThenVec_fixed : check cap firstThenVec = false := by decide +kernel

/-- The cost of the fix: `auto& a = vv[1]; vv[0].push_back(x); a;` is safe but now rejected. -/
theorem rows_cost : checkStated cap [bor 0 (pl vv [.own]), modify (pl vv [.own]), use 0] = true ∧
    check cap [bor 0 (pl vv [.own]), modify (pl vv [.own]), use 0] = false := by decide +kernel

def h0 : Heap := ⟨fun _ _ => 0, fun _ _ => 0⟩
def q0 : List CEl := [.fld fV, .buf 0]
def h1 : Heap := ⟨fun b c => if b = s ∧ c = q0 then 1 else 0, fun _ _ => 0⟩

theorem h1_write : Write s [.fld fV] h0 h1 where
  frame b' c hn := by
    refine ⟨?_, rfl⟩
    show (if b' = s ∧ c = q0 then 1 else 0) = 0
    rw [if_neg]; rintro ⟨rfl, rfl⟩; exact hn ⟨rfl, ⟨[.buf 0], rfl⟩⟩
  inline c hn := by
    show (if s = s ∧ c = q0 then 1 else 0) = 0
    rw [if_neg]; rintro ⟨-, rfl⟩; exact hn ⟨[], 0, [], rfl⟩

/-- The run that `checkStated` accepts reaches a use of freed memory. -/
theorem firstThenVec_bad : Bad (CSt.init h0) firstThenVec := by
  refine .step (.bor (cs := [(s, q0)]) (.place (.own q0 .nil))) ?_
  refine .step (.modify (cs := [(s, [.fld fV])]) (b := s) (p := [.fld fV]) (.place (.own [.fld fV] .nil))
    (List.mem_singleton.2 rfl) h1_write) ?_
  refine .use (x := (s, q0, 0)) (List.mem_singleton.2 rfl) (Or.inr ?_)
  show (if s = s ∧ q0 = q0 then 1 else 0) ≠ 0
  simp

/-- The general statement: some write at a place of `P` frees a place of `Q` that rule 4 as stated keeps. -/
theorem stated_unsound : ∃ Q P q p h h', Conc Q q ∧ Conc P p ∧ Write s p h h' ∧ h'.addr s q ≠ h.addr s q ∧
    flagStated cap ⟨s, Q⟩ ⟨s, P⟩ = false :=
  ⟨[.star], [.star], q0, [.fld fV], h0, h1, .star q0 .nil, .star [.fld fV] .nil, h1_write, by
    show (if s = s ∧ q0 = q0 then 1 else 0) ≠ 0; simp, by decide⟩

/-! ## Rule 3 with a one-element `*` is unsound

`s.get().a` and `s.self().b` are `s.*.a` and `s.*.b`. Compared element by element with `*` matching one
element, they are disjoint; but `get()` may return `s.b`, and then the first is inside the second. -/

theorem elementwise_unsound : ovElem [.star, .fld 0] [.star, .fld 1] = false ∧
    Conc [.star, .fld 0] [.fld 1, .fld 0] ∧ Conc [.star, .fld 1] [.fld 1] ∧ [CEl.fld 1] <+: [.fld 1, .fld 0] :=
  ⟨by decide, .star [.fld 1] (.fld .nil), .star [] (.fld .nil), ⟨[.fld 0], rfl⟩⟩

/-- With `*` matching the rest, as the checker does, they may overlap and `f(s.get().a, s.self().b)` with a
mutable first argument is rejected. -/
theorem tail_rejects : callOk [⟨true, [ld s [.own, .fld 0]]⟩, ⟨false, [ld s [.own, .fld 1]]⟩] = false := by decide +kernel

/-- The cost: `f(v[0].x, v[1].y)` with a mutable first argument is rejected too. -/
theorem tail_cost : callOk [⟨true, [ld v [.own, .fld 0]]⟩, ⟨false, [ld v [.own, .fld 1]]⟩] = false := by decide +kernel

end SafeCxx
