# Safe C++ borrow rules in Lean

A model of the core borrow rules of Safe C++ (`-fsafe-cxx`) and proofs that they are sound against a small
abstract heap. The rules were modeled from their statement, not from the compiler source, so a mismatch
between the two is possible; the last section lists the places where the statement had to be read one way.

`./check.sh` builds these files with the Safe C model and fails on an unimported file or a skipped proof.

## Files

| File | What |
|---|---|
| `Defs.lean` | Paths and loans, the checker (rules 1 to 6), and the abstract heap and concrete runs it is judged by |
| `Sound.lean` | The soundness theorems |
| `Holes.lean` | Known bug patterns rejected, safe neighbours accepted, and two readings of the rules shown unsound |

## What is modeled

- **Paths (rule 1).** A base (`var`, `param`, `this`, `temp`) and elements `fld f` or `*`.
- **Creating borrows (rule 2).** From `&x` (path `x`) or from the loans another borrow holds, then `fld f`
  (adds `field f`), a call on an owner (adds `*`) and a call through a view or iterator (adds nothing if the
  loan already ends in `*`). Paths stop growing at a depth cap.
- **May overlap (rule 3)**, **invalidation (rule 4)**, **call exclusivity (rule 5)**, **scope (rule 6)**.
- **The heap.** A place is a base and a list of concrete steps: a field (the sub-object is inline) or a
  step into an owned heap buffer. An abstract `*` stands for any list of concrete steps. A modifying
  operation at place `p` may change anything at or inside `p`, but moves (frees) only what is under a
  buffer step below `p`.
- **Runs.** A program is a list of `bor r e`, `modify e`, `endScope b` and `use r`. A borrow remembers, for
  each loan, a place it may point to and that place's address at the time. A run is bad if it uses a borrow
  (directly, or through it in an expression) whose variable's scope ended or whose memory moved.

## Theorems

| Theorem | Says |
|---|---|
| `invalidation_complete` | (a) If a modifying operation at a place of `P` may free the place a loan `Q` points to, rule 4 flags `Q`. |
| `under_flag_cap`, `flag_complete` | (c) The same holds with paths saturated at the depth cap, for loans with bases. |
| `hit_eq` | When `Q` and `P` may overlap, rule 4's second condition is exactly "`Q` contains a `*`". |
| `excl_frame` | (b) If two loans do not may-overlap, a write at or inside a place of the first changes no address or content at or inside a place of the second. |
| `callOk_sound` | (b) For a call rule 5 accepts, every pair of arguments has that property in the direction of each mutable one. |
| `ops_sound` | Rule 2: the loan built for an expression covers every place the expression may evaluate to (with the cap). |
| `check_sound` | (d) and the whole checker: no run of an accepted program uses a borrow out of scope or after its memory was freed. |
| `endScope_kills`, `bor_dead` | (d) Ending a variable's scope invalidates every loan on it; a borrow of a variable already out of scope is invalid from the start. |

`Holes.lean` checks, with the checker as written: `int& r = v[0]; v.push_back(1); r` (rejected);
`f(v, v[0])` (rejected); `s.v[0]` then `s.v.push_back` (rejected) and `s.w.push_back` (accepted); `vv[0][0]`
then `vv[0].push_back` (rejected); `s.get()` (`s.*`) then a change to `s.b` (rejected); an iterator from a
view of `v` then `v.push_back` (rejected); a path past the cap; and use after a scope end or a throw.
`firstThenVec_bad` builds an actual bad run, so `check_sound` does not hold vacuously.

## Where the stated rules had to be read one way

1. **Rule 4 as stated is unsound when the equal parts contain `*`.** "A loan exactly equal to `P` is not
   invalidated" assumes equal paths name the same object. `s.*` and `s.*` can name different places:

   ```cpp
   struct S { std::vector<int> v; std::vector<int>& vec() { return v; } int& first() { return v[0]; } };
   int& r = s.first();     // loan s.*
   s.vec().push_back(1);   // modifies at s.*
   r;                      // r points into the old buffer
   ```

   `firstThenVec_stated` shows rule 4 as stated accepts it, `firstThenVec_bad` gives the run that reads
   freed memory, and `stated_unsound` states the general counterexample. The model treats a `*` in both
   paths at the same position as a difference. With that, under may-overlap rule 4 is just "`Q` contains a
   `*`, or is at the cap" (`hit_eq`). The cost: `auto& a = vv[1]; vv[0].push_back(x); a;` is now rejected.
2. **Rule 3: a `*` must match the whole rest of the other path, not one element.** `s.get().a` and
   `s.self().b` are `s.*.a` and `s.*.b`; compared element by element they look disjoint, but `get()` may
   return `s.b`, so the first is inside the second (`elementwise_unsound`). The model's `ov` returns true at
   the first `*`. The cost: `f(v[0].x, v[1].y)` with a mutable argument is rejected.
3. **Rule 2, "a call through a view adds nothing", needs the view's loans to end in `*`.** That holds for
   views made from owners (they got a `*` when made). For a view whose loan has no trailing `*` (a view of
   an inline array or of a field, if the compiler makes such loans) the model adds a `*` instead.
4. **A `*` means any number of steps, fields included.** The `s.*`-then-`s.b` pattern needs this: a method
   result may point at a field, not only into a buffer. The model's soundness depends on this reading.
5. **The depth-cap clause of rule 4 is needed**, for a capped path with no `*` (`s.a.b.c.d` past cap 4
   stands for anything under `s.a.b.c`, buffers included). No matching clause is needed for `P` at the cap.
6. **Rule 6 says nothing about borrowing a variable after its scope ended.** The model makes such a loan
   invalid from the start.

## Not modeled

- The allowlist of library functions and what each one is assumed to borrow, return or modify.
- The library's own correctness: that `std::vector`, `std::string` and the rest free only what rule 4
  assumes and keep their sub-objects inline.
- View classes (user-written `_View`-style types, view fields, lifetimebound annotations and their checks).
- `__unsafe` blocks and signatures.
- Lambdas and captures, coroutines, and borrows stored in objects or globals.
- Templates: the model is of one instantiated function.
- Function calls as a whole: a callee is not run. Rule 5 is checked on argument loans and its consequence
  proved for one write; what a callee returns is rule 2's `own` (somewhere inside the argument).
- Run-time bounds checks, the null check (smart pointers, optionals), and the move check (use after
  `std::move`).
- Control flow: the checker runs straight-line code. Branches, loops and the join of loan sets are not
  modeled; an exception into a handler is modeled only as the `endScope` of each variable it leaves.
- Temporaries' lifetime rules (end of full expression, lifetime extension when bound to a reference): a
  temporary is a base whose `endScope` the program must place.
- Reassigning a reference or a view (rebinding) beyond replacing a borrow's loans with `bor`.
- Threads, and anything Safe C proves separately (ownership, tagged unions, leaks).
