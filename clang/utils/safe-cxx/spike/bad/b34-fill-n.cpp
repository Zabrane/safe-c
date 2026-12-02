#include <vector>
#include <string>
#include <string_view>
#include <cstring>
#include <algorithm>
void f() { std::vector<int> v(2); std::fill_n(v.data(), 100, 0); }
