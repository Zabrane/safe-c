#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <map>
#include <algorithm>
#include <span>
void f() { std::vector<int> v{1, 2}; int &a = v[0]; int &b = v[1]; a = b; b = 3; }
