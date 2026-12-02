#include <string>
#include <string_view>
#include <vector>
int main() { std::vector<int> v; { int x = 1; auto f = [&x] { return x; }; v.push_back(f()); } return v[0]; }
