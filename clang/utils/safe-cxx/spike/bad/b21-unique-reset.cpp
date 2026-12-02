#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <functional>
#include <map>
#include <span>
int f() { auto p = std::make_unique<int>(1); int &x = *p; p.reset(); return x; }
