/* SDL2's init, error string and events. Line numbers are SDL 2.30's.
   SDL.h includes its other headers with quote includes ("SDL_video.h"), which
   resolve next to SDL.h and skip the types directories, so there is no types
   file per header; this one includes the real SDL.h and then declares every
   function once, which covers <SDL2/SDL.h> and (through ../SDL.h) <SDL.h>.
   A program that includes <SDL2/SDL_video.h> alone gets no contracts.
   Left out, and why:
   - SDL_CreateRenderer, SDL_CreateWindowAndRenderer and the render calls: a
     renderer holds its window, and a texture its renderer, so freeing them
     in the wrong order is a use after free that no annotation here can name.
   - SDL_GetWindowSurface and the surface calls: the surface is the window's
     and dies with it.
   - SDL_RWFromFile, SDL_LoadWAV, SDL_GL_* and the rest of the API.
   - SDL_CreateWindow and SDL_DestroyWindow: SDL_Quit tears down any window
     still open, so a SDL_DestroyWindow after it is a use after free that an
     _Owned window would let through. */
#pragma once
#include_next <SDL2/SDL.h>
#pragma clang safe_c types
/* SDL_events.h:879: SDL_PollEvent may only be called from the thread that set
   the video mode, and two threads calling it race inside SDL (contract review
   2026-11-30). It needs sdl_events_lock, which the program defines once:
     struct mutex sdl_events_lock = MUTEX_INIT;
   The lock keeps two threads out at once; calling from the video thread is
   still the program's to do. */
#include "mutex.h"
extern struct mutex sdl_events_lock;

/* SDL.h:145 and :224: numbers and global state. */
int SDL_Init(Uint32 flags);
void SDL_Quit(void);

/* SDL_error.h:103 "The returned string is internally allocated and must not be
   freed by the application." It is the thread's error buffer, which the next
   SDL call may overwrite, so copy what is kept. Never NULL: "or an empty
   string if there hasn't been an error message set" (:91). */
const char *SDL_GetError(void) _Until_next_call;

/* SDL_events.h:900 "event the SDL_Event structure to be filled with the next
   event"; "If event is NULL, it simply returns 1 if there is an event in the
   queue" (:876). Returns 1 or 0. */
int SDL_PollEvent(SDL_Event *_Nullable event) _Requires(&sdl_events_lock);
