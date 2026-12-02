// A reference into a vector, kept across push_back.
// push_back may move the elements to new memory,
// so 'first' would point at freed memory.
#include <vector>

int main() {
  std::vector<int> v = {1, 2, 3};
  int &first = v[0];
  v.push_back(4);
  return first;
}
