#include <algorithm>
#include <vector>
bool f(std::vector<int> &v) {
  auto it = std::ranges::find(v, 1);
  return it != v.end();
}
