#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <functional>
#include <map>
#include <span>
struct S { std::vector<int> v{1}; int &first() { return v[0]; } void grow() { v.push_back(1); } };
int f() { S s; int &x = s.first(); s.grow(); return x; }
