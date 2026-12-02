#include <algorithm>
#include <vector>
long f(std::vector<int> &v) {
  if (v.empty())
    return 0;
  const int &r = v[0];
  return std::count_if(v.begin(), v.end(), [&](int x) { return x == r; });
}
