// Writes the valid test images (test/images/) with libpng, libjpeg and giflib,
// and BMPs by hand, plus the PPM/PGM inputs that gen.sh hands to cjpeg.
// Not part of the gate: the images are checked in; gen.sh rebuilds them.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <png.h>
#include <jpeglib.h>
#include <gif_lib.h>

static const char *dir;
static unsigned rng = 12345;
static unsigned rnd(void) { rng = rng * 1103515245u + 12345u; return rng >> 16; }

// a picture with gradients, edges and some noise, so every codec has work to do
static int px(int x, int y, int c, int w, int h)
{
   int v = (x * 255 / (w > 1 ? w - 1 : 1)) * (c == 0) + (y * 255 / (h > 1 ? h - 1 : 1)) * (c == 1)
         + ((x ^ y) * 9) * (c == 2) + ((x + y) * 5) * (c == 3);
   if ((x / 4 + y / 4) % 3 == 0) v += 90;
   return (v + (rnd() % 24)) & 255;
}

static FILE *out(const char *name)
{
   char path[512];
   snprintf(path, sizeof path, "%s/%s", dir, name);
   FILE *f = fopen(path, "wb");
   if (!f) { perror(path); exit(1); }
   return f;
}

static int pal_n(int depth) { return 1 << depth; }

// color: 0 gray, 2 rgb, 3 palette, 4 gray+alpha, 6 rgba; trns: add tRNS
static void png(const char *name, int w, int h, int depth, int color, int interlace, int trns, int small_idat)
{
   FILE *f = out(name);
   png_structp p = png_create_write_struct(PNG_LIBPNG_VER_STRING, NULL, NULL, NULL);
   png_infop info = png_create_info_struct(p);
   if (setjmp(png_jmpbuf(p))) { fprintf(stderr, "libpng failed on %s\n", name); exit(1); }
   png_init_io(p, f);
   if (small_idat) png_set_compression_buffer_size(p, 64); // many IDAT chunks
   png_set_filter(p, 0, PNG_ALL_FILTERS);
   png_set_IHDR(p, info, w, h, depth, color, interlace ? PNG_INTERLACE_ADAM7 : PNG_INTERLACE_NONE,
                PNG_COMPRESSION_TYPE_DEFAULT, PNG_FILTER_TYPE_DEFAULT);
   int ch = color == 0 ? 1 : color == 2 ? 3 : color == 3 ? 1 : color == 4 ? 2 : 4;
   if (color == 3) {
      png_color pal[256];
      png_byte alpha[256];
      int n = pal_n(depth);
      for (int i = 0; i < n; ++i) {
         pal[i].red = rnd() & 255; pal[i].green = (i * 37) & 255; pal[i].blue = 255 - i;
         alpha[i] = (png_byte) (i * 255 / (n > 1 ? n - 1 : 1));
      }
      png_set_PLTE(p, info, pal, n);
      if (trns) png_set_tRNS(p, info, alpha, n > 2 ? n - 1 : n, NULL);
   } else if (trns) {
      png_color_16 tc;
      int max = (1 << depth) - 1;
      tc.gray = (png_uint_16) (max / 3);
      tc.red = (png_uint_16) (max / 3); tc.green = (png_uint_16) (max / 5); tc.blue = (png_uint_16) max;
      png_set_tRNS(p, info, NULL, 0, &tc);
   }
   png_write_info(p, info);
   int rowbytes = (w * ch * depth + 7) / 8;
   png_bytep *rows = calloc(h, sizeof(png_bytep));
   for (int y = 0; y < h; ++y) {
      rows[y] = calloc(rowbytes, 1);
      for (int x = 0; x < w; ++x)
         for (int c = 0; c < ch; ++c) {
            int v = px(x, y, c, w, h);
            int bit = (x * ch + c) * depth;
            if (depth == 16) {
               int v16 = v * 257 ^ (rnd() & 0xff);
               // make some pixels hit the tRNS color exactly
               if (trns && (x + y) % 5 == 0) v16 = c == 0 ? 65535 / 3 : c == 1 ? (color == 0 ? 65535 / 3 : 65535 / 5) : 65535;
               rows[y][bit / 8] = (png_byte) (v16 >> 8);
               rows[y][bit / 8 + 1] = (png_byte) v16;
            } else {
               int max = (1 << depth) - 1;
               int s = color == 3 ? (v % pal_n(depth)) : (v * max / 255);
               if (trns && color != 3 && (x + y) % 5 == 0) s = c == 0 ? max / 3 : c == 1 ? (color == 0 ? max / 3 : max / 5) : max;
               rows[y][bit / 8] |= (png_byte) (s << (8 - depth - bit % 8));
            }
         }
   }
   png_write_image(p, rows);
   png_write_end(p, info);
   png_destroy_write_struct(&p, &info);
   for (int y = 0; y < h; ++y) free(rows[y]);
   free(rows);
   fclose(f);
}

