/* A heap-allocated matrix stored flat, row-major. */
#include <stdio.h>
#include <stdlib.h>

struct matrix {
  size_t rows, cols;
  size_t n; /* rows * cols */
  double *_Owned _Nullable __counted_by(n) data;
};

static int mat_new(struct matrix *m, size_t rows, size_t cols) {
  size_t n = rows * cols;
  double *_Owned _Nullable d = calloc(n, sizeof *d);
  if (!d)
    return 0;
  free(_Take(m->data));
  _Set(m->data, m->n, d, n);
  m->rows = rows;
  m->cols = cols;
  return 1;
}

static void mat_free(struct matrix *_Empties m) {
  free(_Take(m->data));
  m->rows = m->cols = 0;
}

static double mat_get(const struct matrix *m, size_t r, size_t c) {
  return m->data ? m->data[r * m->cols + c] : 0;
}

static void mat_set(struct matrix *m, size_t r, size_t c, double v) {
  if (m->data)
    m->data[r * m->cols + c] = v;
}

static int mat_mul(const struct matrix *a, const struct matrix *b, struct matrix *out) {
  if (a->cols != b->rows || !mat_new(out, a->rows, b->cols))
    return 0;
  for (size_t i = 0; i < a->rows; i++)
    for (size_t j = 0; j < b->cols; j++) {
      double s = 0;
      for (size_t k = 0; k < a->cols; k++)
        s += mat_get(a, i, k) * mat_get(b, k, j);
      mat_set(out, i, j, s);
    }
  return 1;
}

int main(void) {
  struct matrix a = {0}, b = {0}, c = {0};
  int ok = mat_new(&a, 2, 3) && mat_new(&b, 3, 2);
  if (ok) {
    for (size_t i = 0; i < 2; i++)
      for (size_t j = 0; j < 3; j++) {
        mat_set(&a, i, j, (double)(i * 3 + j + 1));
        mat_set(&b, j, i, (double)(i * 3 + j + 1));
      }
    ok = mat_mul(&a, &b, &c);
  }
  double x = ok ? mat_get(&c, 0, 0) : 0, y = ok ? mat_get(&c, 1, 1) : 0;
  mat_free(&a);
  mat_free(&b);
  mat_free(&c);
  printf("%g %g\n", x, y);
  return ok && x == 14 && y == 77 ? 0 : 1;
}
