#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <functional>
#include <map>
#include <span>
int f() { std::optional<int> o = 1; int &x = *o; o.reset(); return x; }
