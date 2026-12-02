// Mistake: an early return forgets av_frame_free, so every call leaks a frame.
#include <libavutil/frame.h>
#include <stdio.h>

static int frame_is_wide(int w, int h) {
  AVFrame *__single _Owned _Nullable frame = av_frame_alloc();
  if (!frame)
    return -1;
  frame->width = w;
  frame->height = h;
  if (frame->width > frame->height)
    return 1; // leaks frame
  av_frame_free(&frame);
  return 0;
}

int main(void) { return frame_is_wide(320, 240) == 1 ? 0 : 1; }
