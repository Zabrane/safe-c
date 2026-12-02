#include <array>
#include <cstdio>
#include <string>
#include <vector>
int main() {
  std::vector<int> v{1, 2};
  std::printf("%d\n", *v.end());
}
