#include <span>
#include <vector>
int main() {
  std::vector<int> v(100, 1);
  std::span<int> sp(v);
  auto f = sp.first(10);
  v.assign(1000, 2);
  return f[5];
}
