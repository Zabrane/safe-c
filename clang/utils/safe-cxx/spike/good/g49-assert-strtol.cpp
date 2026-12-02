#include <cassert>
#include <cstdlib>
#include <map>
#include <memory>
#include <string>
#include <vector>
long f(const std::string &s) {
  assert(!s.empty());
  return std::strtol(s.c_str(), nullptr, 16);
}
