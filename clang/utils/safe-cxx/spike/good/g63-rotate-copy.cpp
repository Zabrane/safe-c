#include <algorithm>
#include <vector>
void f(const std::vector<int> &a, std::vector<int> &b) {
  b.resize(a.size());
  std::rotate_copy(a.begin(), a.begin(), a.end(), b.begin());
}
