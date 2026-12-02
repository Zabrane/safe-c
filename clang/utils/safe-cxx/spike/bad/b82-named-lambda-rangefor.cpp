#include <string>
#include <string_view>
#include <vector>
int main() { std::vector<int> v{1, 2}; auto add = [&v] { v.push_back(1); }; for (int e : v) { add(); (void)e; } }
