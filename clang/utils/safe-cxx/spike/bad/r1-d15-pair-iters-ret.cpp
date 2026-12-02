#include <utility>
#include <vector>
std::pair<std::vector<int>::iterator, int> mk(std::vector<int> &v) {
  return {v.begin(), 0};
}
int main() {
  std::vector<int> v{1};
  auto p = mk(v);
  v.resize(1000);
  return *p.first;
}
