#include <algorithm>
#include <map>
#include <memory>
#include <optional>
#include <span>
#include <string>
#include <string_view>
#include <vector>
size_t n(const std::vector<int> &v) { return v.size(); }
size_t f() {
  std::vector<int> v{1};
  return n(v);
}