// PPM (P6) or PGM (P5) for cjpeg
static void pnm(const char *name, int w, int h, int ch)
{
   FILE *f = out(name);
   fprintf(f, "P%d\n%d %d\n255\n", ch == 1 ? 5 : 6, w, h);
   for (int y = 0; y < h; ++y)
      for (int x = 0; x < w; ++x)
         for (int c = 0; c < ch; ++c) fputc(px(x, y, c, w, h), f);
   fclose(f);
}

// CMYK or YCCK JPEG (cjpeg cannot write these), with Adobe's APP14 marker
static void jpeg_cmyk(const char *name, int w, int h, int ycck, int progressive)
{
   FILE *f = out(name);
   struct jpeg_compress_struct ci;
   struct jpeg_error_mgr err;
   ci.err = jpeg_std_error(&err);
   jpeg_create_compress(&ci);
   jpeg_stdio_dest(&ci, f);
   ci.image_width = w; ci.image_height = h; ci.input_components = 4; ci.in_color_space = JCS_CMYK;
   jpeg_set_defaults(&ci);
   jpeg_set_colorspace(&ci, ycck ? JCS_YCCK : JCS_CMYK);
   jpeg_set_quality(&ci, 85, TRUE);
   if (progressive) jpeg_simple_progression(&ci);
   jpeg_start_compress(&ci, TRUE);
   unsigned char *row = malloc(w * 4);
   for (int y = 0; y < h; ++y) {
      for (int x = 0; x < w; ++x)
         for (int c = 0; c < 4; ++c) row[x * 4 + c] = (unsigned char) px(x, y, c, w, h);
      JSAMPROW r = row;
      jpeg_write_scanlines(&ci, &r, 1);
   }
   jpeg_finish_compress(&ci);
   jpeg_destroy_compress(&ci);
   free(row);
   fclose(f);
}

static void le16(FILE *f, int v) { fputc(v & 255, f); fputc((v >> 8) & 255, f); }
static void le32(FILE *f, unsigned v) { le16(f, v & 0xffff); le16(f, v >> 16); }

