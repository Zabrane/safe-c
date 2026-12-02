#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <map>
#include <algorithm>
#include <span>
std::vector<std::string> split(std::string_view s) { std::vector<std::string> out; std::string cur; for (char c : s) { if (c == ',') { out.push_back(cur); cur.clear(); } else cur += c; } out.push_back(cur); return out; }
