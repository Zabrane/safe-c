/* Forced into every Juliet test file by juliet.ts: the harness's side of the
 * port, for rules Safe C gained after the tree was ported.
 * Safe C rejects rand and srand (one hidden generator shared by every
 * thread), but the harness replaces rand anyway (juliet_rand.c), so the tests
 * call it by another name. */
#define rand juliet_rand
#define srand juliet_srand
/* The support functions take pointers, so Safe C wants their ownership
 * contract. As its error says, each is called through a small '_Trusted'
 * function whose parameters say it frees nothing and keeps nothing. */
#include <safec.h>
#include <std_testcase.h>

/* juliet_port.h's checked string copies: their contracts, as a types file
 * states them (they free nothing and return their first argument). */
#include <juliet_port.h>
#pragma clang safe_c types
/* std_testcase_io.h declares these without a prototype ('()'); they take
 * nothing. */
int globalReturnsTrue(void);
int globalReturnsFalse(void);
int globalReturnsTrueOrFalse(void);
/* wchar.h leaves wcslen unannotated: it reads the string and keeps nothing. */
size_t wcslen(const wchar_t *s __attribute__((noescape)));
static inline char *juliet_strcpy(char *_Nonnull __bidi_indexable d, const char *_Nonnull __bidi_indexable s);
static inline char *juliet_strcat(char *_Nonnull __bidi_indexable d, const char *_Nonnull __bidi_indexable s);
static inline wchar_t *juliet_wcscpy(wchar_t *_Nonnull __bidi_indexable d, const wchar_t *_Nonnull __bidi_indexable s);
static inline wchar_t *juliet_wcscat(wchar_t *_Nonnull __bidi_indexable d, const wchar_t *_Nonnull __bidi_indexable s);
static inline char *juliet_strncat(char *_Nonnull __bidi_indexable d, const char *_Nonnull __bidi_indexable s, size_t n);
static inline wchar_t *juliet_wcsncat(wchar_t *_Nonnull __bidi_indexable d, const wchar_t *_Nonnull __bidi_indexable s, size_t n);
static inline char *juliet_strncpy(char *_Nonnull __bidi_indexable d, const char *_Nonnull __bidi_indexable s, size_t n);
static inline wchar_t *juliet_wcsncpy(wchar_t *_Nonnull __bidi_indexable d, const wchar_t *_Nonnull __bidi_indexable s, size_t n);
static inline _Trusted void juliet_printLine(const char *__null_terminated s __attribute__((noescape))) { printLine(s); }
static inline _Trusted void juliet_printWLine(const wchar_t *__null_terminated s __attribute__((noescape))) { printWLine(s); }
static inline _Trusted void juliet_printStructLine(const twoIntsStruct *s) { printStructLine(s); }
static inline _Trusted void juliet_printBytesLine(const unsigned char *__counted_by(n) b __attribute__((noescape)), size_t n) { printBytesLine(b, n); }
static inline _Trusted size_t juliet_decodeHexChars(unsigned char *__counted_by(n) b __attribute__((noescape)), size_t n, const char *__null_terminated h __attribute__((noescape))) { return decodeHexChars(b, n, h); }
static inline _Trusted size_t juliet_decodeHexWChars(unsigned char *__counted_by(n) b __attribute__((noescape)), size_t n, const wchar_t *__null_terminated h __attribute__((noescape))) { return decodeHexWChars(b, n, h); }
/* For a buffer rather than a string (juliet-port.ts rule v): the conversion
 * to a string, with its search for the terminator inside the buffer's bounds,
 * happens in this call, so nothing can change the buffer between the check
 * and the print. No terminator in bounds traps here, as it did at the call. */
static inline _Trusted void juliet_printBufLine(const char *__bidi_indexable s __attribute__((noescape))) { printLine(s); }
static inline _Trusted void juliet_printWBufLine(const wchar_t *__bidi_indexable s __attribute__((noescape))) { printWLine(s); }
#define printLine juliet_printLine
#define printWLine juliet_printWLine
#define printBufLine juliet_printBufLine
#define printWBufLine juliet_printWBufLine
#define printStructLine juliet_printStructLine
#define printBytesLine juliet_printBytesLine
#define decodeHexChars juliet_decodeHexChars
#define decodeHexWChars juliet_decodeHexWChars
