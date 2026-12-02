#include <vector>
#include <string>
#include <string_view>
#include <algorithm>
int f() { std::vector<std::vector<int>> vv{{1}}; int &x = vv[0][0]; vv[0].push_back(2); return x; }
