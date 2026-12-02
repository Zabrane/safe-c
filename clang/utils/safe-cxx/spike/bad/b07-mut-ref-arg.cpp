#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <functional>
#include <map>
#include <span>
void sink(std::vector<int> &w);
int f() { std::vector<int> v{1}; int &x = v[0]; sink(v); return x; }
