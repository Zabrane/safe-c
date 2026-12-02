#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <map>
#include <algorithm>
#include <span>
struct Shape { virtual ~Shape() = default; virtual int area() const = 0; };
struct Sq : Shape { int s; explicit Sq(int s) : s(s) {} int area() const override { return s * s; } };
int f() { std::vector<std::unique_ptr<Shape>> v; v.push_back(std::make_unique<Sq>(3)); int t = 0; for (const auto &p : v) t += p->area(); return t; }
