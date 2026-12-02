#include <algorithm>
#include <initializer_list>
#include <map>
#include <memory>
#include <string>
#include <vector>
int f() {
  auto p = std::make_unique<int>(1);
  p.reset();
  return p ? 1 : 0;
}
