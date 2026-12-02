#include <utility>
#include <vector>
int main() {
  std::vector<std::pair<int, int>> v{{1, 2}};
  auto &[a, b] = v[0];
  v.resize(1000);
  return a;
}
