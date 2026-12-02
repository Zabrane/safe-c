// Mistake: frees an AVFrame with free() instead of av_frame_free, which
// skips unreferencing its buffers.
#include <libavutil/frame.h>
#include <stdlib.h>

int main(void) {
  AVFrame *__single _Owned _Nullable frame = av_frame_alloc();
  if (!frame)
    return 1;
  free(frame);
  return 0;
}
