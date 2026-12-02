// A named lambda that captures by reference, called directly: calling it is
// a use of what it captured, like a call through a view class.
#include <string>
#include <vector>
int main() {
  int x = 0;
  auto inc = [&x] { ++x; };
  inc();
  inc();
  std::vector<int> v;
  auto add = [&v](int n) { v.push_back(n); };
  add(1);
  add(x);
  auto at = [&v](std::size_t i) { return v.at(i); };
  int sum = at(0) + at(1);
  std::string s;
  auto put = [&](char c) { s.push_back(c); ++x; };
  for (char c : std::string("abc"))
    put(c);
  for (int e : v)
    sum += e;
  return sum == 6 && s == "abc" && x == 5 ? 0 : 1;
}
