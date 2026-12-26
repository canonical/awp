/* frama-c-patches 0016 (design/frama-c-builtin-add-overflow.md, Deviation
   13): a 128-bit result type whose contract keeps the cast (KR)(a OP b).
   Frama-C prints it `(__int128)(\old(a) + \old(b))`, which the ACSL
   lexer does not read, so the -print -ocode output of this unit does not
   parse again. */
/*@ requires \valid(r); assigns *r; */
_Bool add128(__int128 a, __int128 b, __int128 *r)
{
  return __builtin_add_overflow(a, b, r);
}
