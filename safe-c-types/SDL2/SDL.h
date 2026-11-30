/* SDL2's init, error string, events and windows. Line numbers are SDL 2.30's.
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
   One thing the types cannot check: SDL_Quit tears down any window still
   open, so SDL_DestroyWindow must come before it. */
#pragma once
#include_next <SDL2/SDL.h>
#pragma clang safe_c types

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
int SDL_PollEvent(SDL_Event *_Nullable event);

/* SDL_video.h:805 "returns the SDL_Window that was created or NULL on failure";
   title is "in UTF-8 encoding" and is copied. The caller owns the window until
   SDL_DestroyWindow. */
void SDL_DestroyWindow(SDL_Window *_Owned window);
SDL_Window *_Owned _Nullable SDL_CreateWindow(const char *title, int x, int y,
                                              int w, int h, Uint32 flags)
    __attribute__((malloc(SDL_DestroyWindow, 1)));
