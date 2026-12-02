#include <algorithm>
#include <map>
#include <memory>
#include <optional>
#include <span>
#include <string>
#include <string_view>
#include <vector>
int f() {
  auto p = std::make_unique<int>(1);
  auto q = std::move(p);
  p = std::make_unique<int>(2);
  return *p + *q;
}
