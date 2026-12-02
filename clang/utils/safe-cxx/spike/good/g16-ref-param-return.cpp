#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <map>
#include <algorithm>
#include <span>
const std::string &longer(const std::string &a [[clang::lifetimebound]], const std::string &b [[clang::lifetimebound]]) { return a.size() >= b.size() ? a : b; }
size_t f() { std::string x = "aa", y = "b"; return longer(x, y).size(); }
