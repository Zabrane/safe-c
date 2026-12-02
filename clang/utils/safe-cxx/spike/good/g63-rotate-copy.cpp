#include <algorithm>
#include <iterator>
#include <vector>
void f(const std::vector<int> &a, std::vector<int> &b) {
  b.clear();
  std::rotate_copy(a.begin(), a.begin(), a.end(), std::back_inserter(b));
}