// hsz: 12 (OS/2), 40, 56, 108, 124; compress: 0 BI_RGB, 3 BI_BITFIELDS
static void bmp(const char *name, int w, int h, int bpp, int hsz, int compress, int topdown, int alpha)
{
   FILE *f = out(name);
   int pal = bpp <= 8 ? (1 << bpp) : 0;
   int pal_entry = hsz == 12 ? 3 : 4;
   int masks = (hsz == 40 && compress == 3) ? 12 : 0;
   int stride = ((w * bpp + 31) / 32) * 4;
   int off = 14 + hsz + masks + pal * pal_entry;
   fputc('B', f); fputc('M', f);
   le32(f, off + stride * h); le16(f, 0); le16(f, 0); le32(f, off);
   le32(f, hsz);
   unsigned mr = 0, mg = 0, mb = 0, ma = 0;
   if (bpp == 16) { mr = compress == 3 ? 0xf800 : 0x7c00; mg = compress == 3 ? 0x07e0 : 0x03e0; mb = 0x001f; }
   if (bpp == 32) { mr = 0x00ff0000; mg = 0x0000ff00; mb = 0x000000ff; ma = alpha ? 0xff000000 : 0; }
   if (bpp == 32 && compress == 3 && !alpha) { mr = 0x0000ff00; mg = 0x00ff0000; mb = 0xff000000; } // unusual order
   if (hsz == 12) {
      le16(f, w); le16(f, h); le16(f, 1); le16(f, bpp);
   } else {
      le32(f, w); le32(f, topdown ? (unsigned) -h : (unsigned) h); le16(f, 1); le16(f, bpp);
      le32(f, compress); le32(f, stride * h); le32(f, 2835); le32(f, 2835); le32(f, pal); le32(f, 0);
      if (masks) { le32(f, mr); le32(f, mg); le32(f, mb); }
      if (hsz >= 56) { le32(f, mr); le32(f, mg); le32(f, mb); le32(f, ma); }
      if (hsz >= 108) { le32(f, 0x73524742); for (int i = 0; i < 12; ++i) le32(f, 0); }
      if (hsz == 124) { le32(f, 4); le32(f, 0); le32(f, 0); le32(f, 0); }
   }
   for (int i = 0; i < pal; ++i) {
      fputc((i * 53) & 255, f); fputc((i * 29) & 255, f); fputc(255 - i * (256 / pal), f);
      if (pal_entry == 4) fputc(0, f);
   }
   unsigned char *row = calloc(stride, 1);
   for (int y = 0; y < h; ++y) {
      memset(row, 0, stride);
      for (int x = 0; x < w; ++x) {
         int r = px(x, y, 0, w, h), g = px(x, y, 1, w, h), b = px(x, y, 2, w, h), a = px(x, y, 3, w, h);
         if (bpp <= 8) {
            int idx = (r + g) % pal;
            int bit = x * bpp;
            row[bit / 8] |= (unsigned char) (idx << (8 - bpp - bit % 8));
         } else if (bpp == 16) {
            unsigned v = compress == 3 ? ((r >> 3) << 11) | ((g >> 2) << 5) | (b >> 3)
                                       : ((r >> 3) << 10) | ((g >> 3) << 5) | (b >> 3);
            row[x * 2] = v & 255; row[x * 2 + 1] = v >> 8;
         } else if (bpp == 24) {
            row[x * 3] = b; row[x * 3 + 1] = g; row[x * 3 + 2] = r;
         } else {
            unsigned v;
            if (compress == 3 && !alpha) v = (unsigned) g << 8 | (unsigned) r << 16 | (unsigned) b << 24;
            else v = (unsigned) r << 16 | (unsigned) g << 8 | (unsigned) b | (alpha ? (unsigned) a << 24 : 0);
            row[x * 4] = v & 255; row[x * 4 + 1] = (v >> 8) & 255; row[x * 4 + 2] = (v >> 16) & 255; row[x * 4 + 3] = v >> 24;
         }
      }
      fwrite(row, 1, stride, f);
   }
   free(row);
   fclose(f);
}

typedef struct { int x, y, w, h, dispose, transparent, interlace, local, delay; } gif_frame;

