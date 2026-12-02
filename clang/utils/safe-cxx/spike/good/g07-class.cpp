#include <algorithm>
#include <map>
#include <memory>
#include <optional>
#include <span>
#include <string>
#include <string_view>
#include <vector>
class Stack {
  std::vector<int> items;

public:
  void push(int x) { items.push_back(x); }
  int pop() {
    int x = items.back();
    items.pop_back();
    return x;
  }
  bool empty() const { return items.empty(); }
};
int f() {
  Stack s;
  s.push(1);
  s.push(2);
  return s.pop();
}
