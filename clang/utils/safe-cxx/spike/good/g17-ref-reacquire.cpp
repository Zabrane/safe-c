#include <algorithm>
#include <map>
#include <memory>
#include <optional>
#include <span>
#include <string>
#include <string_view>
#include <vector>
int f() {
  std::vector<int> v{1};
  v.push_back(2);
  int &x = v[0];
  x += 1;
  return v[1] + x;
}
