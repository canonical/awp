/* Patch 0017 (design/compiler-level-trust.md §6, tests 4 to 7), with
   -no-asm-contracts. Each function is one case; run.sh reads the print of
   each. Accepted (the print holds the assignment, or nothing for the keep
   form): copy, keep, b2b, p2p, p2u, u2p, cc. Refused (the print keeps the asm):
   every other function. The goals of the refused ones are what the C
   conversion would give, and none is proved: the bits of the copy are not
   the conversion's (GCC 15.2.0, x86_64: a tied int -1 read as an unsigned
   long is 0xffffffff; an unsigned char 2 read as a _Bool stays 2). */
typedef enum { E0, E1, E7 = 7 } e_t;
struct bf { unsigned f : 3; unsigned g : 5; };

/* 4: an integer copy. */
/*@ ensures copy: \result == x; */
unsigned long copy(unsigned long x)
{ unsigned long v; __asm__("" : "=r"(v) : "0"(x)); return v; }
/*@ ensures copy_false: \result == x + 1; */
unsigned long copy_false(unsigned long x)
{ unsigned long v; __asm__("" : "=r"(v) : "0"(x)); return v; }

/* 7: the keep form. */
/*@ ensures keep: \result == x; */
unsigned long keep(unsigned long x)
{ __asm__("" : "+r"(x)); return x; }
/*@ ensures keep_false: \result == x + 1; */
unsigned long keep_false(unsigned long x)
{ __asm__("" : "+r"(x)); return x; }

/* 5b: accepted pairs. */
_Bool b2b(_Bool x) { _Bool v; __asm__("" : "=r"(v) : "0"(x)); return v; }
void *p2p(char *x) { void *v; __asm__("" : "=r"(v) : "0"(x)); return v; }
unsigned long p2u(int *x) { unsigned long v; __asm__("" : "=r"(v) : "0"(x)); return v; }
int *u2p(unsigned long x) { int *v; __asm__("" : "=r"(v) : "0"(x)); return v; }

/* 5: refused pairs, each with the goal of the conversion. */
/*@ ensures widen: \result == (unsigned long)x; */
unsigned long widen(int x)
{ unsigned long v; __asm__("" : "=r"(v) : "0"(x)); return v; }
/*@ ensures narrow: \result == (int)x; */
int narrow(unsigned long x)
{ int v; __asm__("" : "=r"(v) : "0"(x)); return v; }
/*@ ensures sign: \result == (unsigned)x; */
unsigned sign(int x)
{ unsigned v; __asm__("" : "=r"(v) : "0"(x)); return v; }
/*@ requires x == 2;
    ensures to_bool: \result == 1; */
_Bool to_bool(unsigned char x)
{ _Bool v; __asm__("" : "=r"(v) : "0"(x)); return v; }
/*@ ensures schar: \result == (char)x; */
char schar(signed char x)
{ char v; __asm__("" : "=r"(v) : "0"(x)); return v; }

/* 6: not applied. */
/*@ ensures nonempty: \result == x; */
unsigned long nonempty(unsigned long x)
{ unsigned long v; __asm__("incl %0" : "=r"(v) : "0"(x)); return v; }
/*@ ensures space: \result == x; */
unsigned long space(unsigned long x)
{ unsigned long v; __asm__(" " : "=r"(v) : "0"(x)); return v; }
/*@ ensures memory: \result == x; */
unsigned long memory(unsigned long x)
{ unsigned long v; __asm__("" : "=r"(v) : "0"(x) : "memory"); return v; }
/*@ ensures go: \result == x; */
unsigned long go(unsigned long x)
{ unsigned long v; __asm__ goto("" : : "r"(x) : : out); v = x; out: v = 0; return v; }
/*@ ensures untied: \result == x; */
unsigned long untied(unsigned long x)
{ unsigned long v; __asm__("" : "=r"(v) : "r"(x)); return v; }
/*@ ensures vol: \result == 1; */
unsigned long vol(void)
{ volatile unsigned long x = 1; unsigned long v; __asm__("" : "=r"(v) : "0"(x)); return v; }
/*@ requires \valid(s);
    ensures bf_out: s->f == 5; */
void bf_out(struct bf *s)
{ __asm__("" : "=r"(s->f) : "0"(5u)); }
/*@ requires \valid(s);
    ensures bf_in: \result == s->g; */
unsigned bf_in(struct bf *s)
{ unsigned v; __asm__("" : "=r"(v) : "0"(s->g)); return v; }
/*@ ensures en: \result == E1; */
e_t en(void)
{ e_t v; __asm__("" : "=r"(v) : "0"(E1)); return v; }
/* 6, more (review 1): a copy form each condition of the patch refuses on
   its own. */
/*@ ensures go_copy: \result == x; */
unsigned long go_copy(unsigned long x)
{ unsigned long v; __asm__ goto("" : "=r"(v) : "0"(x) : : out); return v; out: return 0; }
/*@ ensures en_in: \result == 1; */
unsigned en_in(void)
{ e_t x = E1; unsigned v; __asm__("" : "=r"(v) : "0"(x)); return v; }
/*@ ensures flt: \result == x; */
float flt(float x)
{ float v; __asm__("" : "=r"(v) : "0"(x)); return v; }
/* Accepted with the clobber "cc" (rewritten). */
/*@ ensures cc: \result == x; */
unsigned long cc(unsigned long x)
{ unsigned long v; __asm__("" : "=r"(v) : "0"(x) : "cc"); return v; }
/*@ ensures contract: \result == x; */
unsigned long contract(unsigned long x)
{
	unsigned long v;
	/*@ assigns v \from x; */
	__asm__("" : "=r"(v) : "0"(x));
	return v;
}
