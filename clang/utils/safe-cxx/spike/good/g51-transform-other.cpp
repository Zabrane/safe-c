#include <algorithm>
#include <iterator>
#include <vector>
void f(const std::vector<int> &v, std::vector<int> &w) {
  w.clear();
  std::transform(v.begin(), v.end(), std::back_inserter(w),
                 [](int x) { return x * 2; });
}
