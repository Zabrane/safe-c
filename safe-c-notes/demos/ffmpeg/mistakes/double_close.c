// Mistake: keeps a second pointer to the demuxer and closes both.
#include <libavformat/avformat.h>

int main(int argc, char **argv) {
  if (argc < 2)
    return 2;
  AVFormatContext *__single _Owned _Nullable ic = NULL;
  int opened = avformat_open_input(&ic, argv[1], NULL, NULL);
  if (!ic)
    return 1;
  if (opened < 0) {
    avformat_close_input(&ic);
    return 1;
  }
  AVFormatContext *__single _Owned _Nullable probe = ic;
  avformat_close_input(&probe);
  avformat_close_input(&ic);
  return 0;
}
