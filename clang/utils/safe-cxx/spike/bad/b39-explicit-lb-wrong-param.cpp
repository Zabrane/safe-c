#include <vector>
int &pick(int &a [[clang::lifetimebound]], int &b) { return b; }
int &g(int &a) {
  int b = 2;
  return pick(a, b);
}
