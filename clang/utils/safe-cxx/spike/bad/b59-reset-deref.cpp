#include <memory>
#include <optional>
struct S {
  int x = 7;
};
int f() {
  auto p = std::make_unique<S>();
  p.reset();
  return p->x;
}
