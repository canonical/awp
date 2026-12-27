/* SDK test 15, the working directory: the project root holds a stdlib.h
   with an #error; Frama-C's built-in command has -I., so the unit parses
   only when Frama-C starts in an empty directory, as bin/cc-insert.sh run
   starts it. */
#include <stdlib.h>
/*@ ensures \result == 3; */
int three(void) { return abs(-3); }
