# Safe C

**C with memory safety guarantees as strong as Rust.**

Safe C is a fork of Clang with one flag, `-fsafe-c`. Code it cannot prove safe does not compile, or stops at run time instead of
corrupting memory. Its type annotations (`_Owned`, `_Nullable`, `__counted_by`) are macros from one header, so the same file is
still C for any other compiler.

**Try it:** [in the browser](https://safe-c-project.github.io/play/), or `brew install safe-c-project/tap/safe-c` and then `safecc file.c`.

Or use it only as a checker: run `safecc -fsyntax-only file.c` in CI and keep building with gcc, MSVC or clang. That catches
the ownership and borrow errors; the run-time bounds checks need a `safecc` build.

```c
struct str doc = text_str(&e->doc);
...
case '\n':
  replace(e, e->cursor, 0, STR("\n"));
  size_t was = line_start(doc, e->cursor - 1);
  if (doc.len > 0 && doc.p[was] == '\t')
    replace(e, e->cursor, 0, STR("\t"));
```

```
$ clang -Wall -Wextra edit.c        # no output
$ clang -fsanitize=address edit.c && ./a.out
ERROR: AddressSanitizer: heap-use-after-free
```

**Rust** rejects it:

```rust
let doc = &e.doc;
replace(e, e.cursor, 0, b"\n");
if !doc.is_empty() && doc[line_start(doc, e.cursor - 1)] == b'\t' {
```

```
error[E0502]: cannot borrow `*e` as mutable because it is also borrowed as immutable
420 |     let doc = &e.doc;
    |               ------ immutable borrow occurs here
421 |     replace(e, e.cursor, 0, b"\n");
    |     ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^ mutable borrow occurs here
422 |     if !doc.is_empty() && doc[line_start(doc, e.cursor - 1)] == b'\t' {
    |         --- immutable borrow later used here
```

**Safe C** rejects the C code as it is, for the same reason Rust does:

```
$ safecc edit.c
edit.c:336:18: error: 'doc.p' is passed to 'line_start' after the call to 'replace' on line 335
  336 |     size_t was = line_start(doc, e->cursor - 1);
edit.c:287:20: note: 'doc.p' points into what 'e' owns from here
  287 |   struct str doc = text_str(&e->doc);
edit.c:335:5: note: 'replace' may change what 'e' owns, which can move or free what 'doc.p' points to
  335 |     replace(e, e->cursor, 0, STR("\n"));
edit.c:336:18: note: get 'doc.p' again from 'e' after the call
```

The Safe C editor is 361 lines, the C one 465, the Rust one 454. No lifetimes are written: `replace` takes `struct editor *e`,
and that is enough to know it may change what `e` owns.

## For Rust programmers

| Rust | Safe C |
|---|---|
| `&T` (never null) | `T *` |
| `Option<&T>` | `T *_Nullable`, checked before use |
| `&[T]` | `T *__counted_by(n)` |
| `Box<T>` | `T *_Owned` |
| `Option<Box<T>>`, `Option::take` | `T *_Owned _Nullable`, `_Take(place)` |
| `&mut T` / `&T` | `T *` / `const T *`, for what may be freed or replaced (see below) |
| `&'static T` | `T *_Static` |
| `struct S<'a>` | `struct _View S`: locals and parameters only |
| `*const T` | `T *_Unchecked`, followed only in a `_Trusted` function |
| a safe function with an `unsafe` body | `_Trusted` |
| `unsafe { }` | `__unsafe { }` (does not lift ownership: that is `_Trusted`) |
| `enum` with data, `match` | `union _Tagged_by(kind)`, plain data only |
| `Mutex<T>` | `_Guarded_by(lock)` |

### What is different

- **No lifetimes.** A borrow lives in a local or a parameter. A returned borrow comes from the first borrowed
  parameter; any other function has to be written another way. Rust needs `'a` for what Safe C rejects.
- **Aliasing is allowed.** Several mutable pointers to one object are fine. What ends them is a change to what the
  object owns: freeing, taking, replacing, or a call that may. So data races are not prevented.
- **A function that can fail** takes an owner and frees it, or hands it back as its `_Owned` result.
- **No `Drop`**: free it by name. Forgetting to is a compile error; `(void)_Take(p)` lets it go on purpose.
- **No generics, traits or shared ownership** (`Rc`). A graph uses handles ([pool.h](safe-c-std/pool.h)), which
  know when they are stale, or `_Unchecked` pointers and `_Trusted` functions.
- **Not proved.** Rust's checker has years of use. This one has a Lean model of its rules, and a compiler that is not proved to
  follow it.

## More

- [Overview](safe-c-docs/overview.md): what the code looks like, results on real CVEs and NIST's Juliet suite, the standard
  library, how to adopt it, and the limits
- [Rules](safe-c-docs/rules.md),
  [annotations](safe-c-docs/annotations.md), [building](safe-c-docs/building.md)
- Docs and playground: [safe-c-project.github.io](https://safe-c-project.github.io/)

Apache License v2.0 with LLVM Exceptions, like LLVM.
