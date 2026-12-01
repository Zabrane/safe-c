// stops: the row loop runs one past the last line (y <= height). Plain C
// reads a row past the end of the luma plane (frame.h:909: "one buffer will
// be allocated for each plane") and adds 64 bytes it does not own to the
// sum, with no error. Safe C stops at the read.
#include <libavutil/frame.h>
#include <stdio.h>

struct _View luma {
  const uint8_t *__counted_by(size) p;
  size_t size;
  int stride;
  int width;
  int height;
};

/* Same as thumbs.c: the plane is `height` lines of linesize[0] bytes. */
_Trusted static struct luma frame_luma(const AVFrame *f) {
  struct luma l = {NULL, 0, 0, 0, 0};
  if (f->format != AV_PIX_FMT_YUV420P || f->linesize[0] < f->width)
    return l;
  __unsafe {
    size_t n = (size_t)f->linesize[0] * (size_t)f->height;
    l.p = __unsafe_forge_bidi_indexable(const uint8_t *, f->data[0], n);
    l.size = n;
    l.stride = f->linesize[0];
    l.width = f->width;
    l.height = f->height;
  }
  return l;
}

static unsigned long long sum_rows(struct luma l) {
  unsigned long long sum = 0;
  for (int y = 0; y <= l.height; y++) // one row too many
    for (int x = 0; x < l.width; x++)
      sum += l.p[(size_t)y * (size_t)l.stride + (size_t)x];
  return sum;
}

/* av_frame_get_buffer has no contract (it needs the fields set first, and
   only once): this function promises both. */
static int frame_buffers(AVFrame *frame, int format, int w, int h) _Trusted {
  frame->format = format;
  frame->width = w;
  frame->height = h;
  return av_frame_get_buffer(frame, 0);
}

int main(void) {
  AVFrame *__single _Owned _Nullable frame = av_frame_alloc();
  if (!frame)
    return 1;
  int r = 1;
  if (frame_buffers(frame, AV_PIX_FMT_YUV420P, 64, 48) == 0) {
    struct luma l = frame_luma(frame);
    printf("sum %llu\n", sum_rows(l));
    r = 0;
  }
  av_frame_free(&frame);
  return r;
}