static void gif(const char *name, int W, int H, int bpc, int global, int bg, int nframes, const gif_frame *fr)
{
   char path[512];
   int err;
   snprintf(path, sizeof path, "%s/%s", dir, name);
   GifFileType *g = EGifOpenFileName(path, 0, &err);
   if (!g) { fprintf(stderr, "giflib open %s: %d\n", name, err); exit(1); }
   int n = 1 << bpc;
   GifColorType cols[256];
   for (int i = 0; i < n; ++i) { cols[i].Red = (i * 71) & 255; cols[i].Green = (i * 13) & 255; cols[i].Blue = 255 - (i * 255 / n); }
   ColorMapObject *gmap = global ? GifMakeMapObject(n, cols) : NULL;
   EGifSetGifVersion(g, 1);
   EGifPutScreenDesc(g, W, H, bpc, bg, gmap);
   for (int k = 0; k < nframes; ++k) {
      const gif_frame *f = &fr[k];
      GraphicsControlBlock gcb = { f->dispose, 0, f->delay, f->transparent };
      GifByteType ext[4];
      int len = EGifGCBToExtension(&gcb, ext);
      EGifPutExtension(g, GRAPHICS_EXT_FUNC_CODE, len, ext);
      ColorMapObject *lmap = NULL;
      if (f->local) {
         GifColorType lc[256];
         for (int i = 0; i < n; ++i) { lc[i].Red = 255 - (i * 7 & 255); lc[i].Green = (i * 101) & 255; lc[i].Blue = (i * 3 + k * 40) & 255; }
         lmap = GifMakeMapObject(n, lc);
      }
      EGifPutImageDesc(g, f->x, f->y, f->w, f->h, f->interlace, lmap);
      GifPixelType *line = malloc(f->w);
      // giflib takes the lines in the order they are stored: interlaced order when interlacing
      static const int start[4] = { 0, 4, 2, 1 }, step[4] = { 8, 8, 4, 2 };
      for (int pass = 0; pass < (f->interlace ? 4 : 1); ++pass)
         for (int y = f->interlace ? start[pass] : 0; y < f->h; y += f->interlace ? step[pass] : 1) {
            for (int x = 0; x < f->w; ++x) line[x] = (GifPixelType) ((px(x + k, y, 0, f->w, f->h) / 7 + (y > f->h / 2 ? k : 0)) % n);
            EGifPutLine(g, line, f->w);
         }
      free(line);
      if (lmap) GifFreeMapObject(lmap);
   }
   if (gmap) GifFreeMapObject(gmap);
   EGifCloseFile(g, &err);
}

