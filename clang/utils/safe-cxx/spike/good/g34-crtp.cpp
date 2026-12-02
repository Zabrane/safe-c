#include <vector>
template <class D> struct Base {
  int n = 1;
};
struct Impl : Base<Impl> {
  int m = 2;
};
int f() {
  Impl i;
  return i.n + i.m;
}
