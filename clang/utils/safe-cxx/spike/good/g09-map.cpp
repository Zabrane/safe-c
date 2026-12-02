#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <map>
#include <algorithm>
#include <span>
int f() { std::map<std::string, int> m; m["a"] = 1; m["b"] += 2; int t = 0; for (const auto &[k, v] : m) t += v; return t; }
