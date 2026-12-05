// A constexpr char array not initialized from a literal need not end in NUL:
// std::string reads past it.
#include <string>
constexpr char kNoNul[] = {'a', 'b', 'c'};
int main() {
  std::string s(kNoNul);
  return (int)s.size();
}
