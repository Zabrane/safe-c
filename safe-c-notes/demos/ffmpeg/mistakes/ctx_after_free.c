// Mistake: flushes the decoder after avcodec_free_context.
#include <libavcodec/avcodec.h>

int main(void) {
  const AVCodec *_Nullable codec = avcodec_find_decoder(AV_CODEC_ID_H264);
  if (!codec)
    return 1;
  AVCodecContext *__single _Owned _Nullable dec = avcodec_alloc_context3(codec);
  if (!dec)
    return 1;
  avcodec_free_context(&dec);
  avcodec_send_packet(dec, NULL);
  return 0;
}
