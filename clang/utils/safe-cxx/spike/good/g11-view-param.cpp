#include <algorithm>
#include <map>
#include <memory>
#include <optional>
#include <span>
#include <string>
#include <string_view>
#include <vector>
size_t count(std::string_view s, char c) {
  size_t n = 0;
  for (char x : s)
    n += x == c;
  return n;
}
size_t f() {
  std::string s = "banana";
  return count(s, 'a');
}
