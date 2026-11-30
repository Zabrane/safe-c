/* Small vector math with structs passed and returned by value. */
#include <math.h>
#include <stdio.h>

struct vec3 {
  double x, y, z;
};

static struct vec3 add(struct vec3 a, struct vec3 b) { return (struct vec3){a.x + b.x, a.y + b.y, a.z + b.z}; }
static struct vec3 scale(struct vec3 a, double k) { return (struct vec3){a.x * k, a.y * k, a.z * k}; }
static double dot(struct vec3 a, struct vec3 b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static struct vec3 cross(struct vec3 a, struct vec3 b) {
  return (struct vec3){a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x};
}
static void normalize(struct vec3 *v) {
  double len = sqrt(dot(*v, *v));
  if (len > 0)
    *v = scale(*v, 1 / len);
}

int main(void) {
  struct vec3 x = {1, 0, 0}, y = {0, 1, 0};
  struct vec3 z = cross(x, y);
  struct vec3 d = add(scale(x, 3), scale(y, 4));
  double len = sqrt(dot(d, d));
  normalize(&d);
  printf("%g %g %g %g\n", z.z, len, d.x, d.y);
  return z.z == 1 && len == 5 && fabs(d.x - 0.6) < 1e-12 && fabs(d.y - 0.8) < 1e-12 ? 0 : 1;
}
