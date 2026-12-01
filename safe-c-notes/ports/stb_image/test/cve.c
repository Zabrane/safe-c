// Runs one CVE reproducer through whichever stb_image it is linked with (the
// port, the pristine copy, an older release, or a copy with a fix taken out),
// the way the CVE's report calls it:
//   cve load FILE REQ [flip]          stbi_load_from_memory
//   cve gif FILE REQ DELAYS [flip]    stbi_load_gif_from_memory (DELAYS 0 or 1)
// Prints the outcome; a memory error is for ASan or Safe C to report.
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "../stb_image.h"

int main(int argc, char **argv)
{
   FILE *f;
   long n;
   unsigned char *b, *p;
   int x = 0, y = 0, z = 0, c = 0, req;
   if (argc < 4) { fprintf(stderr, "usage: see cve.c\n"); return 2; }
   f = fopen(argv[2], "rb");
   if (!f) { perror(argv[2]); return 2; }
   fseek(f, 0, SEEK_END); n = ftell(f); fseek(f, 0, SEEK_SET);
   b = malloc(n);
   if (fread(b, 1, n, f) != (size_t) n) return 2;
   fclose(f);
   req = atoi(argv[3]);
   if (strcmp(argv[1], "gif") == 0) {
      int *delays = NULL, want = argc > 4 && atoi(argv[4]);
      if (argc > 5) stbi_set_flip_vertically_on_load(1);
      p = stbi_load_gif_from_memory(b, (int) n, want ? &delays : NULL, &x, &y, &z, &c, req);
      if (want) free(delays);
   } else {
      if (argc > 4) stbi_set_flip_vertically_on_load(1);
      p = stbi_load_from_memory(b, (int) n, &x, &y, &c, req);
   }
   if (p) printf("decoded %dx%d (%d layers), %d channels\n", x, y, z, c);
   else printf("rejected: %s\n", stbi_failure_reason());
   stbi_image_free(p);
   free(b);
   return 0;
}
