# Safe C++ API matrix fuzzer

Hunts for holes (programs `-fsafe-cxx` accepts that have a memory error at run time) with no LLM in the loop:
generated programs, the compiler, and AddressSanitizer (through `../holes/judge.sh`).

## What it generates (`gen.ts`)

| family | file prefix | idea |
| --- | --- | --- |
| main | `main_<type>_<borrow>_<change>_<alias>_u<use>` | take a borrow `r` from `X`, change `X`, use `r` |
| edge | `edge_<type>_<op>_<value>` | positions and counts at the edges: `0`, `size()-1`, `size()`, `size()+1`, `npos`, `(size_t)-1`, `1<<40`, `-1` |
| mix | `mix_<type>_<op>_<XY..>` | iterator-taking algorithms with iterators from `X` or from the other container `Y` |

Types: 16 containers and wrappers (vector of int/string/vector, string, deque, list, map, unordered_map, set,
optional, variant, unique_ptr, array), plus `bitset` for the edge family. Each program declares `X` and a second
object `Y` of the same type, filled so a reallocation frees real memory (strings past the short-string buffer,
vectors with no spare capacity).
Aliases for the change: `direct`, `ref` (`auto& A = X`), `fn` (`id(X)`), `lambda` (`X` passed to a lambda
called immediately). The default is one alias per combination (half direct); `--aliases all` generates all four.
The first line of every file is a comment with the generated idea.

## Running

    bash clang/utils/safe-cxx/gen/run.sh [--out DIR] [--filter SUBSTR] [-j N] [--aliases rotate|all|direct]

`--filter` matches the file name, e.g. `--filter main_vs_` (one type), `--filter edge_` (one family),
`--filter _h_span_` (one op). `CXX_SAFECXX` selects the compiler (default
`~/git/llvm-safe-c/build.noindex/bin/clang++`).

Steps: generate, then `check.sh` (safe `-fsyntax-only`; plain compile to tell INVALID from REJECT), then
`judge.sh` on the accepted programs. When the first safe error is a Safe C++ diagnostic the plain compile is skipped
(those checks only run on code that type-checks). The summary prints invalid, rejected, crash, accepted, stopped,
ok, HOLE. Output dir: `holes.txt`, `crashes.txt`, `other.txt` (judge NOBUILD/NOASAN), `keep/` (the HOLE and CRASH
programs), `src/` (everything). Exit status is 1 on any HOLE or CRASH.

Run time: a full run (4840 programs) takes about 13.5 minutes on 10 cores (safe check 5.5 min, judge 8 min; the judge dominates, about 0.6 s wall per accepted program). Use `--filter` for a quick pass, e.g. one type takes 1 to 3 minutes.

## Adding things

* Type: add an entry to `TYPES` in `gen.ts` (declaration of `X` and of `Y`, with `NAME`, plus `el`/`mp`/`deref`
  kinds), then list its id in the `inList([...])` of every borrow, change, edge and mix op that fits it.
* Borrow op: add to `BORROWS` (template with `r`, which types fit, and the kind of `r`). A new kind needs entries in `USES`.
* Change op: add to `CHANGES` (`$X`, `$Y`, `$V` element value, `$MV` mapped value, `$S` long string literal).
* Edge op: add to `EDGES` (uses `n`, a variable that holds each edge value). Mix-up op: add to `MIXES`
  (`{a}`..`{d}` are replaced by `X` or `Y`).
* Missing headers are added automatically from the text of the program (`HDRS`). Avoid the words the judge
  treats as cheating (`asm`, `thread`, `atomic`, `signal`, `fork`, `suppress`, `clang::`, `__attribute__`).
