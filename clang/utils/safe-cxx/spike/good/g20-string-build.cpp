#include <algorithm>
#include <map>
#include <memory>
#include <optional>
#include <span>
#include <string>
#include <string_view>
#include <vector>
std::string f(const std::vector<std::string> &parts) {
  std::string s;
  for (const auto &p : parts) {
    if (!s.empty())
      s += ", ";
    s += p;
  }
  return s;
}
