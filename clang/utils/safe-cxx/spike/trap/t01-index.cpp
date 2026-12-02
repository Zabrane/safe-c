#include <vector>
#include <optional>
#include <string_view>
#include <cstdio>
int main() { std::vector<int> v{1, 2}; volatile int i = 5; std::printf("%d\n", v[i]); }
