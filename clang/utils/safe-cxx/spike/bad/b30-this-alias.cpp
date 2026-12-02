#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <functional>
#include <map>
#include <span>
struct S { std::vector<int> v{1}; void add(const int &x) { v.push_back(x); v.push_back(x); } };
void f() { S s; s.add(s.v[0]); }
