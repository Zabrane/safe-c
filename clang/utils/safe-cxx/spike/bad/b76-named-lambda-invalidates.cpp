#include <string>
#include <string_view>
#include <vector>
int main() { std::vector<int> v{1}; int& e = v[0]; auto add = [&v] { v.push_back(1); }; add(); return e; }
