/* sees handle opaque; defines fwd, which passes h to sink and to evil */
struct handle;
void sink(struct handle *h);
void evil(struct handle *h);
void fwd(struct handle *h) { sink(h); evil(h); }