int main(int argc, char **argv)
{
   if (argc != 2) { fprintf(stderr, "gen DIR\n"); return 2; }
   dir = argv[1];

   // PNG: every color type and bit depth, interlaced and not, tRNS, palettes
   static const struct { int color, depth; } pngs[] = {
      {0,1},{0,2},{0,4},{0,8},{0,16},{2,8},{2,16},{3,1},{3,2},{3,4},{3,8},{4,8},{4,16},{6,8},{6,16},
   };
   for (unsigned i = 0; i < sizeof pngs / sizeof pngs[0]; ++i)
      for (int il = 0; il < 2; ++il) {
         char name[64];
         int c = pngs[i].color, d = pngs[i].depth;
         snprintf(name, sizeof name, "png-c%d-d%d%s.png", c, d, il ? "-i" : "");
         png(name, 37 + i, 23 + il * 4, d, c, il, 0, 0);
         if (c == 0 || c == 2 || c == 3) {
            snprintf(name, sizeof name, "png-c%d-d%d%s-trns.png", c, d, il ? "-i" : "");
            png(name, 29, 31, d, c, il, 1, 0);
         }
      }
   png("png-1x1.png", 1, 1, 8, 6, 0, 0, 0);
   png("png-1x1-i.png", 1, 1, 8, 2, 1, 0, 0);
   png("png-3x2-i.png", 3, 2, 16, 6, 1, 0, 0);
   png("png-tall.png", 2, 300, 8, 0, 0, 0, 0);
   png("png-wide-gray1.png", 301, 3, 1, 0, 1, 0, 0);
   png("png-big-rgb.png", 160, 100, 8, 2, 0, 0, 0);
   png("png-many-idat.png", 64, 64, 8, 6, 0, 0, 1);

   // JPEG inputs for cjpeg (gen.sh), and CMYK/YCCK here
   pnm("in-rgb.ppm", 61, 45, 3);
   pnm("in-rgb-big.ppm", 320, 240, 3);
   pnm("in-gray.pgm", 50, 33, 1);
   pnm("in-1x1.ppm", 1, 1, 3);
   pnm("in-odd.ppm", 17, 9, 3);
   jpeg_cmyk("jpg-cmyk.jpg", 41, 27, 0, 0);
   jpeg_cmyk("jpg-ycck.jpg", 41, 27, 1, 0);
   jpeg_cmyk("jpg-ycck-prog.jpg", 33, 19, 1, 1);

   // BMP: every bit depth, header version and orientation stb_image reads
   bmp("bmp-1.bmp", 37, 21, 1, 40, 0, 0, 0);
   bmp("bmp-4.bmp", 37, 21, 4, 40, 0, 0, 0);
   bmp("bmp-8.bmp", 37, 21, 8, 40, 0, 0, 0);
   bmp("bmp-8-topdown.bmp", 30, 11, 8, 40, 0, 1, 0);
   bmp("bmp-16-555.bmp", 33, 17, 16, 40, 0, 0, 0);
   bmp("bmp-16-565.bmp", 33, 17, 16, 40, 3, 0, 0);
   bmp("bmp-24.bmp", 35, 19, 24, 40, 0, 0, 0);
   bmp("bmp-24-topdown.bmp", 35, 19, 24, 40, 0, 1, 0);
   bmp("bmp-32.bmp", 31, 15, 32, 40, 0, 0, 0);
   bmp("bmp-32-bitfields.bmp", 31, 15, 32, 40, 3, 0, 0);
   bmp("bmp-32-v3-alpha.bmp", 31, 15, 32, 56, 3, 0, 1);
   bmp("bmp-32-v4-alpha.bmp", 31, 15, 32, 108, 3, 0, 1);
   bmp("bmp-32-v5-alpha.bmp", 31, 15, 32, 124, 3, 1, 1);
   bmp("bmp-24-v5.bmp", 20, 13, 24, 124, 0, 0, 0);
   bmp("bmp-os2-24.bmp", 21, 9, 24, 12, 0, 0, 0);
   bmp("bmp-os2-8.bmp", 21, 9, 8, 12, 0, 0, 0);
   bmp("bmp-os2-1.bmp", 21, 9, 1, 12, 0, 0, 0);

   // GIF: global and local palettes, transparency, interlacing, and
   // animations with each disposal mode and frames smaller than the canvas
   gif_frame one = { 0, 0, 43, 29, 0, -1, 0, 0, 0 };
   gif("gif-static.gif", 43, 29, 8, 1, 0, 1, &one);
   gif_frame il = { 0, 0, 40, 37, 0, -1, 1, 0, 0 };
   gif("gif-interlaced.gif", 40, 37, 4, 1, 0, 1, &il);
   gif_frame tr = { 0, 0, 30, 20, 0, 3, 0, 0, 0 };
   gif("gif-transparent.gif", 30, 20, 3, 1, 1, 1, &tr);
   gif_frame loc = { 0, 0, 25, 25, 0, -1, 0, 1, 0 };
   gif("gif-local-palette.gif", 25, 25, 5, 0, 0, 1, &loc);
   gif_frame bits1 = { 0, 0, 33, 7, 0, -1, 0, 0, 0 };
   gif("gif-1bit.gif", 33, 7, 1, 1, 0, 1, &bits1);
   gif_frame anim[] = {
      { 0, 0, 48, 32, 1, -1, 0, 0, 10 },
      { 5, 4, 20, 12, 2, 2, 0, 0, 20 },   // restore to background after
      { 10, 8, 30, 20, 3, -1, 1, 1, 30 }, // restore to previous after
      { 0, 0, 16, 16, 0, 5, 0, 0, 40 },
      { 30, 20, 18, 12, 3, -1, 0, 0, 50 },
      { 2, 2, 40, 28, 1, 1, 0, 1, 60 },
   };
   gif("gif-anim.gif", 48, 32, 6, 1, 3, 6, anim);
   gif_frame anim2[] = {
      { 0, 0, 20, 20, 3, -1, 0, 0, 5 },   // restore to previous with nothing before: background
      { 4, 4, 8, 8, 2, 0, 0, 0, 5 },
      { 0, 0, 20, 20, 0, 7, 1, 0, 5 },
   };
   gif("gif-anim-dispose.gif", 20, 20, 3, 1, 2, 3, anim2);
   return 0;
}
