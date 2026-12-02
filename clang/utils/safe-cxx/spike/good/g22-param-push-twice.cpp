#include <cstdio>
#include <cstring>
#include <memory>
#include <string>
#include <vector>
void f(std::vector<int> &v) {
  v.push_back(1);
  v.push_back(2);
  v[0] = 3;
}
