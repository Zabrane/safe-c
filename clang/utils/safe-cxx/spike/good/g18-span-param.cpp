#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <map>
#include <algorithm>
#include <span>
int sum(std::span<const int> s) { int t = 0; for (int x : s) t += x; return t; }
int f() { std::vector<int> v{1, 2, 3}; return sum(v); }
