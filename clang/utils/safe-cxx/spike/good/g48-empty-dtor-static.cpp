#include <cassert>
#include <cstdlib>
#include <map>
#include <memory>
#include <string>
#include <vector>
struct Base {
  virtual ~Base() {}
  virtual int v() const { return 1; }
};
int f() {
  static const std::string s = "x";
  Base b;
  return b.v() + (int)s.size();
}
