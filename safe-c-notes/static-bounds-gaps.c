/* Prover gaps hit porting safe-c-std to static bounds. Each function is
   correct and fails with the 2026-12-03 compiler (-fsafe-c, default static). */
#include "safec.h"
#include <ctype.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
struct _View str {
  const char *__counted_by(len) p;
  size_t len;
};
struct ints {
  size_t cap;
  size_t len;
} _Invariant(len <= cap);
struct v {
  size_t cap;
  struct str *_Nullable __counted_by(cap) p;
  size_t len;
} _Invariant(len <= cap);

/* G1 (fixed 2026-12-03, derived variables hold a sum or difference of two
   values): a slice at an offset: off + count <= len needs three values. */
struct str g1_tail(struct str s, size_t from) {
  if (from > s.len)
    return s;
  struct str r = {s.p + from, s.len - from};
  return r;
}
void g1_copy(char *__counted_by(cap) p, size_t cap, size_t len,
             const char *__counted_by(n) from, size_t n) {
  if (len > cap || n > cap - len)
    return;
  memcpy(p + len, from, n);
}
/* G2 (fixed 2026-12-03, each arm sets a variable the join keeps): a ?: value
   gets no facts from its condition. */
int g2_min(struct str a, struct str b) {
  size_t n = a.len < b.len ? a.len : b.len;
  return memcmp(a.p, b.p, n);
}
/* G3 (fixed 2026-12-03, a __single value made wide holds one element): a
   local pointer set from a __single value has unknown bounds. */
int g3_file(const char *__null_terminated path) {
  FILE *_Nullable f = fopen(path, "rb");
  if (!f)
    return 1;
  return ferror(f);
}
/* G4 (step fixed 2026-12-03, a branch on *a marks a as not at its
   terminator): a terminated pointer cannot be stepped, even after *a != 0 ... */
int g4_step(const char *__null_terminated a) {
  if (*a == 0)
    return 0;
  a++;
  return *a;
}
/* ... nor indexed through __null_terminated_to_indexable (bounds unknown;
   fixed 2026-12-03, offset 0 of a length strlen also reads) ... */
char g4_index(const char *__null_terminated a) {
  const char *__indexable s = __null_terminated_to_indexable(a);
  size_t n = __builtin_get_pointer_upper_bound(s) - s;
  return n > 0 ? s[0] : 0;
}
/* ... nor can a char array be passed as a string after snprintf wrote it
   (fixed 2026-12-03, a terminator while the result is at least 0). */
FILE *_Nullable g4_array(const char *__null_terminated path) {
  char tmp[64];
  int n = snprintf(tmp, sizeof tmp, "%s.tmp", path);
  if (n < 0 || (size_t)n >= sizeof tmp)
    return NULL;
  return fopen(tmp, "wb");
}
/* G5 (fixed 2026-12-03, k * x is a scaled term of x): x * 2 (and x / 2) is
   never related to x. */
void g5_mul(struct ints *v) {
  if (v->len > 1000)
    return;
  size_t cap = v->len * 2 + 8; /* v->len + v->len + 8 is proven */
  v->cap = cap;
}
/* G6 (fixed 2026-12-03, alloc_size(1, 2) gives the product): calloc's
   result has unknown bounds. */
int g6_calloc(size_t n) {
  int *_Nullable p = calloc(n, sizeof(int));
  if (!p || n == 0)
    return 0;
  return p[0];
}
/* G7 (fixed 2026-12-03, known libc calls kill only what they write): a call
   that cannot write *v (free) drops the facts on v's fields. */
void g7_call(struct ints *v) {
  if (v->len > 1000)
    return;
  size_t cap = v->len + 8;
  free(NULL);
  v->cap = cap;
}
/* G8 (fixed 2026-12-03, a store kills only paths it can overlap; invariant
   fields only through their struct): a store of a whole struct element drops
   every field fact, and a store
   to one field drops facts on the object's other fields of the same size. */
void g8_struct_store(struct v *v, struct str x) {
  if (!v->p || v->len >= v->cap)
    return;
  v->p[v->len] = x;
  v->len++;
}
struct str g8_pop(struct v *v) {
  struct str none = {"", 0};
  if (!v->p || v->len == 0)
    return none;
  v->len--;
  return v->p[v->len];
}
/* G9 (fixed 2026-12-03, *p is a path any store kills): *at (an integer
   read through a pointer) is not tracked. */
char g9_deref(struct str s, const size_t *at) {
  return *at < s.len ? s.p[*at] : 0;
}
/* G10 (fixed 2026-12-03, x - y is a derived variable): x - y == c is not a
   fact on x and y. */
const char *__null_terminated g10_diff(int argc, const char *__null_terminated *__counted_by(argc) argv, int i) {
  if (i < 0 || argc - i != 2)
    return "";
  return argv[i];
}
/* G11 (fixed 2026-12-03, ptrDiff refused a constant byte difference): a
   __counted_by(<constant>) parameter was never proven, even for an array of
   exactly that size. */
static int use3(const int *__counted_by(3) show) { return show[0]; }
int g11_const_count(void) {
  int show[3] = {1, 1, 1};
  return use3(show);
}
/* G12 (fixed 2026-12-03, a library fact): getc's result is not known to be
   in -1..255. */
int g12_getc(FILE *__single f) {
  int c = getc(f);
  return c != EOF && isspace(c);
}
