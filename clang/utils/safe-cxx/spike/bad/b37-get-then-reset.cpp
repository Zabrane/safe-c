#include <vector>
#include <string>
#include <memory>
#include <cstring>
#include <cstdio>
int f() { auto p = std::make_unique<int>(1); int *raw = p.get(); p.reset(); return *raw; }
