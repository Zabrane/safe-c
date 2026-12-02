#include <algorithm>
#include <vector>
int main() {
  std::vector<int> v(20, 1);
  std::sort(v.end(), v.begin());
  return v[0];
}
