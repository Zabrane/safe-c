#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <functional>
#include <map>
#include <span>
std::function<int()> f() { int a = 1; return [&a] { return a; }; }
