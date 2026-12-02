#include <list>
int main() {
  std::list<int> l{1, 2, 3};
  auto e = l.erase(l.end(), l.begin());
  (void)e;
  return l.size();
}
