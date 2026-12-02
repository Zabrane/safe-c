#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <functional>
#include <map>
#include <span>
char f() { std::string s = "abc"; std::string_view sv = s; s += std::string(100, 'x'); return sv[0]; }
