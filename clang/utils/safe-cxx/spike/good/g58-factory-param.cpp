#include <memory>
#include <optional>
struct S {
  int x = 7;
};
std::unique_ptr<S> make();
int f(const std::unique_ptr<S> &q) {
  auto p = make();
  return p->x + q->x;
}
