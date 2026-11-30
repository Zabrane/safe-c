// Safe C types for OpenSSL's BIOs: made by BIO_new, freed by BIO_free_all.
// Citations are OpenSSL 4.1's man pages BIO_new(3), BIO_read(3).
// Guarded: OpenSSL's headers include each other with <openssl/...>, which
// reaches this file again.
#pragma once
#include_next <openssl/bio.h>
#pragma clang safe_c types

/* BIO_new(3) "If a is NULL nothing is done." BIO_free_all is the free named
   here because it returns nothing: BIO_free's "0 for failure" would leave
   open whether it freed. With BIO_push left out, a BIO is a chain of one. */
void BIO_free_all(BIO *_Owned _Nullable a);
/* "return a newly created BIO or NULL if the call fails". BIO_new_mem_buf is
   left out: its BIO reads the caller's buffer until the BIO is freed
   (BIO_s_mem(3) "the supplied area of memory must be unchanged until the
   BIO is freed"), a borrow an owned result cannot carry. */
BIO *_Owned _Nullable BIO_new(const BIO_METHOD *type)
    __attribute__((malloc(BIO_free_all, 1)));
/* A const method table, like the EVP_* objects in evp.h: nothing frees it. */
const BIO_METHOD *_Static BIO_s_mem(void);

/* BIO_read(3): "attempts to read len bytes from BIO b and places the data
   in buf"; BIO_write "attempts to write len bytes from buf". */
int BIO_read(BIO *b, void *__sized_by(dlen) data, int dlen);
int BIO_write(BIO *b, const void *__sized_by(dlen) data, int dlen);
size_t BIO_ctrl_pending(BIO *b);
