#include <vector>
void f(std::vector<int> &v) { v.insert(v.end(), v.begin(), v.end()); }
