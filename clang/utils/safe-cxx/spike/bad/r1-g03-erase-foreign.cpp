#include <vector>
int main() {
  std::vector<int> v(10), w(10);
  v.erase(w.begin());
  return v[0];
}
