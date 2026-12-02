#include <vector>
#include <string>
#include <memory>
#include <cstring>
#include <cstdio>
void f(std::vector<int> &v) { v.push_back(1); v.push_back(2); v[0] = 3; }
