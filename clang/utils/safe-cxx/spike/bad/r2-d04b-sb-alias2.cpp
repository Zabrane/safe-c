#include <utility>
#include <vector>
int main() {
  std::pair<std::vector<int>, int> p{{1, 2, 3}, 0};
  auto &[a, b] = p;
  int &r = p.first[0];
  a.clear();
  a.shrink_to_fit();
  r = 1;
  return b;
}
