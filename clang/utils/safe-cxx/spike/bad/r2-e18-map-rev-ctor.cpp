#include <map>
int main() {
  std::map<int, int> m{{1, 2}, {3, 4}};
  std::map<int, int> n(m.end(), m.begin());
  return n.size();
}
