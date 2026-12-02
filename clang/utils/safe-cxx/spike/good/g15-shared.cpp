#include <algorithm>
#include <map>
#include <memory>
#include <optional>
#include <span>
#include <string>
#include <string_view>
#include <vector>
int f() {
  auto a = std::make_shared<int>(5);
  auto b = a;
  *b += 1;
  return *a;
}
