#include <algorithm>
#include <map>
#include <memory>
#include <optional>
#include <span>
#include <string>
#include <string_view>
#include <vector>
struct Shape {
  virtual ~Shape() = default;
  virtual int area() const = 0;
};
struct Sq : Shape {
  int s = 0;
  explicit Sq(int s) : s(s) {}
  int area() const override { return s * s; }
};
int f() {
  std::vector<std::unique_ptr<Shape>> v;
  v.push_back(std::make_unique<Sq>(3));
  int t = 0;
  for (const auto &p : v)
    t += p->area();
  return t;
}
