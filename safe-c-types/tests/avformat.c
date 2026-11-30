// Opens a file that does not exist: avformat_open_input fails and leaves the
// owner null, as avformat.h says; closing it then is a no-op. Then makes a
// frame's buffers and reads its luma plane size through FFmpeg's own fields.
#include <libavformat/avformat.h>
#include <stdio.h>

int main(void) {
  AVFormatContext *__single _Owned _Nullable ic = NULL;
  int r = avformat_open_input(&ic, "/nonexistent/safe-c-test.mp4", NULL, NULL);
  int bad = r >= 0 || ic != NULL;
  avformat_close_input(&ic);

  AVFrame *__single _Owned _Nullable frame = av_frame_alloc();
  if (!frame)
    return 1;
  frame->format = AV_PIX_FMT_YUV420P;
  frame->width = 64;
  frame->height = 48;
  if (av_frame_get_buffer(frame, 0) != 0 || frame->linesize[0] < 64)
    bad = 1;
  av_frame_unref(frame);
  av_frame_free(&frame);
  printf("avformat: %s\n", bad ? "wrong" : "ok");
  return bad;
}
