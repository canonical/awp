/* SDK test 21: a source patch whose annotation uses a ghost variable that
   an insertion declares. The parse of this file fails typing (g is not
   declared), Q is still written; the run on R types and proves. */
#define ZERO(v) do { (v) = 0; } while (0)
/*@ ensures \result == 0; */
int z(void)
{
	int v = 1;
	ZERO(v);
	/*@ assert g == 0; */
	return v;
}
