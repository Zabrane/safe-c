#include <cstdio>
#include <optional>
#include <string_view>
#include <vector>
int main() {
  std::string_view s = "ab";
  volatile int i = 9;
  std::printf("%c\n", s[i]);
}
