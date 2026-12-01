/* opaque handle, as proposal (2) */
struct handle;
struct handle *_Owned _Nullable handle_new(int v);
int handle_get(const struct handle *h);
void handle_free(struct handle *_Owned h);
