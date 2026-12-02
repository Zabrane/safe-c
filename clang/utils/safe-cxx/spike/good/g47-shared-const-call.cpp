#include <cassert>
#include <cstdlib>
#include <map>
#include <memory>
#include <string>
#include <vector>
struct V {
  int n = 3;
  int get() const { return n; }
};
int f(const std::shared_ptr<V> &p) { return p->get(); }
