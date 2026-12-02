#include <algorithm>
#include <initializer_list>
#include <map>
#include <memory>
#include <string>
#include <vector>
struct S {
  std::vector<int> x{1}, y;
};
int f() {
  S s;
  int &a = s.x[0];
  s.y.push_back(1);
  return a;
}
