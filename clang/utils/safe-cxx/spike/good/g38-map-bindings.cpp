#include <algorithm>
#include <map>
#include <memory>
#include <stdexcept>
#include <string>
#include <vector>
int f(const std::map<std::string, int> &m) {
  int t = 0;
  for (const auto &[k, v] : m)
    t += v + (int)k.size();
  return t;
}
