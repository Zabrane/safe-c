#include <vector>
#include <string>
#include <string_view>
#include <cstring>
#include <algorithm>
size_t f() { std::vector<char> v{'a'}; std::string s(v.data()); return s.size(); }
