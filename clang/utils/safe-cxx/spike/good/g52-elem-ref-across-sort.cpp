#include <algorithm>
#include <memory>
#include <vector>
int f(std::vector<int> &v) {
  if (v.empty())
    return 0;
  int &r = v[0];
  std::sort(v.begin(), v.end());
  return r;
}
