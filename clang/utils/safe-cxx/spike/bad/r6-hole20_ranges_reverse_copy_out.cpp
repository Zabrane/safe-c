#include <algorithm>
#include <utility>
#include <vector>
using VV = std::vector<std::vector<int>>;
int main() {
  VV dst(2, std::vector<int>(4, 1)), src(2, std::vector<int>(100, 2));
  int &r = dst[0][0];
  std::ranges::reverse_copy(src, dst.begin());
  return r;
}
