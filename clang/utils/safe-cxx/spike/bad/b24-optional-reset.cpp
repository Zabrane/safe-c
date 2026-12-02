#include <functional>
#include <map>
#include <memory>
#include <optional>
#include <span>
#include <string>
#include <string_view>
#include <vector>
int f() {
  std::optional<int> o = 1;
  int &x = *o;
  o.reset();
  return x;
}
