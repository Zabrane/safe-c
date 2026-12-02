#include <algorithm>
#include <vector>
#include <ranges>
int main() {
  std::vector<int> v{3, 1, 2};
  int lim = 2;
  std::ranges::sort(v, [&](int a, int b) { return a < b; });
  auto n = std::ranges::count_if(v, [&](int a) { return a < lim; });
  auto cmp = [&](int a, int b) { return a + lim < b; };
  std::sort(v.begin(), v.end(), cmp);
  return (int)n;
}
