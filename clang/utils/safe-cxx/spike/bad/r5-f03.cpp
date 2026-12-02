#include <vector>
int main() {
  std::vector<int> v(100, 1);
  auto b = v.begin();
  auto e = b + 1;
  v.assign(1000, 2);
  return *e;
}
