/* mutex.h: a lock Safe C's lock checker understands, without a thread type.
   thread.h includes it; library types files include it for the one lock that
   serializes a library that is not thread-safe (curses, SDL events, libuv's
   default loop). */
#ifndef SAFEC_THREAD_MUTEX
#define SAFEC_THREAD_MUTEX
#include "safec.h"
#include <pthread.h>
struct _Capability("mutex") mutex {
  pthread_mutex_t m;
};
#define MUTEX_INIT {PTHREAD_MUTEX_INITIALIZER}
/* The two functions the lock analysis takes on trust: they are what acquiring
   and releasing mean. */
__unsafe __attribute__((no_thread_safety_analysis)) static inline void
mutex_lock(struct mutex *l) _Acquires(l) {
  pthread_mutex_lock(&l->m);
}
__unsafe __attribute__((no_thread_safety_analysis)) static inline void
mutex_unlock(struct mutex *l) _Releases(l) {
  pthread_mutex_unlock(&l->m);
}
#endif
