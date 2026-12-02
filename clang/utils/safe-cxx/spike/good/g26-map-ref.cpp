#include <map>
int f() {
  std::map<int, int> m;
  int &x = m[1];
  x += 2;
  return m[1];
}
