#include <algorithm>
#include <map>
#include <memory>
#include <optional>
#include <span>
#include <string>
#include <string_view>
#include <vector>
int f() {
  std::map<std::string, int> m;
  m["a"] = 1;
  m["b"] += 2;
  int t = 0;
  for (const auto &[k, v] : m)
    t += v;
  return t;
}
