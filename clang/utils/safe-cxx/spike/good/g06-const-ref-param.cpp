#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <map>
#include <algorithm>
#include <span>
size_t n(const std::vector<int> &v) { return v.size(); }
size_t f() { std::vector<int> v{1}; return n(v); }
