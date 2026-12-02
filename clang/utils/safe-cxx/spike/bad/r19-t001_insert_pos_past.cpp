#include <cstdio>
#include <vector>
int main() {
  std::vector<int> v(3, 1);
  v.reserve(200);
  v.insert(v.begin() + 100, 7);
  printf("%d\n", (int)v.size());
}
