#include <vector>
#include <string>
#include <string_view>
#include <cstring>
#include <algorithm>
void f(std::vector<char> &d, const std::string &s) { std::memcpy(d.data(), s.c_str(), 100); }
