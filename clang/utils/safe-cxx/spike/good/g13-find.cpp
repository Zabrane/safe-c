#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <map>
#include <algorithm>
#include <span>
bool f(std::vector<int> &v) { auto it = std::find(v.begin(), v.end(), 3); bool found = it != v.end(); v.push_back(4); return found; }
