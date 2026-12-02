// Compiles: owners, borrows and bounds checks
// the safe way.
#include <memory>
#include <span>
#include <vector>

struct node {
  int value = 0;
  std::unique_ptr<node> next;
};

int sum(std::span<const int> xs) {
  int total = 0;
  for (int x : xs)
    total += x;
  return total;
}

int main() {
  std::vector<int> v = {1, 2, 3};
  v.push_back(4);
  auto head = std::make_unique<node>(node{1, nullptr});
  head->next = std::make_unique<node>(node{2, nullptr});
  // at() is checked: out of range throws.
  return sum(v) + v.at(0) + head->next->value;
}
