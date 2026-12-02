// Range-for over a std::array of views of temporary strings: the strings die before the loop body.
#include <array>
#include <cstdio>
#include <string>
#include <string_view>
std::string mk(char c) { return std::string(40, c); }
int main() {
  int n = 0;
  for (std::string_view s : std::array<std::string_view, 2>{mk('a'), mk('b')}) n += s[5];
  std::printf("%d\n", n);
  return 0;
}
