#include <algorithm>
#include <map>
#include <memory>
#include <stdexcept>
#include <string>
#include <vector>
int f() {
  auto up = std::make_unique<std::vector<int>>(3, 1);
  int s = 0;
  std::for_each(up->begin(), up->end(), [&](int x) { s += x; });
  return s;
}
