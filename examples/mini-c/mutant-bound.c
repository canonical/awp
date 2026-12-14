/* tests/e2e/sum.c: the unit the end-to-end job proves (design/tests.md §2).
 *
 * A bounded array sum: the contract states the exact result through a
 * recursive logic function (no axiom), and -wp-rte adds the memory-access
 * and signed-overflow goals. tests/e2e/run.sh proves this file, then derives
 * two mutants from it (a loop bound off by one, a wrong initial value) and
 * requires that neither proves: the contract has teeth.
 */

/*@ logic integer sum(int *a, integer n) =
      n <= 0 ? 0 : sum(a, n - 1) + a[n - 1];
*/

/*@ requires 0 <= n <= 1000;
    requires \valid_read(a + (0 .. n - 1));
    requires \forall integer k; 0 <= k < n ==> 0 <= a[k] <= 1000;
    assigns \nothing;
    ensures \result == sum(a, n);
*/
int array_sum(int *a, int n)
{
  int s = 0;
  /*@ loop invariant 0 <= i <= n;
      loop invariant s == sum(a, i);
      loop invariant 0 <= s <= 1000 * i;
      loop assigns i, s;
      loop variant n - i;
  */
  for (int i = 0; i <= n; i++)
    s += a[i];
  return s;
}
