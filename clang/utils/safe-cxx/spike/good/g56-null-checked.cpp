#include <memory>
#include <optional>
struct S {
  int x = 7;
};
int f(bool b) {
  std::unique_ptr<int> p;
  if (b)
    p = std::make_unique<int>(1);
  if (!p)
    return 0;
  return *p;
}
