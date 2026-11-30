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

/* initscr(3X): "If errors occur, initscr writes an appropriate error message
   to standard error and exits", else returns stdscr, which lives until the
   program ends (delwin on it is an error). A '_Static' window cannot be
   passed to delwin, which takes an owner, which is what stops that.
   The stdscr variable itself is a C-library global that Safe C only lets a
   program read inside '__unsafe', and the header's one-argument macros
   (addstr, refresh, getch ...) name it, so a program keeps the result of
   initscr in a local and calls the window forms (wrefresh, wgetch,
   mvwaddstr ...) on it. */
WINDOW *_Static initscr(void);

int endwin(void);

/* newwin(3X): "Upon successful completion, newwin returns a pointer to the
   new window; otherwise a null pointer". delwin(3X): "deletes the named
   window, freeing all memory associated with it". The caller owns the
   window until then. */
int delwin(WINDOW *_Owned win);
WINDOW *_Owned _Nullable newwin(int nlines, int ncols, int begin_y, int begin_x)
    __attribute__((malloc(delwin, 1)));

/* Plain int results, the window is only used during the call. */
int wrefresh(WINDOW *win);
int wmove(WINDOW *win, int y, int x);
int cbreak(void);
int noecho(void);
int curs_set(int visibility);
int keypad(WINDOW *win, bool bf);
int start_color(void);
int wgetch(WINDOW *win);

int wclear(WINDOW *win);
int werase(WINDOW *win);

/* addstr(3X): the string is copied to the window; it need not outlive the
   call. The header turns addstr, mvaddstr, waddstr, mvwaddstr, refresh, clear,
   erase, move and getch into macros over the functions here (waddnstr with -1,
   wmove, wrefresh, wclear, werase, wgetch on stdscr), so those are what is
   declared. A 'const char *' is already null-terminated for Safe C. */
int waddnstr(WINDOW *win, const char *str, int n);

/* printw(3X): "the printw routines are analogous to printf". The header
   carries the printf attribute only under GCC_PRINTF, so it is added here: a
   format with %s then needs a terminated string. */
_Trusted int printw(const char *fmt, ...) __attribute__((format(printf, 1, 2)));
_Trusted int wprintw(WINDOW *win, const char *fmt, ...) __attribute__((format(printf, 2, 3)));
_Trusted int mvprintw(int y, int x, const char *fmt, ...) __attribute__((format(printf, 3, 4)));
_Trusted int mvwprintw(WINDOW *win, int y, int x, const char *fmt, ...)
    __attribute__((format(printf, 4, 5)));
