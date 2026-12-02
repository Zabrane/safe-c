typedef int (*op)(int);
static int inc(int x) { return x + 1; }
static int dec(int x) { return x - 1; }
static const op ops[2] = {inc, dec};
static int (*const ops2[2])(int) = {inc, dec};
int main(void) { return ops[0](1) + ops2[1](1) - 2; }
