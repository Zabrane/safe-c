#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <functional>
#include <map>
#include <span>
int f() { std::vector<int> v{1}; std::span<int> s = v; v.push_back(2); return s[0]; }
