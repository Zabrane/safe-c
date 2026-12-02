#include <map>
int f() {
  std::map<int, int> m{{1, 2}};
  int k = 1;
  int &x = m[k];
  m.erase(k);
  return x;
}
