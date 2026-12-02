# Safe C

**C with memory safety guarantees as strong as Rust.**

Safe C is a fork of Clang with one flag, `-fsafe-c`. Code it cannot prove safe does not compile, or stops at run time instead of
corrupting memory. Its type annotations (`_Owned`, `_Nullable`, `__counted_by`) are macros from one header, so the same file is
still C for any other compiler.

**Try it:** [in the browser](https://safe-c-project.github.io/play/), or `brew install safe-c-project/tap/safe-c` and then `safecc file.c`.

Or use it only as a checker: run `safecc -fsyntax-only file.c` in CI and keep building with gcc or clang (MSVC too, if the code does not use `_Take`, a GNU statement expression there). That catches
the ownership and borrow errors; the run-time bounds checks need a `safecc` build.

## The claim

**If `safecc` compiles it, it has no use after free, double free, out-of-bounds access, null dereference or data race.** It
runs, or it stops with a panic message before memory goes wrong. A program that gets past the compiler and still has one of
these is a bug in Safe C, not in the program. We call it a hole, and closing it is the top priority.

That is the same promise safe Rust makes. Rust has had far more years and far more people trying to break it; Safe C is
new.

**We can no longer break it.** We have attacked Safe C with blind agent rounds, fuzzing, NIST's Juliet suite and real
CVEs, and we cannot write a program that gets past the compiler and still has one of these bugs. Every hole we ever found
is closed and kept as a test. Now we are asking you to try: [report a hole](https://github.com/safe-c-project/safe-c/issues/new?template=hole.md).

The evidence:

| Test | Result |
|---|---|
| Real CVEs (Magma benchmark), written as Safe C | 21 of 21 bugs blocked, fixed versions run |
| Programs written to break it (memory) | 10,394, no holes |
| Blind attack rounds on threads | 16 rounds; the last two (about 450 programs) found no holes. Every earlier hole is closed and kept as a test (1,373 programs) |
| Blind attack rounds on memory | 13 rounds; the last (242 programs, single- and two-file) found no holes in the compiler |
| NIST Juliet suite, ported | 8,330 cases, none missed: 645 of 645 rejected at compile time, 7,371 of 7,371 trapped at the bad access |
| Rules proved sound in Lean | 46 of 46, and each model's "not modeled" list audited against the compiler |

Code that calls a C library is only as safe as that library's contract: the types files in
[safe-c-types](safe-c-types) say what each function frees, how big each buffer is and what a result points to, and the
compiler believes them, the way Rust believes its `-sys` bindings. They are reviewed and attacked like the compiler, but
a wrong contract is a hole the compiler cannot see.

Found one? [Report it with the hole template](https://github.com/safe-c-project/safe-c/issues/new?template=hole.md). Our own judges are in the repo to check it first:
`clang/utils/safe-c/holes/blind3/judge.sh` (memory) and `clang/utils/safe-c/races/judge.sh` (races) print `HOLE` for one. That is the most useful
thing anyone can do for the project.

## Why

For C code that is not going to be rewritten soon, or cannot be: an embedded target with no Rust toolchain, a
codebase too large to port at once, a team that knows C. Safe C checks that code in place, a file at a time, and the
file stays C.

- **Migrating to Rust**: the annotations are the facts a port needs (who frees this, how long is this buffer), checked
  now and written where the Rust port will read them.
- **Documenting a binary interface**: `_Owned`, `__counted_by` and `_Nullable` on a header say what a C ABI actually
  promises, and the compiler holds both sides to it. A Rust or Zig binding of a Safe C header has its ownership and
  sizes already written down.

## What it adds

C has no words for who frees a pointer, how long a borrow lasts or which lock guards data. Safe C adds them as keywords
(macros for attributes, so the file is still C to any other compiler), and the compiler checks every use:

| Keyword | What it says |
|---|---|
| `T *_Owned` | this pointer frees its target; it is moved, never copied |
| `_Take(place)` | move an owner out of a field or global, leaving null |
| `_Noescape` | on a parameter: the function does not keep the pointer past the call |
| `T *_Static` | points only at string literals, globals or functions, so it never dangles |
| `struct _View` | a struct holding borrows: lives in locals and parameters, and ends with what it borrows |
| `_Until_next_call` | a result valid only until the next call into the library, as `getenv`'s is |
| `T *_Nullable` | may be null, and is checked before use; every other pointer is never null |
| `__counted_by(n)` | points to `n` elements, checked at every index |
| `_Tagged_by(f)`, `_When(V)` | a union whose live member is named by field `f` |
| `_Guarded_by(m)`, `_Requires(m)` | data used only while holding lock `m` |
| `_Send` | an owner that can move to another thread, because it owns everything it reaches |
| `__unsafe` | a block or function where the rules are lifted, so it is what to audit |

[Every annotation, with examples](safe-c-docs/annotations.md).

## What it refuses

Some of C is refused outright, each with an error that says what to write instead.

**C library functions** that cannot be used safely:

| Function | Why | Use instead |
|---|---|---|
| `gets` | writes a line of any length into the buffer it is given | `fgets` |
| `strcpy`, `strcat`, `sprintf` | write text of any length into the buffer they are given | `snprintf`, `strlcpy`, `strlcat` |
| `strtok` | writes into the string and remembers it between calls | `strcspn`, or `str_before` and `str_after` (text.h) |
| `rand`, `localtime`, `strerror` | share one generator, struct or buffer with every thread | `arc4random`, `localtime_r`, `perror` |
| `tmpnam`, `mktemp` | name a file that another program may create first | `mkstemp` |

<details>
<summary>Every function that is an error</summary>

`gets`, `strcpy`, `stpcpy`, `strncpy`, `stpncpy`, `strcat`, `strncat`, `sprintf`, `vsprintf`, `wcscpy`, `strtok`, `strtok_r`, `strsep`, `realpath`, `getwd`, `tmpnam`, `tempnam`, `mktemp`, `asctime`, `ctime`, `localtime`, `setlocale`, `setlogmask`, `mbtowc`, `mblen`, `wctomb`, `rand`, `srand`, `random`, `srandom`, `sranddev`, `drand48`, `lrand48`, `mrand48`, `srand48`, `lgamma`, `lgammaf`, `lgammal`, `hcreate`, `hsearch`, `hdestroy`, `gmtime`, `asctime_r`, `ctime_r`, `putenv`, `setenv`, `unsetenv`, `strxfrm`, `setbuf`, `setvbuf`, `setbuffer`, `gethostbyname`, `gethostbyaddr`, `inet_ntoa`, `getlogin`, `ttyname`, `ptsname`, `swab`, `valloc`, `memccpy`, `vfork`, `brk`, `sbrk`, `freopen`, `localeconv`, `setjmp`, `longjmp`, `atoi`, `atol`, `atoll`

The reason and the replacement for each are in [library functions](safe-c-docs/library.md).
</details>

**Patterns and operations:**

| Refused | Why |
|---|---|
| `alloca` with a size known only at run time | its size is checked only when it is a constant |
| Apple blocks | what a block captures may be gone when it runs |
| Compiler builtins such as `__builtin_memcpy` | they access memory with no check; the library function they stand for is checked |
| `restrict` | it promises nothing else reaches the memory, and nothing checks that |
| `printf` with `%n`, a format that is not a literal, or `%s` on a buffer with no terminator | the format decides what memory is read or written |
| A union that holds a pointer, tagged or not | another member's bytes could be read as the pointer; a struct with one nullable field per member does the job |
| A global any thread can change | two threads could race on it; make it `_Thread_local`, `_Atomic`, `_Guarded_by(lock)` or `const` |
| A `constructor` function, unless marked `__unsafe` | it runs before `main`, before the startup checks Safe C relies on |
| A `#pragma` or attribute Safe C has no rule for | it may change what names or memory mean |

[All 109 errors, with their messages](safe-c-docs/rules.md#lists).

### Safe C++ (experimental)

`safec++` (`clang++ -fsafe-cxx`) is the same promise for C++, as an opinionated subset: an allowlist of statements, library
types and library functions, a borrow checker over references, views and iterators, and bounds checked at run time by libc++'s
hardening. Ownership needs no new keywords in C++: `std::unique_ptr` and containers own, references, views and iterators
borrow, `std::move` moves. It checks borrows into containers (a reference into a `std::vector` used after `push_back`, an
iterator after `erase`), use after `std::move`, overlapping arguments, null smart pointers, initialization order and more.

It is experimental. The core borrow rules are proven in Lean ([safe-c-lean/SafeCxx](safe-c-lean/SafeCxx)); thirteen blind
attack rounds and an API generator that builds about 4,800 programs per run have found and closed every hole so far, and the
attacks continue until rounds come back clean. [json11](clang/utils/safe-cxx/ports/json11), a C++ JSON parser, ports with 4.3% of
its lines changed and passes its own tests. Checking (`safec++ -fsyntax-only`) works anywhere; a built program's bounds checks are
libc++'s, so building needs libc++ (the macOS default, or `-stdlib=libc++`). These are refused:

| Refused | Use instead |
|---|---|
| `new`, `delete` | `std::make_unique`, `std::make_shared`, a container |
| `reinterpret_cast`, `const_cast`, C-style pointer casts, `static_cast` down a class hierarchy | `dynamic_cast`, `std::bit_cast` on plain data |
| Pointer arithmetic, `&`, indexing a raw pointer or C array | references, `std::array`, `std::vector`, `std::span` |
| Unions, `mutable` | `std::variant`; const methods that change nothing |
| A field, local or return value of a class that holds a borrow (`tuple<int&>`, `optional<string_view>`, `vector<string_view>`), `std::any` | an owning type, or the reference or view in a variable of its own |
| A lambda that borrows and can outlive the call | capture by value, or pass it straight to a standard algorithm |
| Changing an object through `std::shared_ptr<T>` | `std::shared_ptr<const T>`, or one owner |
| Dereferencing or stepping a map, set, list or deque iterator by hand | `at()`, `contains()`, a range-for loop, a standard algorithm |
| Mutable globals, C varargs, coroutines, throwing a view or iterator | a parameter, a variadic template, a value that owns its data |

<details>
<summary>Library functions refused in Safe C++</summary>

`std::destroy`, `std::destroy_at`, `std::destroy_n`, `std::construct_at`, `std::launder`, `std::addressof`, `std::to_address`,
`std::start_lifetime_as`, `std::uninitialized_copy`, `std::uninitialized_fill`, `std::uninitialized_move` (and their `_n` and
`_construct` forms), `allocate`, `deallocate`, `std::get_temporary_buffer`, explicit destructor calls, `std::bit_cast` to or from
a type holding pointers, `std::next`, `std::prev` and `std::advance` on unchecked iterators, `data()`, `begin()` and `end()` that
return raw pointers, indexing `std::unique_ptr<T[]>`, and any C or library function given a raw pointer other than a string
literal or `c_str()` (so `memcpy`, `strlen(&c)`, `std::fill_n(v.data(), ...)`).
</details>

## Compared to Rust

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
| `*const T` | `T *_Unchecked`, followed only inside `__unsafe` |
| a safe function with an `unsafe` body | `__unsafe` on the function (its ownership is not checked; rejected if the body would pass) |
| `unsafe { }` | `__unsafe { }` (ownership is still checked inside) |
| `enum` with data, `match` | `union _Tagged_by(kind)`, plain data only |
| `Mutex<T>` | `_Guarded_by(lock)` |

### What is different

- **No lifetimes.** A borrow lives in a local or a parameter. A returned borrow comes from the first borrowed
  parameter; any other function has to be written another way. Rust needs `'a` for what Safe C rejects.
- **Aliasing is allowed, within a thread.** Several mutable pointers to one object are fine. What ends them is a change
  to what the object owns: freeing, taking, replacing, or a call that may. No pointer is shared between threads: a
  thread is given only what it owns, so this aliasing cannot become a data race.
- **Threads** get a job they own (`_Owned`, and `_Send`: no borrows inside it) and reach shared data only under its lock
  (`_Guarded_by`), like Rust's `Send` and `Mutex`. A global any thread could change is an error unless it is `_Thread_local`,
  `_Atomic`, guarded by a lock, `const`, or marked `__unsafe` (Rust's `static mut`).
- **A function that can fail** takes an owner and frees it, or hands it back as its `_Owned` result.
- **No `Drop`**: free it by name. Forgetting to is a compile error; `(void)_Take(p)` lets it go on purpose.
- **No generics, traits or shared ownership** (`Rc`). A graph uses handles ([pool.h](safe-c-std/pool.h)), which
  know when they are stale, or `_Unchecked` pointers followed inside `__unsafe`.
- **Proved in Lean.** All 46 rules are proved sound in small Lean 4 models (what each model leaves out is listed in [safe-c-lean](safe-c-lean)): a program that follows them has no use after free, double
  free, out-of-bounds access or data race; it runs or it traps. That clang enforces them is tested, not proved (as
  with Rust and RustBelt). Coverage, rule by rule: the Lean column of [rules.md](safe-c-docs/rules.md).

## Compared to Fil-C

[Fil-C](https://fil-c.org) also makes C memory safe, the other way around: it changes how C runs, not what C you write.

| | Fil-C | Safe C |
|---|---|---|
| Existing code | Compiles mostly unchanged | Needs annotations (`_Owned`, `__counted_by`, ...) and some rewrites |
| When errors are found | At run time: the program panics | At compile time, for ownership, null and races; bounds the compiler cannot prove trap at run time |
| Use after free | Impossible: a garbage collector (FUGC) owns all memory | Rejected at compile time; `free` stays deterministic, no collector |
| Speed | Up to about 4x slower on pointer-heavy code, often much less | 0.97x of C's speed (zlib) to 0.67x (stb_image, a decoder that indexes byte by byte); marking its 7 hottest functions `__unsafe _No_bounds_checks` brings that to 0.81x, and those 7 are then what is left to audit |
| Threads | Racing on a pointer cannot break memory safety, but data races on plain data are allowed | Data races rejected at compile time (`_Guarded_by`, `_Atomic`, owned jobs) |
| Rest of the system | Its own libc and runtime; every C library a program links is built with Fil-C too | Stock libc; one file at a time, and the file stays C for any compiler |
| Platforms | Linux x86_64 | macOS arm64 (tested), Linux builds |

Fil-C is the better fit for running a large existing C program safely today, without touching it. Safe C is for code you
maintain: the mistakes are reported where you write them, with no collector or runtime, and the shipped binary is plain C with checks compiled in.

## More

- [Status](safe-c-docs/status.md): what is usable today, why we need people to try it, checking without building, and which annotations other compilers also understand
- [Overview](safe-c-docs/overview.md): what the code looks like, results on real CVEs and NIST's Juliet suite, the standard
  library, how to adopt it, and the limits
- [Rules](safe-c-docs/rules.md),
  [annotations](safe-c-docs/annotations.md), [library types](safe-c-docs/types.md), [building](safe-c-docs/building.md)
- [FFmpeg demo](safe-c-notes/demos/ffmpeg): a video thumbnailer against stock, unmodified FFmpeg, and six common FFmpeg
  mistakes it stops (five at compile time, one at run time)
- Docs and playground: [safe-c-project.github.io](https://safe-c-project.github.io/)

Apache License v2.0 with LLVM Exceptions, like LLVM.
