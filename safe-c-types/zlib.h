// Safe C types for zlib: for each function, what it frees, keeps, and reads
// or writes. The header itself is zlib's own, unchanged.
#include_next <zlib.h>

const char *_Static zlibVersion(void);
const char *_Static zError(int err);
uLong compressBound(uLong sourceLen);
int compress(Bytef *__counted_by(*destLen) dest, uLongf *destLen,
             const Bytef *__counted_by(sourceLen) source, uLong sourceLen);
int compress2(Bytef *__counted_by(*destLen) dest, uLongf *destLen,
              const Bytef *__counted_by(sourceLen) source, uLong sourceLen,
              int level);
int uncompress(Bytef *__counted_by(*destLen) dest, uLongf *destLen,
               const Bytef *__counted_by(sourceLen) source, uLong sourceLen);
uLong adler32(uLong adler, const Bytef *_Nullable __counted_by(len) buf, uInt len);
uLong crc32(uLong crc, const Bytef *_Nullable __counted_by(len) buf, uInt len);
