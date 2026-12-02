#include <algorithm>
#include <string>
#include <string_view>
#include <vector>
struct B {
  std::string s;
  B &add(const std::string &t) {
    s += t;
    return *this;
  }
};
size_t f() {
  B b;
  b.add("x").add("y");
  return b.s.size();
}
