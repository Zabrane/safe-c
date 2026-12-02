#include <algorithm>
#include <span>
#include <stdexcept>
#include <string>
#include <string_view>
#include <vector>
constexpr std::string_view kName = "safe";
size_t f() { return kName.size(); }
