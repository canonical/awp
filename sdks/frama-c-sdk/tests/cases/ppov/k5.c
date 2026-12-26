/* SDK test 16: a K5 lemma names a macro of the build; the source patch
   (here written in the file) adds it, and the unit has an insertion. */
/*@ lemma toy_max_frame: TOY_MAX_FRAME == 64; */
int count(int n)
{
	int s = 0;
	for (int i = 0; i < n && i < TOY_MAX_FRAME; i++)
		s = i;
	return s;
}
