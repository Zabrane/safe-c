#include <algorithm>
#include <map>
#include <memory>
#include <stdexcept>
#include <string>
#include <vector>
size_t f() {
  std::map<int, int> m{{1, 2}}, n;
  auto nh = m.extract(1);
  n.insert(std::move(nh));
  return n.size();
}
