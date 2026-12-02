#include <algorithm>
#include <map>
#include <memory>
#include <optional>
#include <span>
#include <string>
#include <string_view>
#include <vector>
std::optional<int> parse(std::string_view s) {
  if (s.empty())
    return std::nullopt;
  return int(s[0] - '0');
}
int f() {
  auto o = parse("7");
  return o ? *o : 0;
}
