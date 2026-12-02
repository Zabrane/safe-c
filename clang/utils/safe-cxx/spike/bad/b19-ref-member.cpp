#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <functional>
#include <map>
#include <span>
struct H { int &r; };
H f() { int a = 1; return H{a}; }
