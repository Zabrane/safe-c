#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <map>
#include <algorithm>
#include <span>
int f(const std::vector<int> &v) { int s = 0; for (int x : v) s += x; return s; }
