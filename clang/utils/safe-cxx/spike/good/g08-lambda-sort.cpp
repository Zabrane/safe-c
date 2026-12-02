#include <algorithm>
#include <map>
#include <memory>
#include <optional>
#include <span>
#include <string>
#include <string_view>
#include <vector>
void f(std::vector<int> &v, int pivot) {
  std::sort(v.begin(), v.end(),
            [&](int a, int b) { return (a - pivot) < (b - pivot); });
}
