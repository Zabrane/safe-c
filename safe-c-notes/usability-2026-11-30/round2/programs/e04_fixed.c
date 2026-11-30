/* Q16.16 fixed point: multiply, divide, square root, and a sine from a quarter-wave table. */
#include <stdint.h>
#include <stdio.h>

typedef int32_t fix;
#define FIX_ONE 65536
#define FIX(x) ((fix)((x) * FIX_ONE))

static fix fix_mul(fix a, fix b) { return (fix)(((int64_t)a * b) >> 16); }
static fix fix_div(fix a, fix b) { return (fix)(((int64_t)a << 16) / b); }

static fix fix_sqrt(fix x) {
  if (x <= 0)
    return 0;
  fix r = x > FIX_ONE ? x / 2 : FIX_ONE;
  for (int i = 0; i < 20; i++)
    r = (r + fix_div(x, r)) / 2;
  return r;
}

/* sin of 0, 10, ..., 90 degrees */
static const fix quarter[10] = {0, 11380, 22415, 32768, 42126, 50203, 56756, 61584, 64540, 65536};

static fix fix_sin_deg(int deg) {
  deg %= 360;
  if (deg < 0)
    deg += 360;
  int sign = 1;
  if (deg >= 180) {
    deg -= 180;
    sign = -1;
  }
  if (deg > 90)
    deg = 180 - deg;
  int i = deg / 10, frac = deg % 10;
  fix a = quarter[i];
  fix b = i < 9 ? quarter[i + 1] : quarter[9];
  return sign * (a + (b - a) * frac / 10);
}

static void print_fix(const char *label, fix v) {
  int neg = v < 0;
  uint32_t u = neg ? (uint32_t)(-v) : (uint32_t)v;
  printf("%s=%s%u.%04u\n", label, neg ? "-" : "", u >> 16, (unsigned)(((u & 0xFFFF) * 10000u) >> 16));
}

int main(void) {
  fix a = FIX(3.5), b = FIX(-2.25);
  print_fix("mul", fix_mul(a, b));
  print_fix("div", fix_div(a, FIX(0.5)));
  print_fix("sqrt2", fix_sqrt(FIX(2)));
  print_fix("sin30", fix_sin_deg(30));
  print_fix("sin225", fix_sin_deg(225));
  if (fix_mul(a, b) != FIX(-7.875))
    return 1;
  if (fix_div(a, FIX(0.5)) != FIX(7))
    return 1;
  fix r = fix_sqrt(FIX(2));
  if (r < 92680 || r > 92684)
    return 1;
  return fix_sin_deg(30) == 32768 && fix_sin_deg(-90) == -65536 ? 0 : 1;
}
