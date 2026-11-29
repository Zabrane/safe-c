// Built with safecc against the system's unmodified zlib.h and -lz.
#include <zlib.h>
#include <stdio.h>
#include <string.h>
int main(void) {
  const char text[] = "safe c safe c safe c safe c";
  Bytef packed[128];
  uLongf packed_len = sizeof packed;
  if (compress(packed, &packed_len, (const Bytef *)text, sizeof text) != Z_OK)
    return 1;
  char back[sizeof text];
  uLongf back_len = sizeof back;
  if (uncompress((Bytef *)back, &back_len, packed, packed_len) != Z_OK)
    return 1;
  printf("%s %lu %lu %s\n", back, (unsigned long)back_len,
         crc32(0, (const Bytef *)text, sizeof text), zlibVersion());
  return strcmp(back, text) != 0;
}
