/* sees handle opaque; forwards to evil, built with layout B */
struct handle;
void evil(struct handle *h);
void fwd(struct handle *h) { evil(h); }
