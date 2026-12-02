// Decodes images with the port (stbi_*) and the pristine stb_image (orig_*,
// test/orig.c) and checks they agree: the result, the sizes, every pixel and
// delay, and the failure reason. Plain C; the port is linked in as built.
//
//   diff check FILE...           every API on each file (and flipped)
//   diff fuzz SEED N START DIR   cases START..N-1: each file of DIR, mutated
//                                (bytes changed, cut short, or both)
//   diff dump SEED I DIR OUT     write case I to OUT
//   diff one SIDE FILE           run SIDE (port or orig) alone on FILE (for ASan)
//   diff bench FILE...           decode time of each side, valid images
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <dirent.h>
#include <time.h>
#include "../stb_image.h"

unsigned char *orig_load(const unsigned char *b, int len, int *x, int *y, int *comp, int req);
unsigned short *orig_load16(const unsigned char *b, int len, int *x, int *y, int *comp, int req);
unsigned char *orig_load_gif(const unsigned char *b, int len, int **delays, int *x, int *y, int *z, int *comp, int req);
int orig_info(const unsigned char *b, int len, int *x, int *y, int *comp);
int orig_is16(const unsigned char *b, int len);
const char *orig_reason(void);
void orig_free(void *p);
void orig_flip(int on);

static const char *what; // the case, for messages
static long compared;    // pixel bytes compared

static void fail(const char *fmt, const char *api, int req, long a, long b)
{
   fprintf(stderr, "MISMATCH %s: %s req=%d: ", what, api, req);
   fprintf(stderr, fmt, a, b);
   fprintf(stderr, "\n");
   exit(1);
}

static void same_reason(const char *api, int req)
{
   const char *a = stbi_failure_reason(), *b = orig_reason();
   if ((a == NULL) != (b == NULL) || (a && strcmp(a, b) != 0)) {
      fprintf(stderr, "MISMATCH %s: %s req=%d: reason '%s' vs '%s'\n", what, api, req, a ? a : "(null)", b ? b : "(null)");
      exit(1);
   }
}

static int side_port = 1, side_orig = 1; // which sides run (for 'one')

static void load8(const unsigned char *buf, int len, int req)
{
   int x1 = -7, y1 = -7, c1 = -7, x2 = -7, y2 = -7, c2 = -7;
   unsigned char *p = side_port ? stbi_load_from_memory(buf, len, &x1, &y1, &c1, req) : NULL;
   unsigned char *q = side_orig ? orig_load(buf, len, &x2, &y2, &c2, req) : NULL;
   if (side_port && side_orig) {
      if ((p == NULL) != (q == NULL)) fail("result %ld vs %ld", "load", req, p != NULL, q != NULL);
      if (x1 != x2 || y1 != y2) fail("width %ld vs %ld (or height)", "load", req, x1, x2);
      if (c1 != c2) fail("comp %ld vs %ld", "load", req, c1, c2);
      if (p) {
         long n = (long) x1 * y1 * (req ? req : c1);
         if (memcmp(p, q, n) != 0) fail("pixels differ (%ld bytes, %ld)", "load", req, n, 0);
         compared += n;
      } else
         same_reason("load", req);
   }
   stbi_image_free(p);
   orig_free(q);
}

static void load16(const unsigned char *buf, int len, int req)
{
   int x1 = -7, y1 = -7, c1 = -7, x2 = -7, y2 = -7, c2 = -7;
   unsigned short *p = side_port ? stbi_load_16_from_memory(buf, len, &x1, &y1, &c1, req) : NULL;
   unsigned short *q = side_orig ? orig_load16(buf, len, &x2, &y2, &c2, req) : NULL;
   if (side_port && side_orig) {
      if ((p == NULL) != (q == NULL)) fail("result %ld vs %ld", "load16", req, p != NULL, q != NULL);
      if (x1 != x2 || y1 != y2) fail("width %ld vs %ld (or height)", "load16", req, x1, x2);
      if (c1 != c2) fail("comp %ld vs %ld", "load16", req, c1, c2);
      if (p) {
         long n = (long) x1 * y1 * (req ? req : c1) * 2;
         if (memcmp(p, q, n) != 0) fail("pixels differ (%ld bytes, %ld)", "load16", req, n, 0);
         compared += n;
      } else
         same_reason("load16", req);
   }
   stbi_image_free(p);
   orig_free(q);
}

