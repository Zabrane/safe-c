/* sees handle opaque; the channel is a function pointer to evil (layout B),
   handed out in a struct field (Safe C has no global function pointer that
   takes a pointer). */
struct handle;
struct ops { void (*f)(struct handle *); };
void evil(struct handle *h);
void get_ops(struct ops *o) { o->f = evil; }
