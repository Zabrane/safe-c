#include <vector>
#include <string>
#include <string_view>
#include <memory>
#include <optional>
#include <map>
#include <algorithm>
#include <span>
void f(std::vector<int> &v, int pivot) { std::sort(v.begin(), v.end(), [&](int a, int b) { return (a - pivot) < (b - pivot); }); }
