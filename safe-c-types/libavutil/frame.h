/* FFmpeg's frames: made by av_frame_alloc, freed by av_frame_free(&f), which
   leaves f null. The data planes (data[i], linesize[i] bytes per row) are not
   annotated, so code that reads them goes in a '_Trusted' function. */
#include_next <libavutil/frame.h>
#pragma clang safe_c types

void av_frame_free(AVFrame *_Owned _Nullable *_Empties frame);
AVFrame *_Owned _Nullable av_frame_alloc(void)
    __attribute__((malloc(av_frame_free, 1)));

/* frame.h:886 "Unreference all the buffers referenced by frame and reset the
   frame fields." The frame itself stays the caller's. */
void av_frame_unref(AVFrame *frame);

/* frame.h:900 "Allocate new buffer(s) for audio or video data." with format,
   width and height set first. The buffers belong to the frame (freed by
   av_frame_unref or av_frame_free); keeps no pointer of the caller's. */
int av_frame_get_buffer(AVFrame *frame, int align);
