/* SDK tests 19 to 21 of design/build-dialect.md: the guard of INT_MIN / -1
   (patch 0018, -rte-signed-div-guard). */
#include <limits.h>
/*@ requires b != 0; assigns \nothing; */
int dv(int a, int b) { return a / b; }
/*@ requires b != 0; assigns \nothing; */
int md(int a, int b) { return a % b; }
/*@ requires b != 0; requires a > INT_MIN || b != -1; assigns \nothing; */
int dv_ok(int a, int b) { return a / b; }
/*@ requires b != 0; requires a > INT_MIN || b != -1; assigns \nothing; */
int md_ok(int a, int b) { return a % b; }
