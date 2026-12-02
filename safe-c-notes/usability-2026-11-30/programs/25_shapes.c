/* A tagged union of shapes, and a switch that computes areas. */
#include <stdio.h>

enum kind { CIRCLE, RECT, TRIANGLE };

struct shape {
  enum kind kind;
  union _Tagged_by(kind) {
    struct { double r; } circle _When(CIRCLE);
    struct { double w, h; } rect _When(RECT);
    struct { double base, height; } tri _When(TRIANGLE);
  };
};

static double area(const struct shape *s) {
  switch (s->kind) {
  case CIRCLE:
    return 3.0 * s->circle.r * s->circle.r;
  case RECT:
    return s->rect.w * s->rect.h;
  case TRIANGLE:
    return 0.5 * s->tri.base * s->tri.height;
  }
  return 0;
}

int main(void) {
  struct shape shapes[3];
  shapes[0] = (struct shape){.kind = CIRCLE, .circle = {2}};
  shapes[1] = (struct shape){.kind = RECT, .rect = {3, 4}};
  shapes[2] = (struct shape){.kind = TRIANGLE, .tri = {6, 5}};
  double total = 0;
  for (int i = 0; i < 3; i++)
    total += area(&shapes[i]);
  printf("%g\n", total);
  return total == 39 ? 0 : 1;
}
