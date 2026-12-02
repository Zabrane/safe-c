#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <map>
#include <algorithm>
#include <span>
int f() { std::vector<int> v; for (int i = 0; i < 10; i++) v.push_back(i); return v[3] + (int)v.size(); }
