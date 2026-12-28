/* SDK tests 16 and 17 of design/build-dialect.md: what the machdep and
   -enums give the proof. One function per assertion, so a false one does
   not make the next goal vacuous. */
#include <stddef.h>
void neg(void) { char c = -1; /*@ assert neg: c < 0; */ }
void big(void) { char c = -1; /*@ assert big: c == 255; */ }
enum e { A = 1 };
void es(void) { /*@ assert es: sizeof(enum e) == 1; */ }
void ws(void) { /*@ assert ws: sizeof(wchar_t) == 2; */ }
void wu(void) { /*@ assert wu: (wchar_t)(-1) > 0; */ }
int wm = __WCHAR_MAX__;
