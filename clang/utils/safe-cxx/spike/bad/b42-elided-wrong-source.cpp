#include <vector>
#include <string>
#include <string_view>
#include <algorithm>
std::string_view pick(std::string_view a, const std::string &s) { return s; }
std::string_view f() { std::string_view a = "x"; return pick(a, std::string("long enough to be on the heap....")); }
