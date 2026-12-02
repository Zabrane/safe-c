#include <algorithm>
#include <map>
#include <memory>
#include <optional>
#include <span>
#include <string>
#include <string_view>
#include <vector>
const std::string &longer(const std::string &a [[clang::lifetimebound]],
                          const std::string &b [[clang::lifetimebound]]) {
  return a.size() >= b.size() ? a : b;
}
size_t f() {
  std::string x = "aa", y = "b";
  return longer(x, y).size();
}
