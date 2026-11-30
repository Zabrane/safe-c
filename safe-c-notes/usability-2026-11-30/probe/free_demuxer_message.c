// Confusing message, Safe C 2026-11-30: free() on an AVFormatContext made by
// avformat_open_input's owner out parameter is rejected (good), but the error
// names fclose: "the library made this and only its own function closes it, as
// 'fclose' does". For av_frame_alloc's result (malloc attribute) it names the
// right function: "this was made by 'av_frame_alloc', so 'av_frame_free' must
// free it". An owner out parameter has no malloc(dealloc) attribute to name.
// Build: clang -fsafe-c -I <ffmpeg-demo>/safe-c-types -isystem /opt/homebrew/include -fsyntax-only free_demuxer_message.c
#include <libavformat/avformat.h>
#include <stdlib.h>
int main(int argc, char **argv) {
  if (argc < 2)
    return 2;
  AVFormatContext *__single _Owned _Nullable ic = NULL;
  int opened = avformat_open_input(&ic, argv[1], NULL, NULL);
  if (!ic)
    return 1;
  (void)opened;
  free(ic);
  return 0;
}
