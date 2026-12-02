#include <algorithm>
#include <initializer_list>
#include <map>
#include <memory>
#include <string>
#include <vector>
void f(std::vector<std::vector<int>> &g) {
  for (auto &row : g)
    std::sort(row.begin(), row.end());
}
