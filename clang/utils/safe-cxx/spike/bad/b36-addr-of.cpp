#include <algorithm>
#include <cstring>
#include <string>
#include <string_view>
#include <vector>
size_t f() {
  char c = 'a';
  return std::strlen(&c);
}
