#include <cstdio>
#include <cstring>
#include <memory>
#include <string>
#include <vector>
size_t f() {
  std::string s = "a";
  s += "bc";
  return std::strlen(s.c_str());
}
