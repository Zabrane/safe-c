#include <algorithm>
#include <initializer_list>
#include <map>
#include <memory>
#include <string>
#include <vector>
int f() {
  std::vector<int> v{1};
  auto first = [](std::vector<int> &x) -> int & { return x[0]; };
  first(v) = 2;
  return v[0];
}
