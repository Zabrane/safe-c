#include <span>
#include <vector>
int main() {
  std::span<int> sp;
  try {
    std::vector<int> w(4, 2);
    sp = w;
    throw 1;
  } catch (int) {
    return sp[0];
  }
  return 0;
}
