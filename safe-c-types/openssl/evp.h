// Safe C types for OpenSSL's EVP digests and ciphers. Citations are OpenSSL
// 4.1's man pages: EVP_DigestInit(3), EVP_EncryptInit(3), crypto(7).
// Guarded: OpenSSL's headers include each other with <openssl/...>, which
// reaches this file again.
#pragma once
#include <openssl/bio.h>
#include_next <openssl/evp.h>
#pragma clang safe_c types

/* crypto(7) "Implicit fetching": EVP_sha256() and the like "return a
   'const' object" that is "used directly" in calls, with no implementation
   attached and nothing to free; they live as long as the library. */
const EVP_MD *_Static EVP_md5(void);
const EVP_MD *_Static EVP_sha1(void);
const EVP_MD *_Static EVP_sha224(void);
const EVP_MD *_Static EVP_sha256(void);
const EVP_MD *_Static EVP_sha384(void);
const EVP_MD *_Static EVP_sha512(void);
int EVP_MD_get_size(const EVP_MD *md);

/* "EVP_MD_CTX_free() ... If the argument is NULL, nothing is done." */
void EVP_MD_CTX_free(EVP_MD_CTX *_Owned _Nullable ctx);
EVP_MD_CTX *_Owned _Nullable EVP_MD_CTX_new(void)
    __attribute__((malloc(EVP_MD_CTX_free, 1)));
int EVP_MD_CTX_reset(EVP_MD_CTX *ctx);

/* "The type parameter can be NULL if ctx has been already initialized";
   impl "must be NULL" (evp.h), and nothing declared here makes an ENGINE. */
int EVP_DigestInit_ex(EVP_MD_CTX *ctx, const EVP_MD *_Nullable type,
                      ENGINE *_Nullable impl);
/* "Hashes cnt bytes of data at d". */
int EVP_DigestUpdate(EVP_MD_CTX *ctx, const void *__sized_by(cnt) d,
                     size_t cnt);
/* "at most EVP_MAX_MD_SIZE bytes will be written unless the digest
   implementation allows changing the digest size and it is set to a larger
   value by the application", which needs EVP_MD_CTX_set_params, not
   declared here. So md is an EVP_MAX_MD_SIZE array, as in the page's own
   example. s may be NULL ("If the s parameter is not NULL"). */
int EVP_DigestFinal_ex(EVP_MD_CTX *ctx,
                       unsigned char *__counted_by(EVP_MAX_MD_SIZE) md,
                       unsigned int *_Nullable s);
/* EVP_Digest: "Hashes count bytes of data at data", "At most
   EVP_MAX_MD_SIZE bytes will be written", "impl must be NULL". */
int EVP_Digest(const void *__sized_by(count) data, size_t count,
               unsigned char *__counted_by(EVP_MAX_MD_SIZE) md,
               unsigned int *_Nullable size, const EVP_MD *type,
               ENGINE *_Nullable impl);

/* As for the digests: const objects used directly (crypto(7)). Only block
   and stream modes with no tag: a GCM tag is read with EVP_CIPHER_CTX_ctrl,
   whose 'void *' depends on its command and is left out. */
const EVP_CIPHER *_Static EVP_aes_128_cbc(void);
const EVP_CIPHER *_Static EVP_aes_256_cbc(void);
const EVP_CIPHER *_Static EVP_aes_128_ctr(void);
const EVP_CIPHER *_Static EVP_aes_256_ctr(void);
int EVP_CIPHER_get_block_size(const EVP_CIPHER *cipher);
int EVP_CIPHER_get_key_length(const EVP_CIPHER *cipher);
int EVP_CIPHER_get_iv_length(const EVP_CIPHER *cipher);

/* "EVP_CIPHER_CTX_free() ... If the argument is NULL, nothing is done." */
void EVP_CIPHER_CTX_free(EVP_CIPHER_CTX *_Owned _Nullable c);
EVP_CIPHER_CTX *_Owned _Nullable EVP_CIPHER_CTX_new(void)
    __attribute__((malloc(EVP_CIPHER_CTX_free, 1)));
int EVP_CIPHER_CTX_reset(EVP_CIPHER_CTX *c);
int EVP_CIPHER_CTX_set_padding(EVP_CIPHER_CTX *c, int pad);

/* The key and IV are as long as the cipher says, which no annotation here
   can name, so they are arrays of the largest: "The constant
   EVP_MAX_KEY_LENGTH is the maximum key length for all ciphers", likewise
   EVP_MAX_IV_LENGTH; BUGS: "it has become standard practice to define a
   generic key as a fixed unsigned char array containing EVP_MAX_KEY_LENGTH
   bytes". Either may be NULL to be set by a later call. */
int EVP_EncryptInit_ex(
    EVP_CIPHER_CTX *ctx, const EVP_CIPHER *_Nullable cipher,
    ENGINE *_Nullable impl,
    const unsigned char *__counted_by_or_null(EVP_MAX_KEY_LENGTH) key,
    const unsigned char *__counted_by_or_null(EVP_MAX_IV_LENGTH) iv);
int EVP_DecryptInit_ex(
    EVP_CIPHER_CTX *ctx, const EVP_CIPHER *_Nullable cipher,
    ENGINE *_Nullable impl,
    const unsigned char *__counted_by_or_null(EVP_MAX_KEY_LENGTH) key,
    const unsigned char *__counted_by_or_null(EVP_MAX_IV_LENGTH) iv);

/* "the amount of data written can be anything from zero bytes to (inl +
   cipher_block_size - 1) bytes", and EVP_MAX_BLOCK_LENGTH is "the maximum
   block length for all ciphers". Wrap modes, which write up to a block
   more, need EVP_CIPHER_CTX_FLAG_WRAP_ALLOW set with EVP_CIPHER_CTX_set_flags,
   which is left out. Decryption has "parameters and restrictions ...
   identical to the encryption operations".
   EVP_EncryptUpdate and EVP_DecryptUpdate are left out: EVP_EncryptInit(3)
   "If out and in point to different locations, the two buffers must be
   disjoint, otherwise the outcome might be undefined", and two counted
   buffers may overlap (contract review 2026-11-30). An '__unsafe' wrapper
   that takes one buffer to encrypt in place, or two it owns, can promise it. */
/* "out which should have sufficient space for one cipher block". */
int EVP_EncryptFinal_ex(EVP_CIPHER_CTX *ctx,
                        unsigned char *__counted_by(EVP_MAX_BLOCK_LENGTH) out,
                        int *outl);
int EVP_DecryptFinal_ex(EVP_CIPHER_CTX *ctx,
                        unsigned char *__counted_by(EVP_MAX_BLOCK_LENGTH) outm,
                        int *outl);
