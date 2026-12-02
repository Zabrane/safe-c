// An iterator used after erase removed its element.
#include <vector>

int main() {
  std::vector<int> v = {1, 2, 3};
  auto it = v.begin();
  v.erase(it);
  return *it;
}