static void load_gif(const unsigned char *buf, int len, int req, int want_delays)
{
   int x1 = -7, y1 = -7, z1 = -7, c1 = -7, x2 = -7, y2 = -7, z2 = -7, c2 = -7;
   int *d1 = (int *) 1, *d2 = (int *) 1; // stb_image sets them; a stale value must not survive
   unsigned char *p = side_port ? stbi_load_gif_from_memory(buf, len, want_delays ? &d1 : NULL, &x1, &y1, &z1, &c1, req) : NULL;
   unsigned char *q = side_orig ? orig_load_gif(buf, len, want_delays ? &d2 : NULL, &x2, &y2, &z2, &c2, req) : NULL;
   if (side_port && side_orig) {
      if ((p == NULL) != (q == NULL)) fail("result %ld vs %ld", "load_gif", req, p != NULL, q != NULL);
      if (x1 != x2 || y1 != y2 || z1 != z2) fail("size %ld vs %ld (width, height or layers)", "load_gif", req, (long) x1 * 1000000 + y1 * 1000 + z1, (long) x2 * 1000000 + y2 * 1000 + z2);
      if (c1 != c2) fail("comp %ld vs %ld", "load_gif", req, c1, c2);
      if (want_delays && ((d1 == NULL) != (d2 == NULL))) fail("delays %ld vs %ld", "load_gif", req, d1 != NULL, d2 != NULL);
      if (p) {
         long n = (long) x1 * y1 * z1 * (req ? req : 4);
         if (memcmp(p, q, n) != 0) fail("pixels differ (%ld bytes, %ld)", "load_gif", req, n, 0);
         if (want_delays && d1 && memcmp(d1, d2, z1 * sizeof(int)) != 0) fail("delays differ (%ld layers, %ld)", "load_gif", req, z1, 0);
         compared += n;
      } else
         same_reason("load_gif", req);
   }
   if (want_delays && d1 != (int *) 1) stbi_image_free(d1);
   if (want_delays && d2 != (int *) 1) orig_free(d2);
   stbi_image_free(p);
   orig_free(q);
}

static void info(const unsigned char *buf, int len)
{
   int x1 = -7, y1 = -7, c1 = -7, x2 = -7, y2 = -7, c2 = -7;
   int r1 = side_port ? stbi_info_from_memory(buf, len, &x1, &y1, &c1) : 0;
   int r2 = side_orig ? orig_info(buf, len, &x2, &y2, &c2) : 0;
   int s1 = side_port ? stbi_is_16_bit_from_memory(buf, len) : 0;
   int s2 = side_orig ? orig_is16(buf, len) : 0;
   if (side_port && side_orig) {
      if (r1 != r2 || x1 != x2 || y1 != y2 || c1 != c2) fail("info %ld vs %ld", "info", 0, r1 * 1000 + c1, r2 * 1000 + c2);
      if (s1 != s2) fail("is_16_bit %ld vs %ld", "is_16_bit", 0, s1, s2);
   }
}

// every API on one buffer; 'full' also tries every requested channel count
static void all(const unsigned char *buf, int len, int full)
{
   int req;
   info(buf, len);
   for (req = 0; req <= 4; ++req)
      if (full || req == 0 || req == 3) load8(buf, len, req);
   for (req = 0; req <= 4; ++req)
      if (full || req == 0 || req == 4) load16(buf, len, req);
   load_gif(buf, len, 0, 1);
   if (full) {
      load_gif(buf, len, 3, 1);
      load_gif(buf, len, 2, 0);
   }
}

static unsigned char *read_file(const char *path, int *len)
{
   FILE *f = fopen(path, "rb");
   long n;
   unsigned char *b;
   if (!f) { perror(path); exit(2); }
   fseek(f, 0, SEEK_END); n = ftell(f); fseek(f, 0, SEEK_SET);
   b = malloc(n ? n : 1);
   if (fread(b, 1, n, f) != (size_t) n) { perror(path); exit(2); }
   fclose(f);
   *len = (int) n;
   return b;
}

static int nfiles;
static char *files[512];
static unsigned char *data[512];
static int lens[512];

static int by_name(const void *a, const void *b) { return strcmp(*(char *const *) a, *(char *const *) b); }

static void load_dir(const char *dir)
{
   DIR *d = opendir(dir);
   struct dirent *e;
   int i;
   if (!d) { perror(dir); exit(2); }
   while ((e = readdir(d)) != NULL && nfiles < 512) {
      char path[1024];
      if (e->d_name[0] == '.') continue;
      snprintf(path, sizeof path, "%s/%s", dir, e->d_name);
      files[nfiles++] = strdup(path);
   }
   closedir(d);
   qsort(files, nfiles, sizeof files[0], by_name); // the same cases on every machine
   for (i = 0; i < nfiles; ++i) data[i] = read_file(files[i], &lens[i]);
}

// a deterministic mutation of file i % nfiles for case i
static unsigned st;
static unsigned rnd(void) { st ^= st << 13; st ^= st >> 17; st ^= st << 5; return st; }

