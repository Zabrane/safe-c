#include <algorithm>
#include <initializer_list>
#include <map>
#include <memory>
#include <string>
#include <vector>
void f(std::vector<int> &v, const std::vector<int> &w, std::vector<int> &out) {
  if (!v.empty())
    v.erase(v.begin());
  v.insert(v.end(), w.begin(), w.end());
  out.resize(v.size());
  std::copy(v.begin(), v.end(), out.begin());
}
