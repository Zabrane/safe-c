/* Pascal's triangle as an array of rows, each row its own allocation. */
#include <stdio.h>
#include <stdlib.h>

struct row {
  size_t n;
  long *_Owned _Nullable __counted_by(n) v;
};

struct triangle {
  size_t n;
  struct row *_Owned _Nullable __counted_by(n) rows;
};

/* _Trusted: the checker cannot see that the loop empties every row before the array is freed. */
_Trusted static void triangle_free(struct triangle *_Empties t) {
  if (t->rows)
    for (size_t i = 0; i < t->n; i++)
      free(_Take(t->rows[i].v));
  free(_Take(t->rows));
}

static int triangle_build(struct triangle *t, size_t n) {
  struct row *_Owned _Nullable rows = calloc(n, sizeof *rows);
  if (!rows)
    return 0;
  triangle_free(t);
  _Set(t->rows, t->n, rows, n);
  if (!t->rows)
    return 0;
  for (size_t i = 0; i < n; i++) {
    long *_Owned _Nullable v = calloc(i + 1, sizeof *v);
    if (!v)
      return 0;
    v[0] = v[i] = 1;
    for (size_t j = 1; j < i; j++) {
      const struct row *above = &t->rows[i - 1];
      if (above->v)
        v[j] = above->v[j - 1] + above->v[j];
    }
    struct row *r = &t->rows[i];
    free(_Take(r->v));
    _Set(r->v, r->n, v, i + 1);
  }
  return 1;
}

int main(void) {
  struct triangle t = {0};
  if (!triangle_build(&t, 10)) {
    triangle_free(&t);
    return 1;
  }
  long mid = 0, sum = 0;
  if (t.rows && t.rows[9].v) {
    mid = t.rows[8].v ? t.rows[8].v[4] : 0;
    for (size_t j = 0; j < t.rows[9].n; j++)
      sum += t.rows[9].v[j];
  }
  triangle_free(&t);
  printf("%ld %ld\n", mid, sum);
  return mid == 70 && sum == 512 ? 0 : 1;
}
