#include <algorithm>
#include <initializer_list>
#include <map>
#include <memory>
#include <string>
#include <vector>
int f(const std::map<std::string, int> &m) {
  return m.contains("a") ? m.at("a") : 0;
}
