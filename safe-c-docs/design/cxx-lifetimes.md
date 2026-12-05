# Lifetime annotations for Safe C++

Status: design, not built. Owner: claude, for review.

## Goal

Let `-fsafe-cxx` check the borrows it bans today, without new syntax: a struct that holds a borrow, and a function
whose result borrows from some arguments and not others. Annotations stay optional. Code that the fixed rules already
cover keeps compiling unannotated; an annotation is needed only where the default is wrong, as with Rust's lifetime
elision.

## Upstream first

Clang's lifetime analysis (Utkarsh Saxena, Google) is heading the same way. From his LLVM memory safety workshop 2026
talk and open pull requests:

| Upstream | State | What it adds |
|---|---|---|
| field sensitivity, llvm#207520 | open | loans to `s.a` and `s.b` are distinct |
| container interior paths, llvm#207523 | open | `push_back` invalidates the elements, not sibling fields |
| places and invalidation contracts, llvm#236200 | open, prototype | `[[clang::places(keys, values)]]` on a class, `[[clang::lifetimebound(keys)]]`, `[[clang::invalidates(keys)]]` |
| lifetime parameters on types | slide 25, strawman | `struct [[clang::lifetime_params(buf)]] span { [[clang::lifetime(buf)]] T* data_; };` and `[[clang::lifetimes(buf = scratch, inner = t)]]` on functions |
| field-origin escape warning, llvm#229784 | merged | flags methods whose result depends on a borrowed field, where `lifetimebound` cannot state the contract |

We use these spellings exactly. Upstream calls its syntax a strawman, so the attributes are spelled in one header
(`safe-c-std/lifetimes.h`, macros that expand to nothing on other compilers) and can follow upstream if it changes.
What Safe C++ adds on top is enforcement: in a `-fsafe-cxx` file a declared contract is checked against the body,
and a type that declares its lifetimes may hold borrows.

## The annotations

```cpp
// A type with one lifetime parameter: it may hold borrows, all tied to `src`.
struct [[clang::lifetime_params(src)]] Token {
  [[clang::lifetime(src)]] std::string_view text;
  int line{};
};

// Binding a type's lifetime to an argument.
[[clang::lifetimes(src = input)]] Token next_token(const std::string& input, std::size_t& pos);

// A result that borrows from one argument only (today both are assumed).
[[clang::lifetimes(return = x)]] const std::string& pick(const std::string& x, const std::string& y);

// Two lifetimes in one type: the span's buffer from scratch, the views from table.
[[clang::lifetimes(buf = scratch, inner = table)]]
std::span<std::string_view> names(const SymbolTable& table, Arena& scratch);
```

`[[clang::lifetimebound]]` stays as the one-lifetime shorthand.

## Rules

1. **Defaults are today's fixed rules.** A function with no annotation keeps the current elision: a method's result
   borrows from `*this`, a free function's from its same-type parameters, else from all of them.
2. **Annotated types may hold borrows.** A field of reference, view, iterator or annotated type is allowed only when it
   carries `[[clang::lifetime(p)]]` for a parameter `p` of its class. A class without `lifetime_params` keeps today's
   ban.
3. **A value of an annotated type is a borrow** with one loan set per lifetime parameter. It ends when any source of
   that parameter ends, and any use after that is an error, as for a `string_view` today.
4. **Stores are checked against the declaration.** Writing to a `lifetime(p)` field (in a constructor, an assignment
   or aggregate initialization) must come from something bound to `p`. A constructor binds its parameters with
   `[[clang::lifetimes(p = arg)]]` or `[[clang::lifetimebound]]`.
5. **Bodies are checked against contracts.** In a `-fsafe-cxx` file, a function whose body returns or stores a borrow
   its contract does not name is rejected. That makes annotations trustworthy: only `__unsafe` functions and files
   built without the flag are trusted, as now.
6. **Calls use only the contract.** Callers never look at the callee's body, so checking stays per function.
7. **Inference inside a file.** For a function defined in the same file and not visible elsewhere, the contract is
   inferred from its body (upstream `-flifetime-safety-inference`). Annotations are needed at API boundaries only.

Outlives constraints (`where a : b`) come later and only if real code needs them: binding both lifetimes to the
same argument covers most uses.

## What it unlocks

| Today | With this |
|---|---|
| no struct holding a borrow (tokens, parsers, iterators over a slice, `span<string_view>`) | allowed when annotated |
| `pick(a, b)`, `lookup(key)`, `map[key]` accessors: false positives | one annotation, or inferred |
| a guard that lends out locked data (`mutex<T>`) | a guard type with a lifetime parameter tied to the lock |
| `vector<string_view>` and other containers of borrows | allowed when the element type's lifetime is bound |
| any non-const call invalidates every borrow into an object | with upstream places: only the declared place |

In the safecpp-comparison repo this moves the lifetime and borrow-in-struct entries (about 15 of the 33 "no
-fsafe-cxx form") and several false positives.

## Soundness

Every relaxation reopens holes, so each phase lands with:
- new `bad/`, `good/` and `trap/` programs in `clang/utils/safe-cxx/spike` for each rule, each `bad/` one failing
  before the rule;
- a blind round: agents try to get a dangling borrow past annotated types, judged by ASan;
- the Lean model of the borrow rules extended with lifetime parameters before the relaxation merges.

## Phases

1. **Function contracts:** `lifetimes(return = x)` and intra-file inference. Small; removes the multi-argument false
   positives. No new kind of value.
2. **One-lifetime types:** `lifetime_params(p)` with a single parameter, the C++ form of Safe C's `struct _View`.
   Tokens, parsers, slice iterators, lock guards.
3. **Several lifetimes per type and per function:** `span<string_view>`, containers of borrows.
4. **Places:** adopt upstream's `places` and `invalidates(place)` once they land, replacing "any non-const call
   invalidates" for annotated types.

Phase 2 depends on upstream field sensitivity (llvm#207520); phases 1 and 2 can start on our fork and move upstream
as their patches land.

## Open questions

- Ask upstream whether `lifetime_params` / `lifetimes(...)` is the spelling they intend to keep, and whether they want
  the enforcement pieces upstream behind an option.
- Templates: a `vector<Token>` instantiates with a lifetime-carrying element. Proposed: the container takes the
  element's lifetimes, as Rust's `Vec<Token<'a>>` does.
- Spreading: a function that takes a `Token` and returns something holding it needs a contract. Inference covers
  file-local functions; public APIs need annotations, as in Rust.
