// Safe C types for OpenSSL's random bytes. Citation is OpenSSL 4.1's
// RAND_bytes(3).
// Guarded: OpenSSL's headers include each other with <openssl/...>, which
// reaches this file again.
#pragma once
#include <openssl/bio.h>
#include <openssl/evp.h>
#include_next <openssl/rand.h>
#pragma clang safe_c types

/* "generates num random bytes ... and stores them in buf. buf MUST NOT be
   NULL." RAND_priv_bytes "has the same semantics". */
int RAND_bytes(unsigned char *__counted_by(num) buf, int num);
int RAND_priv_bytes(unsigned char *__counted_by(num) buf, int num);
