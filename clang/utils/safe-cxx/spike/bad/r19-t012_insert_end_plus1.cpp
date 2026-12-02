#include <cstdio>
#include <vector>
int main() {
  std::vector<int> v(3, 1);
  v.reserve(8);
  v.insert(v.begin() + 4, 7);
  printf("%d %d\n", (int)v.size(), v[3]);
}
