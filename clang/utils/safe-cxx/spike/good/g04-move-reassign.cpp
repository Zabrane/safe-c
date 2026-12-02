#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <map>
#include <algorithm>
#include <span>
int f() { auto p = std::make_unique<int>(1); auto q = std::move(p); p = std::make_unique<int>(2); return *p + *q; }
