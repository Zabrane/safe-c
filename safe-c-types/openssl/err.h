// Safe C types for OpenSSL's error queue. Citations are OpenSSL 4.1's man
// pages ERR_get_error(3) and ERR_error_string(3).
// Guarded: OpenSSL's headers include each other with <openssl/...>, which
// reaches this file again.
#pragma once
#include <openssl/bio.h>
#include_next <openssl/err.h>
#pragma clang safe_c types

unsigned long ERR_get_error(void);
unsigned long ERR_peek_error(void);
unsigned long ERR_peek_last_error(void);
void ERR_clear_error(void);

/* "writes at most len characters (including the terminating 0)", and "buf
   MUST NOT be NULL". ERR_error_string is left out: it "does no checks on
   the size of the buffer". */
void ERR_error_string_n(unsigned long e, char *__counted_by(len) buf,
                        size_t len);
/* "return the strings, and NULL if none is registered for the error code";
   the page does not say how long they live. */
const char *__null_terminated _Nullable ERR_lib_error_string(unsigned long e)
    _Until_next_call;
const char *__null_terminated _Nullable
ERR_reason_error_string(unsigned long e) _Until_next_call;
