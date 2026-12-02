#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <map>
#include <algorithm>
#include <span>
struct Pt { int x, y; void flip() { std::swap(x, y); } };
int f() { Pt p{1, 2}; p.flip(); return p.x; }
