#include <algorithm>
#include <ranges>
#include <vector>
void f([[clang::noescape]] const auto &g) { g(1); }
int main() {
  std::vector<int> v{3, 1, 2};
  std::vector<int> seen;
  int lim = 2, calls = 0;
  auto n = std::ranges::count_if(v, [&](int a) { return a < lim; });
  auto cmp = [&](int a, int b) { ++calls; return a + lim < b; };
  std::sort(v.begin(), v.end(), cmp);
  std::ranges::sort(v, cmp);
  auto rec = [&](int a) { seen.push_back(a); };
  std::for_each(v.begin(), v.end(), rec);
  std::ranges::for_each(v, rec);
  rec(4);
  f(rec);
  return (int)n + calls + (int)seen.size();
}
