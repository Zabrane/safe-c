#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <map>
#include <algorithm>
#include <span>
size_t count(std::string_view s, char c) { size_t n = 0; for (char x : s) n += x == c; return n; }
size_t f() { std::string s = "banana"; return count(s, 'a'); }
