#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <functional>
#include <map>
#include <span>
struct P { int *p; };
P f() { int a = 1; return P{&a}; }
