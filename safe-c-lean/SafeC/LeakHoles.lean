-- Leak examples: accepted idioms (with the theorem applied for all fuel) and rejected leaks,
-- each run in the kernel to a state that still holds a block nothing returned or let go.
import SafeC.LeakSound
namespace SafeC.Leak

/-- Locals: 0 `head`, 1 `n`, 2 `next`. Field `false` is `next`. -/
def vs3 : List Nat := [0, 1, 2]

/-- The outcome ends (returns or falls off) with block `b` still allocated, not
returned and not let go. -/
def keeps (b : Nat) : Out → Bool
  | .ok st => st.alive b && !st.gone b
  | .ret st v => st.alive b && v != .heap b && !st.gone b
  | _ => false

/-- The outcome ends with no block allocated except what is returned or let go. -/
def clean (n : Nat) : Out → Bool
  | .ok st => (List.range n).all fun b => !st.alive b || st.gone b
  | .ret st v => (List.range n).all fun b => !st.alive b || v == .heap b || st.gone b
  | _ => false

/-! ## Accepted -/

/-- ```c
struct node *_Owned head = calloc(1, sizeof *head);
{ struct node *_Owned n = calloc(1, sizeof *n); head->next = n; }
while (head) { struct node *_Owned next = _Take(head->next); free(head); head = next; }
``` -/
def listFree : Stmt :=
  .seq (.alloc 0 true)
    (.seq (.decl 1 (.seq (.alloc 1 true) (.putF 0 false 1)))
      (.wh 0 (.decl 2 (.seq (.takeF 2 0 false) (.seq (.free 0) (.move 0 2))))))

theorem listFree_ok : check vs3 false listFree = true := by decide
theorem listFree_runs : clean 2 (run listFree) = true := by decide

/-- `p = calloc(...); (void)_Take(p);`: let go on purpose. -/
def letGo : Stmt := .seq (.alloc 0 true) (.letgo 0)
theorem letGo_ok : check vs3 false letGo = true := by decide

/-- `p = calloc(...); return p;` -/
def retOwner : Stmt := .seq (.alloc 0 true) (.ret (some 0))
theorem retOwner_ok : check vs3 false retOwner = true := by decide

/-- `p = calloc(...); if (!p) return; free(p);` with `malloc` failing: a
pointer tested null holds nothing. -/
def nullTest (ok : Bool) : Stmt := .seq (.alloc 0 ok) (.ifnull 0 (.ret none) (.free 0))
theorem nullTest_ok (ok : Bool) : check vs3 false (nullTest ok) = true := by cases ok <;> decide

/-- A struct with two owning fields: both set, each taken out and freed, then the struct. -/
def twoFields : Stmt :=
  .seq (.alloc 0 true)
    (.seq (.decl 1 (.seq (.alloc 1 true) (.putF 0 false 1)))
      (.seq (.decl 1 (.seq (.alloc 1 true) (.putF 0 true 1)))
        (.seq (.decl 1 (.seq (.takeF 1 0 false) (.ifnullF 1 false (.ifnullF 1 true (.free 1) (.letgo 1)) (.letgo 1))))
          (.seq (.decl 1 (.seq (.takeF 1 0 true) (.ifnullF 1 false (.ifnullF 1 true (.free 1) (.letgo 1)) (.letgo 1))))
            (.free 0)))))

theorem twoFields_ok : check vs3 true twoFields = true := by decide
theorem twoFields_runs : clean 3 (run twoFields) = true := by decide

/-- A loop that declares its owner again each time round and frees it. -/
def loopFree : Stmt := .loop 3 (.decl 1 (.seq (.alloc 1 true) (.free 1)))
theorem loopFree_ok : check vs3 false loopFree = true := by decide

theorem idioms_sound (fuel : Nat) :
    (exec fuel St.init listFree).isUB = false ∧ (exec fuel St.init twoFields).isUB = false ∧
    (∀ st v, exec fuel St.init retOwner = .ret st v → Final st v) ∧
    (∀ st, exec fuel St.init letGo = .ok st → Final st .null) :=
  ⟨(leak_sound _ _ _ listFree_ok fuel).1, (leak_sound _ _ _ twoFields_ok fuel).1,
   (leak_sound _ _ _ retOwner_ok fuel).2.1, (leak_sound _ _ _ letGo_ok fuel).2.2⟩

/-! ## Rejected: each leaks block 0 or 1 in the run -/

/-- `p = calloc(...); return;` -/
def leakRet : Stmt := .seq (.alloc 0 true) (.ret none)
theorem leakRet_rejected : check vs3 false leakRet = false := by decide
theorem leakRet_leaks : keeps 0 (run leakRet) = true := by decide

/-- `p = calloc(...); p = calloc(...); free(p);`: given another value. -/
def leakAssign : Stmt := .seq (.alloc 0 true) (.seq (.alloc 0 true) (.free 0))
theorem leakAssign_rejected : check vs3 false leakAssign = false := by decide
theorem leakAssign_leaks : keeps 0 (run leakAssign) = true := by decide

/-- `for (...) { T *_Owned p = calloc(...); }`: the loop declares it again. -/
def leakLoop : Stmt := .loop 2 (.decl 1 (.alloc 1 true))
theorem leakLoop_rejected : check vs3 false leakLoop = false := by decide
theorem leakLoop_leaks : keeps 0 (run leakLoop) = true := by decide

/-- `if (c) free(p);`: freed on one path only (the compiler's "may still own memory"). -/
def leakPath : Stmt := .seq (.alloc 0 true) (.branch false (.free 0) .skip)
theorem leakPath_rejected : check vs3 false leakPath = false := by decide
theorem leakPath_leaks : keeps 0 (run leakPath) = true := by decide

/-- `free(head)` while `head->next` holds a node: the struct is freed before its field. -/
def leakStruct : Stmt :=
  .seq (.alloc 0 true) (.seq (.decl 1 (.seq (.alloc 1 true) (.putF 0 false 1))) (.free 0))
theorem leakStruct_rejected : check vs3 false leakStruct = false := by decide
theorem leakStruct_leaks : keeps 1 (run leakStruct) = true := by decide

/-- `head->next = n;` twice: an owning field given a value while it holds one. -/
def leakField : Stmt :=
  .seq (.alloc 0 true)
    (.seq (.decl 1 (.seq (.alloc 1 true) (.putF 0 false 1)))
      (.seq (.decl 1 (.seq (.alloc 1 true) (.putF 0 false 1)))
        (.wh 0 (.decl 2 (.seq (.takeF 2 0 false) (.seq (.free 0) (.move 0 2)))))))
theorem leakField_rejected : check vs3 false leakField = false := by decide
theorem leakField_leaks : keeps 1 (run leakField) = true := by decide

/-- `{ struct node *_Owned n = calloc(...); }`: a struct field on the stack (scalar
replaced) that still holds an owner when its block ends. -/
def leakScope : Stmt := .decl 1 (.alloc 1 true)
theorem leakScope_rejected : check vs3 false leakScope = false := by decide
theorem leakScope_leaks : keeps 0 (run leakScope) = true := by decide

#print axioms leak_sound
#print axioms idioms_sound

end SafeC.Leak
