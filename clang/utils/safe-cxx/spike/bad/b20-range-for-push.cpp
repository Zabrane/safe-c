#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <functional>
#include <map>
#include <span>
void f() { std::vector<int> v{1, 2}; for (int &x : v) v.push_back(x); }
