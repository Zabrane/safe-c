# Usability round, 2026-11-30

70 correct, ordinary C programs (lists, maps, parsers, files, callbacks, tables) written from the docs alone by an
agent that never saw the compiler's source, then made to compile under `-fsafe-c`. Each runs clean under ASan with
plain clang. `programs/` holds the final versions; `probe/` the minimal examples below. Compiler: build.snap20.

| | Programs |
|---|---|
| Accepted on the first try | 28 |
| Accepted after fixes, still natural C | 49 in all |
| Accepted, but no longer natural C | 7 |
| Needed `__unsafe` or `_Trusted` for ordinary code | 9 |
| Natural form could not be written, redesigned | 5 |

Errors arrive in waves (bounds and null first, ownership next, leaks last), so a program that looks one fix away is
often three compiles away.

## Top findings

1. **A `char *` returned into a buffer compiles, then traps when used as a string** (`probe/i.c`, `probe/f.c`). The
   only correct program accepted and then stopped at run time with no compile message. The result type is one `char`,
   so the caller's pointer is one char wide. Needs a compile-time message at the `return`, and a checked
   buffer-to-string conversion usable outside `__unsafe`.
2. **`const char *msg = "hello"` passed on is a buffer, not a string** (`probe/g.c`, `probe/e.c`; 7 programs). The
   message names the callee's parameter, spells `noescape` instead of `_Noescape`, and never suggests
   `const char *__null_terminated msg`, the fix that always works.
3. **A `getenv` result can be looked at once** (`probe/d.c`): `strcmp(v, "1") || strcmp(v, "true")` is rejected,
   though `strcmp` cannot reuse getenv's buffer.
4. **Local tables of string literals and function pointers** (`probe/l.c`, `k.c`, `j.c`): only
   `static const char *const names[]` works, and no message says so; a `const` function pointer table is rejected
   though `const` is after the `*`.
5. **Appending at a list's tail** (`probe/h.c`): only a bare `if (!cur->next)` narrows; `&&` conditions and loop exits
   do not, and the null error lands on a non-null declaration.

Smaller ones: the checker said `use 'calloc'` for `malloc` (fixed 2026-11-30, `e964381ff9c4`); `void *` conversions
ask for `__unsafe`, then for `_Trusted`, in two steps; the typo `initalizer`; types printed as
`[[clang::annotate_type(...)]]` instead of as written; `__single`, `_Empties`, `_Set` missing from annotations.md.

## From the FFmpeg demo (`../demos/ffmpeg`)

- `or_null_test.c`: `if (r < 0 || !x)` does not count as a null test after an owner out parameter; two `if`s do.
- `free_demuxer_message.c`: `free(ic)` on an `avformat_open_input` context is rejected, but the message names
  `fclose` instead of `avformat_close_input`.
