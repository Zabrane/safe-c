#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <map>
#include <algorithm>
#include <span>
std::optional<int> parse(std::string_view s) { if (s.empty()) return std::nullopt; return int(s[0] - '0'); }
int f() { auto o = parse("7"); return o ? *o : 0; }
