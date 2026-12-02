#include <set>
int main() {
  std::set<int> s{1, 2};
  s.erase(s.end());
  return s.size();
}
