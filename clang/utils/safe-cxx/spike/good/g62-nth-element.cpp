#include <algorithm>
#include <vector>
void f(std::vector<int> &v) {
  if (!v.empty())
    std::nth_element(v.begin(), v.begin(), v.end());
}
