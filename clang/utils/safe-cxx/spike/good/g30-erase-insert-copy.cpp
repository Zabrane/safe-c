#include <algorithm>
#include <iterator>
#include <vector>
void f(std::vector<int> &v, const std::vector<int> &w, std::vector<int> &out) {
  if (!v.empty())
    v.erase(v.begin());
  v.insert(v.end(), w.begin(), w.end());
  out.clear();
  std::copy(v.begin(), v.end(), std::back_inserter(out));
}
