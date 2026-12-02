#include <vector>
#include <string>
#include <memory>
#include <cstring>
#include <cstdio>
struct Node { int val = 0; };
int f() { auto n = std::make_unique<Node>(); Node *p = n.get(); p->val = 3; return n->val; }
