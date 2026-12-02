#include <algorithm>
#include <map>
#include <memory>
#include <optional>
#include <span>
#include <string>
#include <string_view>
#include <vector>
void f() {
  std::vector<int> v{1, 2};
  int &a = v[0];
  int &b = v[1];
  a = b;
  b = 3;
}
