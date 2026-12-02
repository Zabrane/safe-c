#include <array>
#include <cstdio>
#include <string>
#include <vector>
int main() {
  std::string s = "ab";
  volatile int n = 40;
  std::printf("%c\n", *(s.begin() + n));
}
