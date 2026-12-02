#include <vector>
#include <string>
#include <string_view>
#include <cstring>
#include <algorithm>
char f() { std::string s = "ab"; std::string_view sv(s.c_str(), 1000); return sv[500]; }
