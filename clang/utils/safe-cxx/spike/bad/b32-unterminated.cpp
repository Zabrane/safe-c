#include <algorithm>
#include <cstring>
#include <string>
#include <string_view>
#include <vector>
size_t f() {
  std::vector<char> v{'a'};
  std::string s(v.data());
  return s.size();
}
