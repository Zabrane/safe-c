# thumbs: an FFmpeg program in Safe C

**In short:**

- You link directly against your normal, precompiled FFmpeg. Its headers and libraries are not changed.
- For your Safe C code to get the safety checks on FFmpeg calls, it needs a types file: a small header that includes
  FFmpeg's own and declares each function you call again, with annotations saying who frees what and what may be
  null. FFmpeg's are already written: [libavutil/frame.h](../../../safe-c-types/libavutil/frame.h),
  [libavcodec](../../../safe-c-types/libavcodec), [libavformat](../../../safe-c-types/libavformat). Without one, a call
  that passes or returns a pointer does not compile. See [library types](../../../safe-c-docs/types.md).

`thumbs.c` (224 lines) opens a video with libavformat, picks the best video stream, decodes it with libavcodec's
`avcodec_send_packet` / `avcodec_receive_frame` loop, prints each frame's average luma as a bar, and writes every Nth
frame as an 80x60 grayscale PGM (a box-filtered downscale of the luma plane).

It calls FFmpeg through the unchanged Homebrew headers. The contracts (who frees what, what may be null) come from the
types files in `../safe-c-types`.

## Build and run

```sh
SDK=$(xcrun --show-sdk-path)
~/git/llvm-safe-c/build.noindex/bin/clang -fsafe-c -isysroot $SDK \
  -I ../safe-c-types -isystem /opt/homebrew/include -L/opt/homebrew/lib \
  thumbs.c -lavformat -lavcodec -lavutil -o thumbs
./thumbs test.mp4 10 out        # VIDEO N [OUTDIR]
```

FFmpeg's include directory must be `-isystem`, not `-I`. With `-I` its headers count as the program's own code and Safe
C checks FFmpeg's inline functions (4 errors in `avutil.h`, `frame.h`, `avio.h`, `avformat.h`). The development
compiler also needs `-isysroot` to find the C library headers.

`bash run.sh` does everything: makes `test.mp4` with the ffmpeg CLI if it is missing (testsrc, 2 s, 320x240, 25 fps,
fade in and out so the luma changes), builds `thumbs.c` with Safe C and with plain clang
(`/usr/bin/clang -include safe-c-std/safec.h`), runs both, checks they print the same thing and write byte-identical
thumbnails, then checks every program in `mistakes/`. It exits non-zero if the demo fails or differs, or if any mistake
gets past Safe C, or if plain clang cannot build one.

Output on the test video (middle frames cut):

```
test.mp4: h264 320x240, a thumbnail every 10 frames
frame   0  luma  16.00  |###.....................................|  thumb
frame   1  luma  21.64  |###.....................................|
...
frame  20  luma 125.31  |####################....................|  thumb
...
frame  49  luma  21.42  |###.....................................|
50 frames decoded
thumbnails: 5 in out/, identical to the plain build's: yes
```

## Mistakes

Each file in `mistakes/` is one realistic misuse. All six build with plain clang.

| File | Mistake | Plain clang run | Safe C |
|---|---|---|---|
| `leak_frame.c` | early return skips `av_frame_free` | exit 0, frame leaked | error: `'frame' still owns memory when the function returns; free it first, or give it away` |
| `use_after_free.c` | reads `frame->width` after `av_frame_free(&frame)` | segfault (139) | error: `'frame' may be null after the call to 'av_frame_free' on line 10, which may free it; test it ('if (frame)') before using it` |
| `free_with_libc.c` | `free(frame)` on an `av_frame_alloc` frame | exit 0 (this frame holds no buffers yet; a decoded one would leak them) | error: `this was made by 'av_frame_alloc', so 'av_frame_free' must free it, not 'free'` |
| `double_close.c` | second pointer to the demuxer, both closed | segfault (139) | error: `'ic' is passed to 'avformat_close_input' after it was moved on line 15` |
| `ctx_after_free.c` | `avcodec_send_packet` after `avcodec_free_context` | segfault (139) | error: `'dec' may be null after the call to 'avcodec_free_context' on line 11, which may free it; test it ('if (dec)') before using it` |
| `past_linesize.c` | row loop `y <= height` reads one line past the luma plane | exit 0, prints a sum that includes 64 bytes past the plane | stops at run time: `Bounds check failed: indexing above upper bound in 'l.p[(size_t)y * (size_t)l.stride + (size_t)x]'` |

