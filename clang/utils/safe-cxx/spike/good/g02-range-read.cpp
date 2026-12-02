#include <algorithm>
#include <map>
#include <memory>
#include <optional>
#include <span>
#include <string>
#include <string_view>
#include <vector>
int f(const std::vector<int> &v) {
  int s = 0;
  for (int x : v)
    s += x;
  return s;
}
