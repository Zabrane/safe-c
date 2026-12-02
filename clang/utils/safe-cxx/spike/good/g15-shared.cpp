#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <map>
#include <algorithm>
#include <span>
int f() { auto a = std::make_shared<int>(5); auto b = a; *b += 1; return *a; }
