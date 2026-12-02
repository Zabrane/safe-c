// Opens FFmpeg's H.264 decoder, flushes it with no input, and frees what
// FFmpeg made through FFmpeg's own free functions.
#include <libavcodec/avcodec.h>
#include <stdio.h>

int main(void) {
  const AVCodec *_Nullable codec = avcodec_find_decoder(AV_CODEC_ID_H264);
  if (!codec)
    return 1;
  AVCodecContext *__single _Owned _Nullable ctx = avcodec_alloc_context3(codec);
  AVPacket *__single _Owned _Nullable pkt = av_packet_alloc();
  AVFrame *__single _Owned _Nullable frame = av_frame_alloc();
  int r = 1;
  if (ctx && pkt && frame && avcodec_open2(ctx, codec, NULL) == 0) {
    avcodec_send_packet(ctx, NULL);
    // Nothing was sent, so the decoder is at its end at once.
    r = avcodec_receive_frame(ctx, frame) == AVERROR_EOF ? 0 : 1;
    printf("%s: %s\n", codec->name, r ? "not at end" : "flushed");
  }
  av_frame_free(&frame);
  av_packet_free(&pkt);
  avcodec_free_context(&ctx);
  return r;
}
