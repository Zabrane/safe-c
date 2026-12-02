#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <functional>
#include <map>
#include <span>
std::vector<int> g{1};
int f() { int &x = g[0]; g.push_back(2); return x; }
