// Default argument builds a std::string from an unterminated table.
#include <string>
static constexpr char kRaw[3] = {'a', 'b', 'c'};
size_t f(std::string s = std::string(kRaw)) { return s.size(); }
int main() { return f() == 77; }
