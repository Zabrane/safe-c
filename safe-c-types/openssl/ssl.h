// Safe C types for OpenSSL's TLS objects: SSL_CTX made by SSL_CTX_new and
// freed by SSL_CTX_free, SSL made by SSL_new and freed by SSL_free.
// Citations are OpenSSL 4.1's man pages, by name.
// Guarded: OpenSSL's headers include each other with <openssl/...>, which
// reaches this file again.
#pragma once
#include <openssl/bio.h>
#include <openssl/err.h>
#include <openssl/evp.h>
#include_next <openssl/ssl.h>
#pragma clang safe_c types

/* Const method tables, like the EVP_* objects in evp.h: nothing frees
   them. */
const SSL_METHOD *_Static TLS_method(void);
const SSL_METHOD *_Static TLS_client_method(void);
const SSL_METHOD *_Static TLS_server_method(void);

/* SSL_CTX_free(3) "If ctx is NULL nothing is done." The object is
   reference counted (SSL_CTX_new(3)); to the program, which has no
   SSL_CTX_up_ref here, it is one owner. */
void SSL_CTX_free(SSL_CTX *_Owned _Nullable ctx);
/* SSL_CTX_new(3) RETURN VALUES: NULL "The creation of a new SSL_CTX object
   failed". */
SSL_CTX *_Owned _Nullable SSL_CTX_new(const SSL_METHOD *method)
    __attribute__((malloc(SSL_CTX_free, 1)));
int SSL_CTX_set_default_verify_paths(SSL_CTX *ctx);
int SSL_CTX_use_certificate_file(SSL_CTX *ctx,
                                 const char *__null_terminated file, int type);
int SSL_CTX_use_PrivateKey_file(SSL_CTX *ctx,
                                const char *__null_terminated file, int type);
void SSL_CTX_set_verify(SSL_CTX *ctx, int mode,
                        SSL_verify_cb _Nullable callback);

/* SSL_free(3) "If ssl is NULL nothing is done", and it frees what the SSL
   holds (its BIOs, session). */
void SSL_free(SSL *_Owned _Nullable ssl);
/* The SSL keeps its SSL_CTX alive: SSL_get_SSL_CTX(3) "If the caller needs
   to retain the SSL_CTX for longer than the SSL object, it should call
   SSL_CTX_up_ref", so for as long as the SSL lives it holds a reference,
   and SSL_CTX_free may come first. */
SSL *_Owned _Nullable SSL_new(SSL_CTX *ctx)
    __attribute__((malloc(SSL_free, 1)));

/* SSL_set_fd(3): makes a socket BIO for fd; "If there was already a BIO
   connected to ssl, BIO_free() will be called", which can only be one it
   made, since SSL_set_bio is left out. */
int SSL_set_fd(SSL *s, int fd);
int SSL_connect(SSL *ssl);
int SSL_accept(SSL *ssl);
/* SSL_read(3) "try to read num bytes from the specified ssl into the
   buffer buf"; SSL_write(3) writes num bytes from buf. */
int SSL_read(SSL *ssl, void *__sized_by(num) buf, int num);
int SSL_write(SSL *ssl, const void *__sized_by(num) buf, int num);
int SSL_pending(const SSL *s);
int SSL_shutdown(SSL *s);
int SSL_get_error(const SSL *s, int ret_code);
long SSL_get_verify_result(const SSL *ssl);
