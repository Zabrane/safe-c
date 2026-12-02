#include <vector>
#include <string>
#include <memory>
#include <cstring>
#include <cstdio>
void f(std::unique_ptr<int> &a) { std::unique_ptr<int> b(a.get()); }
