#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <functional>
#include <map>
#include <span>
struct S { std::vector<int> v{1}; };
int f() { S s; int &x = s.v[0]; s.v.push_back(2); return x; }
