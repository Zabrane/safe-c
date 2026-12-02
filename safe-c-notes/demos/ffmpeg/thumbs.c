// thumbs: decodes a video with FFmpeg, prints each frame's average luma as a
// bar, and writes every Nth frame as an 80x60 grayscale PGM thumbnail.
//   thumbs VIDEO N [OUTDIR]
#include <libavcodec/avcodec.h>
#include <libavformat/avformat.h>
#include <libavutil/frame.h>
#include <stdio.h>
#include <stdlib.h>

enum { THUMB_W = 80, THUMB_H = 60, BAR = 40 };

/* The luma plane of a decoded frame: `height` rows of `stride` bytes, of
   which the first `width` are pixels. Every read through p is bounds
   checked against size. */
struct _View luma {
  const uint8_t *__counted_by(size) p;
  size_t size;
  int stride;
  int width;
  int height;
};

/* The one place a plane's size is believed. AVFrame says nothing a type can
   check about how far data[0] reaches; FFmpeg's frame.h does, in words
   (linesize: "the size in bytes of each picture line"), and for the 8-bit
   planar formats accepted here the luma plane is `height` such lines. A
   negative linesize (a flipped image, frame.h "data[] pointers can point to
   the end of image data") is refused rather than described. */
__unsafe static struct luma frame_luma(const AVFrame *f) {
  struct luma l = {NULL, 0, 0, 0, 0};
  int fmt = f->format;
  if (fmt != AV_PIX_FMT_YUV420P && fmt != AV_PIX_FMT_YUVJ420P &&
      fmt != AV_PIX_FMT_YUV422P && fmt != AV_PIX_FMT_YUV444P &&
      fmt != AV_PIX_FMT_GRAY8)
    return l;
  if (f->width <= 0 || f->height <= 0 || f->linesize[0] < f->width)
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

static double average(struct luma l) {
  unsigned long long sum = 0;
  for (int y = 0; y < l.height; y++)
    for (int x = 0; x < l.width; x++)
      sum += l.p[(size_t)y * (size_t)l.stride + (size_t)x];
  return (double)sum / ((double)l.width * (double)l.height);
}

/* Box filter: each thumbnail pixel is the mean of the source block it
   covers. */
static void downscale(struct luma l, uint8_t *__counted_by(n) out, size_t n) {
  for (int ty = 0; ty < THUMB_H; ty++) {
    int y0 = ty * l.height / THUMB_H, y1 = (ty + 1) * l.height / THUMB_H;
    for (int tx = 0; tx < THUMB_W; tx++) {
      int x0 = tx * l.width / THUMB_W, x1 = (tx + 1) * l.width / THUMB_W;
      unsigned sum = 0, count = 0;
      for (int y = y0; y < (y1 > y0 ? y1 : y0 + 1); y++)
        for (int x = x0; x < (x1 > x0 ? x1 : x0 + 1); x++) {
          sum += l.p[(size_t)y * (size_t)l.stride + (size_t)x];
          count++;
        }
      out[(size_t)ty * THUMB_W + (size_t)tx] = (uint8_t)(sum / count);
    }
  }
}

static int write_pgm(const char *path _Noescape, const uint8_t *__counted_by(n) px,
                     size_t n) {
  FILE *_Owned _Nullable f = fopen(path, "wb");
  if (!f)
    return -1;
  fprintf(f, "P5\n%d %d\n255\n", THUMB_W, THUMB_H);
  size_t wrote = fwrite(px, 1, n, f);
  return fclose(f) == 0 && wrote == n ? 0 : -1;
}

static void print_bar(int index, double avg, int thumb) {
  char bar[BAR + 1];
  int filled = (int)(avg * BAR / 255.0 + 0.5);
  for (int i = 0; i < BAR; i++)
    bar[i] = i < filled ? '#' : '.';
  bar[BAR] = '\0';
  printf("frame %3d  luma %6.2f  |%s|%s\n", index, avg, bar,
         thumb ? "  thumb" : "");
}

/* Handles one decoded frame. Returns 0, or -1 on an error already reported. */
static int take_frame(const AVFrame *frame, int index, int every,
                      const char *outdir) {
  struct luma l = frame_luma(frame);
  if (l.size == 0) {
    fprintf(stderr, "frame %d: unsupported pixel format %d\n", index,
            frame->format);
    return -1;
  }
  int thumb = index % every == 0;
  print_bar(index, average(l), thumb);
  if (!thumb)
    return 0;
  uint8_t px[THUMB_W * THUMB_H];
  downscale(l, px, sizeof px);
  char path[512];
  snprintf(path, sizeof path, "%s/thumb_%04d.pgm", outdir, index);
  if (write_pgm(path, px, sizeof px) != 0) {
    fprintf(stderr, "cannot write %s\n", path);
    return -1;
  }
  return 0;
}

/* Receives every frame the decoder has ready. Returns 0 when it wants more
   input or is done, -1 on an error. */
static int drain(AVCodecContext *dec, AVFrame *frame, int *count, int every,
                 const char *outdir) {
  for (;;) {
    int r = avcodec_receive_frame(dec, frame);
    if (r == AVERROR(EAGAIN) || r == AVERROR_EOF)
      return 0;
    if (r < 0)
      return -1;
    int bad = take_frame(frame, *count, every, outdir);
    av_frame_unref(frame);
    if (bad)
      return -1;
    *count += 1;
  }
}

/* Reads every packet of the chosen stream into the decoder, then flushes it. */
static int decode_all(AVFormatContext *ic, int stream, AVCodecContext *dec,
                      AVPacket *pkt, AVFrame *frame, int every,
                      const char *outdir) {
  int count = 0;
  while (av_read_frame(ic, pkt) >= 0) {
    int r = 0;
    if (pkt->stream_index == stream) {
      r = avcodec_send_packet(dec, pkt);
      if (r >= 0)
        r = drain(dec, frame, &count, every, outdir);
    }
    av_packet_unref(pkt);
    if (r < 0)
      return -1;
  }
  if (avcodec_send_packet(dec, NULL) < 0 ||
      drain(dec, frame, &count, every, outdir) < 0)
    return -1;
  return count;
}

/* streams[] has nb_streams entries (avformat.h), and av_find_best_stream
   returned stream < nb_streams; the struct does not say so to a type, so
   the index is checked here and believed. */
__unsafe static const AVCodecParameters *stream_params(const AVFormatContext *ic,
                                                       int stream) {
  const AVCodecParameters *par;
  __unsafe {
    if (stream < 0 || (unsigned)stream >= ic->nb_streams)
      abort();
    AVStream *const *all = __unsafe_forge_bidi_indexable(
        AVStream *const *, ic->streams, ic->nb_streams * sizeof(AVStream *));
    par = all[stream]->codecpar;
  }
  return par;
}

int main(int argc, char **argv) {
  long every = argc >= 3 ? strtol(argv[2], NULL, 10) : 0;
  if (every <= 0 || every > 100000) {
    fprintf(stderr, "usage: thumbs VIDEO N [OUTDIR]\n");
    return 2;
  }
  const char *path = argv[1];
  const char *outdir = argc > 3 ? argv[3] : ".";

  AVFormatContext *__single _Owned _Nullable ic = NULL;
  int opened = avformat_open_input(&ic, path, NULL, NULL);
  // Two tests, not `opened < 0 || !ic`: the checker does not narrow ic
  // through || after an owner out call (compiler-issues/or_null_test.c).
  if (!ic) {
    fprintf(stderr, "cannot open %s\n", path);
    return 1;
  }
  if (opened < 0) { // FFmpeg sets ic to null on failure (avformat.h:2274)
    avformat_close_input(&ic);
    return 1;
  }
  AVCodecContext *__single _Owned _Nullable dec = NULL;
  AVPacket *__single _Owned _Nullable pkt = av_packet_alloc();
  AVFrame *__single _Owned _Nullable frame = av_frame_alloc();
  int frames = -1;
  int stream = -1;
  if (avformat_find_stream_info(ic, NULL) >= 0)
    stream = av_find_best_stream(ic, AVMEDIA_TYPE_VIDEO, -1, -1, NULL, 0);
  if (stream >= 0 && pkt && frame) {
    const AVCodecParameters *par = stream_params(ic, stream);
    const AVCodec *_Nullable codec = avcodec_find_decoder(par->codec_id);
    if (codec)
      dec = avcodec_alloc_context3(codec);
    if (codec && dec && avcodec_parameters_to_context(dec, par) >= 0 &&
        avcodec_open2(dec, codec, NULL) == 0) {
      printf("%s: %s %dx%d, a thumbnail every %d frames\n", path, codec->name,
             dec->width, dec->height, (int)every);
      frames = decode_all(ic, stream, dec, pkt, frame, (int)every, outdir);
    }
  }
  if (frames >= 0)
    printf("%d frames decoded\n", frames);
  else
    fprintf(stderr, "decoding %s failed\n", path);
  av_frame_free(&frame);
  av_packet_free(&pkt);
  avcodec_free_context(&dec);
  avformat_close_input(&ic);
  return frames >= 0 ? 0 : 1;
}
