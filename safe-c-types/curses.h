/* ncurses' windows and the calls on stdscr. Written against the curses.h
   in Apple's SDK (ncurses 6.0, non-reentrant); <ncurses.h> is a symlink to it
   there, so ncurses.h in this directory includes this file. Left out, and why:
   - the getstr family: whether the terminating NUL counts against n is not in
     the header, so the buffer size cannot be said.
   - subwin, derwin, newpad, subpad: the child is a view into its parent's
     memory, and delwin on the parent first leaves it dangling.
   - ncurses is variadic in printw and friends: declared '_Trusted' so they
     can be called, with the printf attribute so the compiler holds the
     format to a literal and '%s' to a terminated string, as for printf. */
#pragma once
#include_next <curses.h>
#pragma clang safe_c types
/* curs_threads(3X): the SDK's ncurses is not built for threads, and wrefresh,
   wgetch and endwin act on the whole screen, so two threads calling it race
   inside the library (contract review 2026-11-30). Every call here needs
   curses_lock, which the program defines once:
     struct mutex curses_lock = MUTEX_INIT;
   and takes around its curses calls (a single-threaded program too). */
#include "mutex.h"
extern struct mutex curses_lock;

/* initscr(3X): "If errors occur, initscr writes an appropriate error message
   to standard error and exits", else returns stdscr, which lives until the
   program ends (delwin on it is an error). A '_Static' window cannot be
   passed to delwin, which takes an owner, which is what stops that.
   The stdscr variable itself is a C-library global that Safe C only lets a
   program read inside '__unsafe', and the header's one-argument macros
   (addstr, refresh, getch ...) name it, so a program keeps the result of
   initscr in a local and calls the window forms (wrefresh, wgetch,
   mvwaddstr ...) on it. */
WINDOW *_Static initscr(void) _Requires(&curses_lock);

int endwin(void) _Requires(&curses_lock);

/* newwin(3X): "Upon successful completion, newwin returns a pointer to the
   new window; otherwise a null pointer". delwin(3X): "deletes the named
   window, freeing all memory associated with it". The caller owns the
   window until then. */
int delwin(WINDOW *_Owned win) _Requires(&curses_lock);
WINDOW *_Owned _Nullable newwin(int nlines, int ncols, int begin_y, int begin_x)
    __attribute__((malloc(delwin, 1))) _Requires(&curses_lock);

/* Plain int results, the window is only used during the call. */
int wrefresh(WINDOW *win) _Requires(&curses_lock);
int wmove(WINDOW *win, int y, int x) _Requires(&curses_lock);
int cbreak(void) _Requires(&curses_lock);
int noecho(void) _Requires(&curses_lock);
int curs_set(int visibility) _Requires(&curses_lock);
int keypad(WINDOW *win, bool bf) _Requires(&curses_lock);
int start_color(void) _Requires(&curses_lock);
int wgetch(WINDOW *win) _Requires(&curses_lock);

int wclear(WINDOW *win) _Requires(&curses_lock);
int werase(WINDOW *win) _Requires(&curses_lock);

/* addstr(3X): the string is copied to the window; it need not outlive the
   call. The header turns addstr, mvaddstr, waddstr, mvwaddstr, refresh, clear,
   erase, move and getch into macros over the functions here (waddnstr with -1,
   wmove, wrefresh, wclear, werase, wgetch on stdscr), so those are what is
   declared. A 'const char *' is already null-terminated for Safe C. */
int waddnstr(WINDOW *win, const char *str, int n) _Requires(&curses_lock);

/* printw(3X): "the printw routines are analogous to printf". The header
   carries the printf attribute only under GCC_PRINTF, so it is added here: a
   format with %s then needs a terminated string. */
_Trusted int printw(const char *fmt, ...) __attribute__((format(printf, 1, 2))) _Requires(&curses_lock);
_Trusted int wprintw(WINDOW *win, const char *fmt, ...) __attribute__((format(printf, 2, 3))) _Requires(&curses_lock);
_Trusted int mvprintw(int y, int x, const char *fmt, ...) __attribute__((format(printf, 3, 4))) _Requires(&curses_lock);
_Trusted int mvwprintw(WINDOW *win, int y, int x, const char *fmt, ...)
    __attribute__((format(printf, 4, 5))) _Requires(&curses_lock);
