#include <vector>
#include <string>
#include <memory>
#include <cstring>
#include <cstdio>
size_t f() { std::vector<int> v; auto &r = v; r.push_back(1); r.push_back(2); return r.size(); }