static unsigned char *mutate(unsigned seed, int i, int *len)
{
   int f = i % nfiles, n = lens[f], kind, k, flips;
   unsigned char *b = malloc(n ? n : 1);
   st = seed * 2654435761u ^ (unsigned) i * 40503u ^ 0x9e3779b9u;
   if (!st) st = 1;
   rnd(); rnd();
   memcpy(b, data[f], n);
   kind = rnd() % 3;
   if (kind != 1) { // change bytes: a few, anywhere, most often past the header
      flips = 1 + rnd() % 8;
      for (k = 0; k < flips && n; ++k) {
         int at = (int) (rnd() % n);
         switch (rnd() % 4) {
         case 0: b[at] ^= (unsigned char) (1 << (rnd() % 8)); break;
         case 1: b[at] = (unsigned char) rnd(); break;
         case 2: b[at] = (rnd() & 1) ? 0xff : 0x00; break;
         default: b[at] += (unsigned char) (rnd() % 5) - 2; break;
         }
      }
   }
   if (kind != 0 && n > 1) // cut short
      n = 1 + (int) (rnd() % (n - 1));
   *len = n;
   return b;
}

static double now(void)
{
   struct timespec t;
   clock_gettime(CLOCK_MONOTONIC, &t);
   return t.tv_sec + t.tv_nsec * 1e-9;
}

int main(int argc, char **argv)
{
   int i;
   char name[1100];
   if (argc >= 3 && strcmp(argv[1], "check") == 0) {
      for (i = 2; i < argc; ++i) {
         int len;
         unsigned char *b = read_file(argv[i], &len);
         what = argv[i];
         all(b, len, 1);
         stbi_set_flip_vertically_on_load(1); orig_flip(1);
         all(b, len, 0);
         stbi_set_flip_vertically_on_load(0); orig_flip(0);
         free(b);
      }
      printf("%d images, every API and channel count, flipped too: identical (%ld pixel bytes)\n", argc - 2, compared);
      return 0;
   }
   if (argc == 6 && strcmp(argv[1], "fuzz") == 0) {
      unsigned seed = (unsigned) atoi(argv[2]);
      int n = atoi(argv[3]), start = atoi(argv[4]);
      load_dir(argv[5]);
      for (i = start; i < n; ++i) {
         int len;
         unsigned char *b = mutate(seed, i, &len);
         snprintf(name, sizeof name, "case %d (%s, %d bytes)", i, files[i % nfiles], len);
         what = name;
         fprintf(stderr, "case %d\n", i); // the last one printed is the one that stopped
         all(b, len, 0);
         free(b);
      }
      printf("%d cases from case %d: identical\n", n - start, start);
      return 0;
   }
   if (argc == 6 && strcmp(argv[1], "dump") == 0) {
      int len;
      unsigned char *b;
      FILE *f;
      load_dir(argv[4]);
      b = mutate((unsigned) atoi(argv[2]), atoi(argv[3]), &len);
      f = fopen(argv[5], "wb");
      if (!f || fwrite(b, 1, len, f) != (size_t) len) { perror(argv[5]); return 2; }
      fclose(f);
      return 0;
   }
   if (argc == 4 && strcmp(argv[1], "one") == 0) {
      int len;
      unsigned char *b = read_file(argv[3], &len);
      side_port = strcmp(argv[2], "port") == 0;
      side_orig = !side_port;
      what = argv[3];
      all(b, len, 0);
      return 0;
   }
   if (argc >= 3 && strcmp(argv[1], "bench") == 0) {
      double tp = 0, to = 0;
      int round;
      for (round = 0; round < 7; ++round) { // best of 7, both sides
         double bp = 0, bo = 0;
         for (i = 2; i < argc; ++i) {
            int len, x, y, c, rep;
            unsigned char *b = read_file(argv[i], &len), *p;
            double t0 = now();
            for (rep = 0; rep < 20; ++rep) { p = stbi_load_from_memory(b, len, &x, &y, &c, 0); stbi_image_free(p); }
            bp += now() - t0;
            t0 = now();
            for (rep = 0; rep < 20; ++rep) { p = orig_load(b, len, &x, &y, &c, 0); orig_free(p); }
            bo += now() - t0;
            free(b);
         }
         if (round == 0 || bp < tp) tp = bp;
         if (round == 0 || bo < to) to = bo;
      }
      printf("port %.1f ms, original %.1f ms: %.2fx the original's speed\n", tp * 1000, to * 1000, to / tp);
      return 0;
   }
   fprintf(stderr, "usage: see the top of diff.c\n");
   return 2;
}
