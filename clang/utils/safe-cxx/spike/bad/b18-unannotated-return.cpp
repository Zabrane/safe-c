#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <functional>
#include <map>
#include <span>
int &get(std::vector<int> &v) { return v[0]; }
int f() { std::vector<int> v{1}; int &x = get(v); v.push_back(1); return x; }
