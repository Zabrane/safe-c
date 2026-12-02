#include <vector>
std::vector<bool>::reference get() {
  std::vector<bool> b(8);
  return b[0];
}
int main() {
  auto r = get();
  bool x = r;
  return x;
}
