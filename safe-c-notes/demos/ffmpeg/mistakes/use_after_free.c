// Mistake: reads the frame's width after av_frame_free.
#include <libavutil/frame.h>
#include <stdio.h>

int main(void) {
  AVFrame *__single _Owned _Nullable frame = av_frame_alloc();
  if (!frame)
    return 1;
  frame->width = 320;
  av_frame_free(&frame);
  printf("width %d\n", frame->width);
  return 0;
}
