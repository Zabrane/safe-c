#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <functional>
#include <map>
#include <span>
std::string_view f() { std::string s = "x"; std::string_view sv = s; return sv; }
