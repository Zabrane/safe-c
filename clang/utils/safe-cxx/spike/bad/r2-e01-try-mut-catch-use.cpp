#include <span>
#include <stdexcept>
#include <vector>
void boom(int x) {
  if (x)
    throw std::runtime_error("x");
}
int main(int argc, char **) {
  std::vector<int> v{1, 2, 3};
  std::span<int> s = v;
  try {
    v.clear();
    v.shrink_to_fit();
    boom(argc);
  } catch (...) {
    return s[0];
  }
  return 0;
}
