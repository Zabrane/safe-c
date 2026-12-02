#include <map>
bool f(std::map<int, int> &m) {
  m.insert({1, 2});
  m.emplace(3, 4);
  return m.insert({5, 6}).second;
}
