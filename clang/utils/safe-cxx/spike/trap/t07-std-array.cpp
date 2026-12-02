#include <array>
#include <cstdio>
#include <string>
#include <vector>
int main() {
  std::array<int, 2> a{};
  volatile int i = 3;
  std::printf("%d\n", a[i]);
}
