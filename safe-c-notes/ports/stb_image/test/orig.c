// The pristine stb_image (orig/), built the same way as the port (memory
// only, PNG, JPEG, BMP, GIF, no SIMD unless ORIG_SIMD) and behind orig_*
// names, so one program can hold both.
#define STB_IMAGE_IMPLEMENTATION
#define STB_IMAGE_STATIC
#define STBI_ONLY_PNG
#define STBI_ONLY_JPEG
#define STBI_ONLY_BMP
#define STBI_ONLY_GIF
#define STBI_NO_STDIO
#ifndef ORIG_SIMD
#define STBI_NO_SIMD
#endif
#define STBI_NO_LINEAR
#define STBI_NO_HDR
#include "../orig/stb_image.h"

unsigned char *orig_load(const unsigned char *b, int len, int *x, int *y, int *comp, int req)
{ return stbi_load_from_memory(b, len, x, y, comp, req); }
unsigned short *orig_load16(const unsigned char *b, int len, int *x, int *y, int *comp, int req)
{ return stbi_load_16_from_memory(b, len, x, y, comp, req); }
unsigned char *orig_load_gif(const unsigned char *b, int len, int **delays, int *x, int *y, int *z, int *comp, int req)
{ return stbi_load_gif_from_memory(b, len, delays, x, y, z, comp, req); }
int orig_info(const unsigned char *b, int len, int *x, int *y, int *comp) { return stbi_info_from_memory(b, len, x, y, comp); }
int orig_is16(const unsigned char *b, int len) { return stbi_is_16_bit_from_memory(b, len); }
const char *orig_reason(void) { return stbi_failure_reason(); }
void orig_free(void *p) { stbi_image_free(p); }
void orig_flip(int on) { stbi_set_flip_vertically_on_load(on); }