Not caught: forgetting `av_packet_unref(pkt)` in the read loop. That leaks the packet's buffer reference inside
FFmpeg's refcounting; the `AVPacket` object itself is still owned and freed correctly, and no annotation reaches the
refcount. The leak is not a memory safety bug, and Safe C accepts the program.

## Trusted code

`grep -n "_Trusted\|__unsafe" thumbs.c` gives 6 lines: two `_Trusted` functions, each with one `__unsafe` block around
one `__unsafe_forge_bidi_indexable`. `main` and the decode loop have none.

| Function | Lines | Why |
|---|---|---|
| `frame_luma` | 19 | `AVFrame.data[0]` carries no length a type can state: FFmpeg's frame.h says it in words (`linesize` is "the size in bytes of each picture line", `height` lines). This is the one place that is believed. It accepts only 8-bit planar formats with a positive `linesize[0] >= width`, and refuses a negative linesize (flipped images). It returns a `_View` with `__counted_by(size)`, so every pixel read in `average` and `downscale` is bounds checked. |
| `stream_params` | 12 | `AVFormatContext.streams` is `AVStream **` with its length in `nb_streams`. Describing that means restating `AVFormatContext` field for field (74 fields in FFmpeg 9.0). Instead this checks `stream < nb_streams` and aborts otherwise, then reads `streams[stream]->codecpar`. |

`past_linesize.c` repeats `frame_luma` (3 more matching lines) so it stands alone.

## Annotation cost

Added to `../safe-c-types` (FFmpeg 9.0 headers, every contract quoted from its header comment with the line number):

| File | Functions | Code lines | Total lines with comments |
|---|---|---|---|
| `libavformat/avformat.h` (new) | `avformat_open_input`, `avformat_close_input`, `avformat_find_stream_info`, `av_find_best_stream`, `av_read_frame` | 17 (incl. 4 includes + pragma) | 51 |
| `libavcodec/avcodec.h` | `avcodec_parameters_to_context` | 2 | 6 |
| `libavcodec/packet.h` | `av_packet_unref` | 1 | 5 |
| `libavutil/frame.h` | `av_frame_unref` (`av_frame_get_buffer` through a `_Trusted` helper) | 2 | 9 |
| `tests/avformat.c` (new), `check.sh` (+1 line) | test for the above | | 26 |

So 9 more functions cost 22 lines of declarations. Contracts kept conservative:

- `avformat_open_input(AVFormatContext *_Owned _Nullable *ps, ...)`: an owner out parameter, since FFmpeg frees a
  passed-in context on failure and sets it to null, and on success the caller owns what it wrote. `url` is
  `__null_terminated`.
- The `AVDictionary **options` of `avformat_open_input` and `avformat_find_stream_info`, and `av_find_best_stream`'s
  `decoder_ret`, are `_Unchecked`: `find_stream_info` reads `ic->nb_streams` dictionaries there, a length no parameter
  carries. Checked code can only pass `NULL`.
- `avformat_close_input` frees through `*_Empties`, like `av_frame_free`.

## Compiler notes

- After `int r = avformat_open_input(&ic, ...)`, writing `if (r < 0 || !ic) { ...; return 1; }` is not enough: the
  checker still says `ic` "may be null after the call" at the next use. Two separate `if`s work. The same `||` test on
  a `malloc` result works. Repro: `../../usability-2026-11-30/probe/or_null_test.c`.
- The checker cannot tie "returns < 0" to "`*ps` was set to null", so the failure path calls `avformat_close_input(&ic)`
  on a pointer FFmpeg has already nulled (a no-op).
- `free(ic)` on a context from `avformat_open_input` is rejected; the message named `fclose` until 2026-11-30 and now
  says `the library made this 'AVFormatContext', so only the library's own function frees it, not 'free'`.
