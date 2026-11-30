/* FFmpeg's packets: made by av_packet_alloc, freed by av_packet_free(&p),
   which leaves p null. */
#include_next <libavcodec/packet.h>
#pragma clang safe_c types

void av_packet_free(AVPacket *_Owned _Nullable *_Empties pkt);
AVPacket *_Owned _Nullable av_packet_alloc(void)
    __attribute__((malloc(av_packet_free, 1)));
