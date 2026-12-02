#include <span>
#include <string_view>
std::string_view tail(std::string_view s) { return s.substr(1); }
const int &first(std::span<const int> s) { return s[0]; }
