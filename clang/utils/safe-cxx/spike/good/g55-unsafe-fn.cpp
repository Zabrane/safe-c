#include <string>
#include <string_view>
#include <vector>
__unsafe std::string_view keep(const std::string &s [[clang::lifetimebound]]) {
  std::string t = s;
  return t;
}
int f() {
  std::string s = "x";
  std::string_view v = keep(s);
  return (int)s.size();
}
