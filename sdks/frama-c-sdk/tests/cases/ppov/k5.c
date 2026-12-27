/* SDK test 16: a K5 lemma names a macro of the build (TOY_MAX_FRAME, a -D
   of the unit's row of pp-args.tsv); the unit has an insertion file. */
#define FOR_EACH(i, n) for (int i = 0; i < (n) && i < TOY_MAX_FRAME; i++)
/*@ lemma toy_max_frame: TOY_MAX_FRAME == 64; */
int count(int n)
{
	int s = 0;
	FOR_EACH(i, n)
		s = i;
	return s;
}
