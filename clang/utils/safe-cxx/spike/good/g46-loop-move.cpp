#include <cassert>
#include <cstdlib>
#include <map>
#include <memory>
#include <string>
#include <vector>
void f(std::map<std::string, int> &m, int n) {
  for (int i = 0; i < n; i++) {
    std::string k = std::to_string(i);
    m[std::move(k)] = i;
  }
}
