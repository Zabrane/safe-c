#include <span>
#include <vector>
int main() {
  std::vector<int> v(10);
  std::span<int> s(v.begin(), 100);
  return s[50];
}
