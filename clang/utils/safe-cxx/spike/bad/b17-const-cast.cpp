#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <functional>
#include <map>
#include <span>
void f(const std::string &s) { const_cast<std::string &>(s).clear(); }
