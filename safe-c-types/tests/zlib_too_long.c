// stops: the length says 1000 bytes, the buffer has 128. zlib would write past
// it; the types file's __counted_by(*destLen) stops the call first.
#include <zlib.h>
int main(void) {
  const char text[] = "safe c safe c safe c safe c";
  Bytef packed[128];
  uLongf packed_len = 1000;
  return compress(packed, &packed_len, (const Bytef *)text, sizeof text);
}
