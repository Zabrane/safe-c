#include <ranges>
#include <vector>
void f(std::vector<int> &v) {
  v.insert(std::ranges::next(v.begin(), 1, v.end()), 5);
  v.erase(std::ranges::next(v.begin(), 1, v.end()));
  v.insert(v.end(), 6);
}
