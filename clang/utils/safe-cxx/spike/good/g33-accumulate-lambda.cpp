#include <algorithm>
#include <initializer_list>
#include <map>
#include <memory>
#include <string>
#include <vector>
int f(const std::vector<int> &v) {
  int sum = 0;
  std::for_each(v.begin(), v.end(), [&](int x) { sum += x; });
  return sum;
}
