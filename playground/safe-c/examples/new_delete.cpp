// new and delete are refused: an owner
// (std::unique_ptr, a container) frees for you.
struct node {
  int value = 0;
};

int main() {
  node *n = new node{1};
  int v = n->value;
  delete n;
  return v;
}
