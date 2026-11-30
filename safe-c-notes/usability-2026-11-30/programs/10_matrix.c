/* 3x3 matrix multiply and transpose. */
#include <stdio.h>

#define N 3

static void mul(const double a[N][N], const double b[N][N], double out[N][N]) {
  for (int i = 0; i < N; i++)
    for (int j = 0; j < N; j++) {
      double s = 0;
      for (int k = 0; k < N; k++)
        s += a[i][k] * b[k][j];
      out[i][j] = s;
    }
}

static void transpose(double m[N][N]) {
  for (int i = 0; i < N; i++)
    for (int j = i + 1; j < N; j++) {
      double t = m[i][j];
      m[i][j] = m[j][i];
      m[j][i] = t;
    }
}

int main(void) {
  double a[N][N] = {{1, 2, 3}, {4, 5, 6}, {7, 8, 9}};
  double id[N][N] = {{1, 0, 0}, {0, 1, 0}, {0, 0, 1}};
  double c[N][N];
  mul(a, id, c);
  transpose(c);
  double trace = 0;
  for (int i = 0; i < N; i++)
    trace += c[i][i];
  printf("%g %g\n", trace, c[0][2]);
  return trace == 15 && c[0][2] == 7 ? 0 : 1;
}
