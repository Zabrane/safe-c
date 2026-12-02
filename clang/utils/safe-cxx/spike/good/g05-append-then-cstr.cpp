#include <vector>
#include <string>
#include <memory>
#include <cstring>
#include <cstdio>
size_t f() { std::string s = "a"; s += "bc"; return std::strlen(s.c_str()); }
