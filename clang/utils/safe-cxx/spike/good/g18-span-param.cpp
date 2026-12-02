#include <algorithm>
#include <map>
#include <memory>
#include <optional>
#include <span>
#include <string>
#include <string_view>
#include <vector>
int sum(std::span<const int> s) {
  int t = 0;
  for (int x : s)
    t += x;
  return t;
}
int f() {
  std::vector<int> v{1, 2, 3};
  return sum(v);
}
