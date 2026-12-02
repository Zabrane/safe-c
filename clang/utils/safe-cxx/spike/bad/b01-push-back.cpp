#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <functional>
#include <map>
#include <span>
int f() { std::vector<int> v{1}; int &x = v[0]; v.push_back(2); return x; }
