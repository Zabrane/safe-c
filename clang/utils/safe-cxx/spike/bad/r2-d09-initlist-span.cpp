#include <initializer_list>
#include <span>
std::span<const int> f(std::initializer_list<int> il) { return il; }
int main() {
  std::span<const int> s = f({1, 2, 3});
  return s[0];
}
