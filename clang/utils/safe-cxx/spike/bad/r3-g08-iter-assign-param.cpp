#include <algorithm>
#include <vector>
int main() {
  std::vector<int> v(10, 1);
  std::vector<int> w(10, 1);
  auto it = w.begin();
  std::vector<int>::iterator &ri = it;
  ri = v.begin();
  v.resize(1000);
  return *it;
}
