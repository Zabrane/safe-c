#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <map>
#include <algorithm>
#include <span>
std::string f(const std::vector<std::string> &parts) { std::string s; for (const auto &p : parts) { if (!s.empty()) s += ", "; s += p; } return s; }
