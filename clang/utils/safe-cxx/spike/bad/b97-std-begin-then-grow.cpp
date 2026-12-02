#include <vector>
int main() {
  std::vector<int> v{1};
  auto it = std::begin(v);
  v.push_back(2);
  return *it;
}
