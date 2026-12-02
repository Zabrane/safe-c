#include <algorithm>
#include <memory>
#include <vector>
void f(const std::vector<int> &v, std::vector<int> &w) {
  w.resize(v.size());
  std::transform(v.begin(), v.end(), w.begin(), [](int x) { return x * 2; });
}
