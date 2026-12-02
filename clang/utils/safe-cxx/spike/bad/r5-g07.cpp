#include <vector>
int main() {
  std::vector<int> v(100, 1);
  auto it = v.begin();
  int &r = it[3];
  v.assign(1000, 2);
  return r;
}
