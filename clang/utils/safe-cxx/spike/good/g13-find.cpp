#include <algorithm>
#include <map>
#include <memory>
#include <optional>
#include <span>
#include <string>
#include <string_view>
#include <vector>
bool f(std::vector<int> &v) {
  auto it = std::find(v.begin(), v.end(), 3);
  bool found = it != v.end();
  v.push_back(4);
  return found;
}
