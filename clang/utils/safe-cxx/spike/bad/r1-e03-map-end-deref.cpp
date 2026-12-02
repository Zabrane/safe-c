#include <map>
int main() {
  std::map<int, long> m{{1, 1}};
  return m.end()->second;
}
