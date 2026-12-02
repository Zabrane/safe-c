// Streams zlib's inflate through its z_stream, a library struct the types file
// restates with each buffer's length: compress a text, then inflate it 7 bytes
// at a time into a buffer that small.
#include <string.h>
#include <zlib.h>

int main(void) {
  const char text[] = "the quick brown fox jumps over the lazy dog, twice: "
                      "the quick brown fox jumps over the lazy dog";
  Bytef packed[256];
  uLongf packed_len = sizeof packed;
  if (compress(packed, &packed_len, (const Bytef *)text, sizeof text) != Z_OK)
    return 1;

  z_stream s = {0};
  if (inflateInit(&s) != Z_OK)
    return 2;
  s.next_in = packed;
  s.avail_in = (uInt)packed_len;
  Bytef out[sizeof text];
  uLong got = 0;
  int r = Z_OK;
  Bytef chunk[7];
  while (r == Z_OK) {
    s.next_out = chunk;
    s.avail_out = sizeof chunk;
    r = inflate(&s, Z_NO_FLUSH);
    uLong n = sizeof chunk - s.avail_out;
    if (got + n > sizeof out)
      return 3;
    memcpy(out + got, chunk, n);
    got += n;
  }
  inflateEnd(&s);
  return r == Z_STREAM_END && got == sizeof text && memcmp(out, text, got) == 0 ? 0 : 4;
}
