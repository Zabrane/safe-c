// Member ranges, find with a literal, std::begin: all safe.
#include <algorithm>
#include <string>
#include <vector>
struct Names {
  std::vector<std::string> names;
  // (a) a member container's own begin(), end() pair: "not X.begin(), X.end()"
  void sort() { std::sort(names.begin(), names.end()); }
};
// (b) std::string::find with a string literal: "not with a length"
bool has_gap(const std::string &s) { return s.find("> <") != std::string::npos; }
// (c) std::begin on a non-const vector counts as invalidating it
// (v.begin() is accepted)
int firsts(std::vector<std::string> v) {
  int n = 0;
  for (auto it = std::begin(v); it != v.end(); ++it)
    n += std::begin(v) == it;
  return n;
}
int main() { return 0; }
