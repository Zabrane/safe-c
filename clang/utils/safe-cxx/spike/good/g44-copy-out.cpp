#include <algorithm>
#include <span>
#include <stdexcept>
#include <string>
#include <string_view>
#include <vector>
void f(const std::vector<int> &v, std::vector<int> &w) {
  w.resize(v.size());
  std::copy(v.begin(), v.end(), w.begin());
}
