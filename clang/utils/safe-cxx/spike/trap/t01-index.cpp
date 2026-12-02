#include <cstdio>
#include <optional>
#include <string_view>
#include <vector>
int main() {
  std::vector<int> v{1, 2};
  volatile int i = 5;
  std::printf("%d\n", v[i]);
}
