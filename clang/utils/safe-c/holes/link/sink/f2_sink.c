/* sees handle opaque; sink is its only symbol that reaches handle */
struct handle;
void sink(struct handle *h) { (void)h; }
