#include <functional>
#include <map>
#include <memory>
#include <optional>
#include <span>
#include <string>
#include <string_view>
#include <vector>
int f() {
  std::vector<int> v{1};
  int &x = v.back();
  v.pop_back();
  return x;
}
