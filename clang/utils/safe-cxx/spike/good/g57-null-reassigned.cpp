#include <memory>
#include <optional>
struct S {
  int x = 7;
};
int f() {
  auto p = std::make_unique<S>();
  p.reset();
  p = std::make_unique<S>();
  std::optional<int> o;
  if (o.has_value())
    return *o;
  o = 3;
  return p->x + *o;
}
