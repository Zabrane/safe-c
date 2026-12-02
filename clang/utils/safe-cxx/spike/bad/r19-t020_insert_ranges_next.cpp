#include <cstdio>
#include <vector>
int main() {
  std::vector<int> v(3, 1);
  v.reserve(16);
  v.insert(v.cbegin() + 4, 9);
  printf("%d\n", (int)v.size());
}
