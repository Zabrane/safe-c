/* libjpeg(-turbo)'s decompressor, up to the image header and dimensions.
   Line numbers are libjpeg-turbo 3's jpeglib.h. The jpeg_decompress_struct
   and its error manager are the caller's own storage. Left out, and why:
   - jpeg_read_scanlines, jpeg_read_raw_data and the compressor's
     jpeg_write_scanlines: each row pointer must reach output_width *
     output_components samples (fields of cinfo), a size the row-pointer array's
     element type cannot carry, so a buffer too small would be written past the
     end with nothing to catch it.
   - jpeg_stdio_src/dest: cinfo keeps the FILE* and reads it later.
   - jpeg_mem_dest: it keeps the address of the caller's pointer and size and
     reallocates *outbuffer later.
   - the error manager's callbacks (error_exit, output_message): user code.
   Setting cinfo.err = jpeg_std_error(&jerr) stores a pointer in libjpeg's own
   struct, which Safe C reads as handing over an owner, and restating the struct
   with 'err' as '_Unchecked' does not lift that, so a program does that one
   assignment in a small '_Trusted' function. */
#include_next <jpeglib.h>
#pragma clang safe_c types

/* :959 "Default error-management setup": fills err and returns it. */
struct jpeg_error_mgr *jpeg_std_error(struct jpeg_error_mgr *err);

/* :974-980 "you must set up the error-manager BEFORE calling jpeg_create_xxx".
   The struct is the caller's; destroy releases what create allocated for it,
   not the struct. */
/* jpeg_CreateDecompress is left out: it needs cinfo.err set first, which no
   contract here can require, and without it libjpeg follows a null pointer
   (memory round 13). The small '_Trusted' function that sets err calls it
   too, so one place promises both. */
void jpeg_destroy_decompress(j_decompress_ptr cinfo);

/* :990 "Data source and destination managers: memory buffers." cinfo keeps
   inbuffer and reads it again in jpeg_read_header and later calls, so only
   storage that lasts the whole program (a global array, a string literal)
   is accepted. */
void jpeg_mem_src(j_decompress_ptr cinfo,
                  const unsigned char *_Static __sized_by(insize) inbuffer,
                  unsigned long insize);

/* :1063 "read start of JPEG datastream to see what's there"; fills cinfo's
   image_width, image_height, num_components. Returns JPEG_HEADER_OK etc. */
int jpeg_read_header(j_decompress_ptr cinfo, boolean require_image);

/* :1075 :1093 start and end of decompression: numbers and cinfo's own state. */
boolean jpeg_start_decompress(j_decompress_ptr cinfo);
boolean jpeg_finish_decompress(j_decompress_ptr cinfo);
