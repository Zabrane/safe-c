#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <functional>
#include <map>
#include <span>
void g(std::vector<int> &v, int &x) { v.push_back(1); x = 2; }
void f() { std::vector<int> v{1}; g(v, v[0]); }
