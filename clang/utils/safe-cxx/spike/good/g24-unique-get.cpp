#include <cstdio>
#include <cstring>
#include <memory>
#include <string>
#include <vector>
struct Node {
  int val = 0;
};
int f() {
  auto n = std::make_unique<Node>();
  Node *p = n.get();
  p->val = 3;
  return n->val;
}
