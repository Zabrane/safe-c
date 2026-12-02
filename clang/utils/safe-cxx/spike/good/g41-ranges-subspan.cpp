#include <algorithm>
#include <span>
#include <stdexcept>
#include <string>
#include <string_view>
#include <vector>
void f(std::vector<int> &v) {
  if (v.size() >= 4)
    std::ranges::sort(std::span(v).subspan(1, 3));
  std::sort(v.begin(), v.end());
}
