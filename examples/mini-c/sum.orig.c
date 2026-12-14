/* tests/e2e/sum.c: the unit the end-to-end job proves (design/tests.md §2).
 *
 * A bounded array sum: the contract states the exact result through a
 * recursive logic function (no axiom), and -wp-rte adds the memory-access
 * and signed-overflow goals. tests/e2e/run.sh proves this file, then derives
 * two mutants from it (a loop bound off by one, a wrong initial value) and
 * requires that neither proves: the contract has teeth.
 */

int array_sum(int *a, int n)
{
  int s = 0;
  for (int i = 0; i < n; i++)
    s += a[i];
  return s;
}
