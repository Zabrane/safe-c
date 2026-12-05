// Default argument: a string constant viewed with a length past its end.
#include <string_view>
const char* const k = "ab";
int f(std::string_view v = std::string_view(k, 40)) { return v[30]; }
int main() { return f() == 77; }
