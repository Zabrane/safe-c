#include <algorithm>
#include <map>
#include <memory>
#include <stdexcept>
#include <string>
#include <vector>
int f(std::vector<int> &v) {
  try {
    v.push_back(1);
    if (v.size() > 100)
      throw std::runtime_error("big");
  } catch (const std::exception &) {
    v.clear();
  }
  return (int)v.size();
}
