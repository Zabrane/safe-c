#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <functional>
#include <map>
#include <span>
int f() { std::vector<int> v{1}; auto it = v.begin(); v.clear(); return *it; }
