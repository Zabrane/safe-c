#include <algorithm>
#include <map>
#include <memory>
#include <optional>
#include <span>
#include <string>
#include <string_view>
#include <vector>
struct Pt {
  int x = 0, y = 0;
  void flip() { std::swap(x, y); }
};
int f() {
  Pt p{1, 2};
  p.flip();
  return p.x;
}
