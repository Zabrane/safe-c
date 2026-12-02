#include <algorithm>
#include <map>
#include <memory>
#include <stdexcept>
#include <string>
#include <vector>
size_t f(const std::unique_ptr<std::vector<int>> &p) { return p->size(); }
