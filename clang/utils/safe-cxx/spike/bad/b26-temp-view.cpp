#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <functional>
#include <map>
#include <span>
char f() { std::string_view sv = std::string("hello world, long enough"); return sv[0]; }
