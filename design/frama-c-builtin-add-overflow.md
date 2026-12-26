# Frama-C patch 0016: GCC's `__builtin_add_overflow`, `__builtin_sub_overflow` and `__builtin_mul_overflow`

**Status: specification, written 2026-12-25, revised once (see the
revision history at the end). Nothing is implemented.** The patch, its
tests and its upstream draft come later, from this text. The maintainer
must confirm the decisions of §4 and answer the questions of §12.

Read first:
[`templates/c/tools/frama-c-patches/README.md`](../templates/c/tools/frama-c-patches/README.md)
(the patch set),
[`0015-cabs2cil-gcc-atomic-n-bitscan-const-alignof.patch`](../templates/c/tools/frama-c-patches/0015-cabs2cil-gcc-atomic-n-bitscan-const-alignof.patch)
(other GCC builtins in the frontend) and
[`design/frama-c-upstream/0015.md`](frama-c-upstream/0015.md) (the form of a
draft).

**How the facts below were obtained.**

- The Frama-C 34.0 sources were read from the release archive
  `frama-c-34.0-Selenium.tar.gz`, whose sha256 is the one pinned in
  `templates/c/tools/bin/fetch-sources.sh`, unpacked in a scratch directory.
  The line numbers are those of 34.0.
- Nothing was built, and WP and the provers were not run. The only Frama-C
  run was one `frama-c -print` of a 6-line file, on the Frama-C 32.1 of this
  host (no 34.0 binary is installed here). The header it exercises,
  `share/libc/__fc_gcc_builtins.h`, is the same in 32.1 and 34.0, except
  that 34.0 spells the return type `__FC_BOOL`, which is `_Bool` in C
  (`share/libc/features.h:143-147`).
- GCC's behaviour was checked with small compile-and-run programs on GCC
  15.2.0 (Ubuntu 15.2.0-16ubuntu1), x86_64.
- Every statement about WP's results on stock 34.0 is a prediction from the
  source, marked "expected". The upstream draft must replace it with a run
  (§9.3).


## Summary

- **One patch for the three builtins.** add, sub and mul share GCC's
  definition, the typing rule and the refusals. Only the operator differs.
  `table_size()` calls both mul and add, so add alone would leave the
  campaign's assumed B0 (mul) in place (§3).
- **Where: in the frontend, as a specified call.** cabs2cil elaborates the
  three arguments once, types the call by them as GCC does, and calls a
  function that it declares for that type combination, with a short ACSL
  contract over mathematical integers. Stock cabs2cil already declares
  `__fc_vla_alloc` and `__fc_vla_free` this way (`memoBuiltin`,
  `cabs2cil.ml:2676-2733`). A rewrite into plain C (option a) and WP-level
  semantics (option c) were weighed and rejected (§4).
- **The contract restates GCC's definition** over mathematical integers:
  `*res == (R)(a OP b)`, and the flag is 0 exactly when `a OP b` is in the
  range of `R`. Plus `\valid(res)`, the frame, `\initialized(res)`,
  `terminates` and `exits` (§5.3, §6).
- **What WP sees** is the shape of the campaign's B0 clause, which already
  proved `size_mul` 23/23. There is no intermediate C type, no
  signed-overflow or downcast RTE goal, and the same result under every
  `-warn-*` option.
- **Refused, with a User Error:** non-integer operands; a third argument
  that is not a pointer to a non-const, non-volatile integer type other
  than `_Bool` and enum; the wrong number of arguments; **any binding of
  one of the three names other than `_Bool name()`**, such as a prototype
  (GCC then converts the arguments to it) or a function pointer (GCC then
  calls the pointer) (§2.3, §5.5); and a
  source declaration of a generated name that differs from the generated
  one (§5.6).
- **The libc header loses its three generic macros.** `__fc_gcc_builtins.h`
  dispatches on the type of the first operand alone. With mixed types,
  stock Frama-C then proves a flag that GCC does not compute (§1.2). The 18
  typed builtins (`__builtin_sadd_overflow`, ...) stay.
- **Stock Frama-C: one soundness defect, one missing feature.** With
  Frama-C's libc, the macros give a wrong flag for mixed types (soundness).
  Without it (the kernel case), the name gets an implicit prototype and a
  default `assigns` that havocs `*res`, so the flag and the stored value
  are unknown (missing feature) (§1.2).
- **Patch number 0016**, `0016-cabs2cil-gcc-overflow-builtins.patch`, on
  top of 0015 (same function of `cabs2cil.ml`) (§9).
- **Tests:** stock reproducers; positives in two groups (constant and
  symbolic); false claims, each with a true twin that must be proved in the
  same run; invalid-pointer, `\false` and smoke probes; single evaluation of
  the arguments; refusals; options, models and both x86 machdeps; a
  reduced `table_size`; a differential grid of 29 781 cases against GCC
  (§8). §10 says which results are gates and under which configuration.


## 1. The problem

### 1.1 The campaign's need (decision "B1")

The Linux AppArmor campaign (`2026-12-22-linux`, cycle c72, `REPORT.md`)
leaves 9 goals of `aa_dfa_unpack` open. Its lever probes show that an exact
contract of `table_size()` closes 5 of them directly, and a sixth goal
(`terminates_part2`) needs it too. `table_size()`
(`security/apparmor/include/match.h:122`) is:

```c
static inline size_t table_size(size_t len, size_t el_size)
{
	size_t size;

	/* Need check_*_overflow for 32 bit machines */
	if (check_mul_overflow(len, el_size, &size) ||
	    check_add_overflow(size, sizeof(struct table_header), &size) ||
	    size > SIZE_MAX - 7)
		return 0;

	return ALIGN(size, 8);
}
```

`check_mul_overflow` and `check_add_overflow` (`include/linux/overflow.h:153`
and `:61`) expand to `__builtin_mul_overflow` and `__builtin_add_overflow`.
Frama-C 34.0 gives them no prototype: `-print` shows `/* missing proto */`.
So the body of `table_size` cannot be proved against the contract the
campaign needs (`\result == c72d_ts(len, el_size)`).

The campaign works around it with assumed clauses:

- **B0** (cycle c68, `logs/c68/c68-tcb.h`): a prototype
  `extern bool __builtin_mul_overflow(size_t a, size_t b, size_t *res);`
  with the contract `*res == (a * b) % 2^64` and
  `\result != 0 <==> a * b > SIZE_MAX`. The campaign classes it ASSUMED, as
  an "irreducible compiler builtin". It is exact for that unit: every call
  there passes `(size_t, size_t, size_t *)`, and with the prototype in
  scope GCC itself converts the arguments to `size_t` (§2.3).
- **B1**: the same clause for `__builtin_add_overflow`. The brief of c72
  forbids new assumed clauses, so B1 was not added and the counted contract
  of `unpack_table` uses the unaligned size.
- Earlier cycles (c45, c52) only add frame contracts (`assigns \nothing`,
  `exits \false`) to the kernel functions that call the builtins
  (`logs/c45/annotated/overflow.h:330`).

This patch gives Frama-C GCC's semantics for the three builtins. B0 and B1
then leave the campaign's trusted base. Their content moves into the tool,
where it is written once, for every type combination, and tested against
GCC. The campaign must delete B0's prototype: the patch refuses it (§5.5).

### 1.2 What stock Frama-C 34.0 does

Two cases, depending on whether Frama-C's libc is in the preprocessed unit.

**Without Frama-C's libc** (the kernel case: kernel headers, `-nostdinc`,
or a `.i` file preprocessed outside Frama-C). `__fc_gcc_builtins.h` is
included only by `__fc_machdep.h`, under a GCC machdep
(`src/kernel/internals/runtime/machdep.ml:684-685`), and only the libc
headers include `__fc_machdep.h`. So the name is undeclared:

- cabs2cil makes an implicit prototype `int __builtin_add_overflow()`, with
  the `fc_missingproto` attribute and an empty spec
  (`cabs2cil.ml:6464-6487`).
- The same call then gives it a parameter list from its actual arguments:
  in `loopArgs`, the case `None, Var f` computes the parameter types by
  default argument promotion, then calls `Cil.update_var_type` and
  `Cil.setFormalsDecl` (`cabs2cil.ml:6663-6712`). The formals are `x_0`,
  `x_1` and `x_2` (`default_argument_promotion`, `cabs2cil.ml:3828-3831`),
  and `x_2` has the pointer type of the third argument.
- The kernel then generates a default `assigns` from that prototype
  (`Infer_assigns.from_prototype_vi`, `infer_assigns.ml:12-140`). It writes
  `*x_2`, the pointee of every non-const pointer formal.
- **Expected consequence, to confirm on stock 34.0:** WP havocs `*res` at
  the call and knows nothing about the flag. For
  `size_t s = 5; __builtin_add_overflow(1UL, 2UL, &s);`, neither `s == 5`
  nor `s == 3` is proved. This is a missing feature, not an unsound result.
- **A possible second defect, not shown.** After the first call, the name
  has a fixed prototype. A second call in the same unit with other types
  has its arguments converted to the first call's types, with an
  `incompatible-types-call` warning for the pointer. Under `Typed`, the
  default `assigns` then writes the first call's pointee type at the second
  call's object, which may leave that object unchanged in WP's model. This
  would be unsound. This is reasoning only, with no run. The draft states it only if a run
  shows it.

**With Frama-C's libc** (any unit that includes a libc header under a GCC
machdep). `__fc_gcc_builtins.h` declares 18 typed builtins with contracts
(`__builtin_sadd_overflow(int, int, int *)` to
`__builtin_umulll_overflow`, lines 37-216) and defines the generic names as
macros (lines 84-95, 151-162 and 218-229, each with its comment):

```c
// NB: technically, the types of a, b and *res could differ, but we assume that
// this is not the case

#define __builtin_add_overflow(a,b,res) \
  _Generic((a), int: __builtin_sadd_overflow, unsigned int: __builtin_uadd_overflow, \
    long: __builtin_saddl_overflow, ... )(a,b,res)
```

The dispatch looks at the type of `a` alone. For mixed types the result is
not GCC's. The following was run (Frama-C 32.1, `-machdep gcc_x86_64
-print`; the header is unchanged in 34.0):

```c
#include <stdbool.h>
#include <limits.h>
bool f(long *r) {
  int a = INT_MAX, b = 1;
  return __builtin_add_overflow(a, b, r);
}
```

```
[kernel:typing:incompatible-types-call] mixed.c:5: Warning:
  expected 'int *' but got argument of type 'long *': r
...
  tmp = __builtin_sadd_overflow(a,b,(int *)r);
```

GCC computes `INT_MAX + 1` in infinite precision, stores `2147483648` in
`*r` and returns false. The contract of `__builtin_sadd_overflow` says that
the call returns 1. **Expected, to confirm under `Typed` and `Typed+cast`
for the draft:** WP proves `\result == 1`, which is false for GCC. The flag
clause does not depend on memory, so the pointer cast `(int *)r` should not
change this, but WP warns on such casts under `Typed`, and the draft must
record the status under both models. The only sign in the frontend is a
typing warning. A narrow operand (`unsigned char`, `short`, `_Bool`)
matches no branch of `_Generic`, and the unit is refused. GCC accepts it.

The same holds for sub and mul. For example, `__builtin_sub_overflow(0u,
1u, &r)` with `int r` dispatches to `__builtin_usub_overflow` and reports an
overflow. GCC stores -1 and returns false: -1 fits in `int`.


## 2. GCC's semantics

### 2.1 The definition

The GCC manual ("Integer Overflow Builtins") defines
`bool __builtin_add_overflow (type1 a, type2 b, type3 *res)`, and the same
for `sub` and `mul`, as follows:

- The two operands are promoted to an infinite-precision signed type, and
  the operation is done there.
- The result is cast to the type `*res` points to and stored there.
- The builtin returns false if the stored value equals the
  infinite-precision result, and true otherwise.
- The behaviour is defined for all argument values.
- The operands may have any integral type. The third argument must be a
  pointer to an integral type other than an enumerated or a boolean type.

GCC defines the cast to an integer type of width N as a reduction modulo
2^N into the range of the type ("Integers implementation": "the value is
reduced modulo 2^N to be within range of the type; no signal is raised").

Written over mathematical integers, with `x = a OP b` the exact result and
`R` the type `*res` points to:

- `*res` receives the unique value of `R` congruent to `x` modulo 2^width(R);
- the flag (the return value) is 0 when `R_MIN <= x <= R_MAX`, and 1
  otherwise.

The second line is the same as "stored value != x": the reduction modulo
2^N is the identity on the range of `R` and changes every value outside it.

### 2.2 The typing, and what GCC refuses

Checked on GCC 15.2.0:

- **Type-generic.** `a`, `b` and `*res` may have three different integer
  types, signed or unsigned, of any width. One C prototype cannot express
  this: a prototype converts the arguments to its parameter types, and a
  conversion to the wrong type changes the value, which changes the
  infinite-precision result.
- **Operands.** Any integral type: `_Bool`, `char`, `signed char`,
  `unsigned char`, the short, int, long and long long types, enums,
  bit-fields, `__int128` and `_BitInt`. Floating, pointer, struct and
  complex operands are refused ("argument 1 in call to function
  '__builtin_add_overflow' does not have integral type").
- **Result.** A pointer to an integral type. Refused: a pointer to `_Bool`
  ("has pointer to boolean type"), to an enum ("has pointer to enumerated
  type"), to a `const` type ("has pointer to 'const' type ('const int *')"),
  to an `_Atomic` type, and a non-pointer or a pointer to a non-integer
  ("does not have pointer to integral type"). A pointer to `volatile` is
  accepted. An array (which decays) and a `restrict` pointer are accepted.
- **Arity.** Exactly three arguments ("too few arguments to function
  '__builtin_add_overflow'", "too many arguments to function ...").
- **Not a constant.** A call has a side effect (the store), so it is not an
  integer constant expression: `int g = __builtin_add_overflow(1, 2, &r);`
  at file scope gives "initializer element is not constant". GCC's
  `__builtin_add_overflow_p` is the constant form. It is out of scope (§11).
- **Unevaluated operands.** `sizeof(__builtin_add_overflow(r++, 2, &q))` is
  accepted, and nothing is evaluated.
- **Parenthesised name.** `(__builtin_add_overflow)(a, b, &r)` is accepted,
  with the same semantics.
- **Evaluation.** Each argument is evaluated once. Their order is
  unspecified, as for a function call.

### 2.3 A declaration of the name in the source

GCC lets a unit declare these names, and then the declaration matters
(checked on GCC 15.2.0, `-O0` and `-O2`, no warning even with `-Wall`):

```c
extern bool __builtin_mul_overflow(size_t a, size_t b, size_t *res);
extern bool __builtin_add_overflow(size_t a, size_t b, size_t *res);
volatile int a = -1, b = 1; size_t r; unsigned long q;
__builtin_mul_overflow(a, b, &r);   /* without the declarations: flag 1; with: flag 0 */
__builtin_add_overflow(a, b, &q);   /* without the declarations: flag 0; with: flag 1 */
```

With a prototype in scope, GCC converts the arguments to the declared
parameter types (here `-1` becomes `SIZE_MAX`), then applies the builtin to
the converted values. A declaration without a prototype, under C17
(`-std=gnu17`: `extern _Bool __builtin_add_overflow();`), keeps the generic
semantics (`INT_MAX + 1` into `long`: flag 0, value 2147483648). Under C23,
GCC 15's default, `()` is a prototype with no parameters, and a call with
three arguments is refused ("too many arguments").

A prototype given through a typedef of a function type has the same effect
as a written one (checked: `typedef _Bool f_t(unsigned long, unsigned long,
unsigned long *); extern f_t __builtin_add_overflow;` gives flag 1 for
`-1 + 1`).

**A non-function binding of the name is called, not the builtin.** With a
function pointer named `__builtin_add_overflow` in scope, GCC calls the
pointer (checked on GCC 15.2.0, `-std=gnu17`, with `mine` a function that
stores 42 and returns 1):

```c
_Bool (*__builtin_add_overflow)(int, int, int *) = mine;
_Bool f = __builtin_add_overflow(1, 2, &r);   /* GCC: flag 1, r == 42 */
```

At file scope GCC warns ("built-in function '__builtin_add_overflow'
declared as non-function") and builds. As a local variable, or as a
parameter of the enclosing function, GCC gives no warning, and the result
is the same: the pointer is called.


## 3. Scope: the three builtins in one patch

`__builtin_sub_overflow` and `__builtin_mul_overflow` go in the same patch
as `__builtin_add_overflow`. Reasons:

1. **One definition.** GCC defines the three in the same paragraph. The
   typing rule, the refusals, the contract and the soundness argument are
   the same, with `+`, `-` or `*`. One code path takes the operator as a
   parameter. Three patches would repeat the typing and refusal code, and
   review it three times.
2. **The campaign needs mul as much as add.** `table_size()` calls
   `check_mul_overflow` first. With add alone, B0 (mul) would stay an
   assumed clause. In the kernel headers this campaign includes, the macro
   bodies that call the builtins are, by builtin: add at
   `include/linux/overflow.h:62` and `:76` and
   `include/vdso/math64.h:72`; sub at `overflow.h:108` and `:122`; mul at
   `overflow.h:154` and `:168`. The helpers built on them (`check_*_overflow`,
   `wrapping_*`, `size_mul`, `size_add`, `__overflows_type`) use all three.
3. **One stock defect.** The three generic macros of `__fc_gcc_builtins.h`
   have the same mixed-type defect (§1.2). Removing one would leave two of
   the three macros wrong.
4. **Cost.** mul adds nothing to the frontend code. Its only extra cost is
   in WP: the product `a * b` is nonlinear. That is the nature of the
   operation, and B0 already shows that SMT handles this shape (c68:
   `size_mul` 23/23).


## 4. Where the semantics lives

### 4.1 The options

**(a) A frontend rewrite into plain C.** cabs2cil replaces the call with a
statement expression that computes `x` in a wider C type `E`, compares it
with `R_MIN` and `R_MAX`, and stores the reduced value. This is the method
of 0015 for the atomics.

- *Coverage:* no C type is wider than 128 bits, so `E` cannot hold the
  exact result for `__int128` operands, which GCC accepts. (a) would have
  to refuse them.
- *Soundness:* no assumption. The semantics is that of C, and WP, Eva,
  E-ACSL and RTE all see the same code.
- *What WP sees:* for add and sub of 64-bit operands `E` is `__int128`. For
  mul of two `unsigned long` values (the `table_size` case) the product
  reaches 2^128 - 2^65 + 1, which only `unsigned __int128` holds. WP then
  translates the product as `to_uint128(a * b)`: unsigned arithmetic wraps
  unless `-warn-unsigned-overflow` is set (`plugins/wp/src/Cint.ml:389-395`).
  The solver must prove `0 <= a * b < 2^128`, a nonlinear bound, before any
  fact about `*res` follows. The reduction modulo 2^width(R) then adds a `%`
  or a conditional, and a downcast. Each `+`, `-`, `*` and `%` in `E` also
  gets its own RTE goal under `-wp-rte`. The goals are larger than the
  campaign's B0 for every call.
- *Options:* every arithmetic step must be safe under each combination of
  `-warn-signed-overflow`, `-warn-unsigned-overflow`, `-warn-signed-downcast`
  and `-warn-unsigned-downcast`. That is possible (value-preserving casts
  only, `%` with a sign fix-up), but each case adds code.
- *Maintenance:* about the size of 0015's atomic hunk (150 lines of Cabs
  construction), plus a case analysis on signedness and widths that a
  reviewer must check line by line.

**(b) A specified builtin per type combination.** The call goes to a
function declared for the combination `(OP, A, B, R)`, with an ACSL
contract. `__fc_gcc_builtins.h` already does this for its six same-type
combinations per operator.

- *Soundness:* the contract is trusted, as every libc contract is. But it
  is two lines over mathematical integers, and these two lines are GCC's
  definition (§6). No argument is converted with a loss.
- *What WP sees:* the call rule. One goal (`\valid(res)`), then the
  hypotheses `*res = to_R(a OP b)` and the flag as a range test on
  `a OP b`. There is no intermediate type, no RTE goal and no
  option-dependent wrapping. This is B0's shape.
- *Options:* the contract is in the logic, and WP translates a logic cast to
  a C integer type as a reduction (`Cint.convert`,
  `plugins/wp/src/LogicSemantics.ml:489-491`), under every `-warn-*` option.
- *Coverage:* `__int128` operands and results need nothing special.
- *Eva:* Eva reads the contract. It is sound but less precise than a body
  (§7.6).
- *Where the declarations come from:* a header cannot hold them. The
  combinations number in the thousands, and the kernel case includes no
  Frama-C header (§1.2). So the frontend must make each declaration when it
  meets the first call that needs it. Stock cabs2cil already has the
  mechanism: `setupBuiltin` and `memoBuiltin ?force_keep ?spec name proto`
  (`cabs2cil.ml:2676-2711`) declare a function once per unit, with a
  contract built by `Logic_const`, push it with `cabsPushGlobal (GFunDecl
  ...)`, and find it again with `lookupGlobalVar`. `__fc_vla_alloc` and
  `__fc_vla_free` (`cabs2cil.ml:2713-2733`) are made this way.

**(c) WP-level semantics.** WP recognises the call and gives it a meaning in
its calculus.

- The call must still pass cabs2cil. Without a declaration it gets the
  implicit prototype and the default `assigns` of §1.2, which every other
  analyser (Eva, RTE, E-ACSL, the kernel's own `assigns` checks, macsl)
  would read.
- It changes WP's calculus, the part of the patch set that is hardest to
  port across releases (0001 and 0009 to 0012 are WP patches, and three of
  them are soundness fixes).
- Rejected.

### 4.2 Decision

**(b), done in the frontend.** cabs2cil elaborates the arguments once, reads
their types, applies GCC's rules and refuses what GCC refuses. It then
turns the call into an ordinary call to a function it declares, with a
contract, for that combination (§5). The contract is the semantics, and
`-print` shows it.

The reasons, in order:

1. The goals WP produces are as small as the campaign's B0, which is known
   to prove. Under (a), the `table_size` multiplication carries a nonlinear
   range obligation through `to_uint128`.
2. The result does not depend on the `-warn-*` options, and adds no RTE goal
   that the code does not have.
3. (a) cannot cover `__int128` operands at all.
4. The trusted part is two lines of ACSL that a reviewer can compare with
   the GCC manual. Under (a), it is the frontend's case analysis.
5. It reuses existing kernel mechanisms: `memoBuiltin` for the declaration,
   with the contract built as for `__fc_vla_alloc`, and the typing of an
   unprototyped callee from its elaborated arguments, which `loopArgs`
   already does (`cabs2cil.ml:6663-6712`). The arguments follow the
   ordinary call path, so their evaluation order is the one Frama-C gives
   every call.

What (b) gives up: Eva's precision on these calls, and the property "no new
contract" that 0015 has. That rule is 0015's own, not the kernel's: stock
cabs2cil makes contracts for `__fc_vla_alloc` and `__fc_vla_free`. The
contract here is generated by a rule, not written by hand per case, and it
is tested against GCC (§8.7). B0, a hand-written assumption, was never
tested against GCC.


## 5. The patch

### 5.1 Recognition

- Only under a GCC machdep (`Machine.gccMode ()`), as 0015. Under another
  machdep nothing changes.
- A call whose function is the name `__builtin_add_overflow`,
  `__builtin_sub_overflow` or `__builtin_mul_overflow`, possibly in
  parentheses: the arm `Cabs.CALL (f, args, ghost_args)` matches
  `(stripParen f).expr_node` (`cabs2cil.ml:6370-6372`), so
  `(__builtin_add_overflow)(a, b, &r)` is recognised, as GCC accepts it.
- **Arity first.** The number of arguments is checked on the Cabs argument
  list, at recognition, before anything else: 3, or a User Error (§5.2).
  So a call with 0 or 1 argument never reaches `loopArgs`, whose `([], [])`
  case (`cabs2cil.ml:6534-6545`) would otherwise retype the placeholder of
  §5.2 and leave a call to it.
- **The name is looked up first, to refuse another binding.** At the call,
  the patch reads the environment table directly, as the arm for a
  variable does (`cabs2cil.ml:5514-5544`), not through `lookupVar`, which
  raises `Not_found` for an enumeration constant (`cabs2cil.ml:1060-1064`).
  An `EnvVar` binding gets the rule below; an `EnvEnum` binding is a User
  Error. The call gets the builtin's semantics only if the name is unbound,
  or is bound to the one accepted declaration of §5.5 (a function without
  a parameter list, return type `_Bool`, no storage class or `extern`, no
  definition). Any other binding (an object of any type, global, local or
  parameter, a function pointer among them; a function with a parameter
  list, also through a typedef; a function with another return type or
  `static`; a function definition) is a User Error (§5.5). A typedef name
  cannot reach this lookup: it lives under another key (`kindPlusName
  "type" n`), and the lexer returns a type name, so `name(...)` is never a
  `Cabs.CALL` of a `VARIABLE`; that case is closed by the refusal at the
  typedef (§5.5). This lookup is a backstop: §5.5 refuses every such
  declaration where it is made.
- **Macros.** A `#define` of one of the three names, in the source or on the
  command line (`-D`, `-cpp-extra-args`), is expanded by the preprocessor
  before cabs2cil, exactly as before GCC's parser, so both see the
  replacement and the patch is not involved. This is also why a campaign's
  existing `-D__builtin_add_overflow=...` workaround keeps working, and
  must be removed to get the new semantics.
- A use of the name that is not a call (its address, for example) is not
  rewritten. If the name is unbound it stays undeclared and gets the stock
  treatment (GCC refuses it).
- **Constant context.** In an integer constant expression or a static
  initializer, the call is still rewritten, and the stock rule for a call
  in a constant gives the error ("Call to ... in constant"), as GCC refuses
  it ("initializer element is not constant"). A test checks the message.
- **Unevaluated operand.** Inside `sizeof` or `typeof`, the call is typed
  as any call is there: its type is `_Bool`, and no code is kept. The
  declaration for the combination may still be made, which is harmless.
- **Ghost code.** A call in ghost code, or with ghost arguments, is
  refused (User Error). The declarations made by `memoBuiltin` are never
  ghost (`cabs2cil.ml:2706`), and GCC has no ghost code.

### 5.2 Single elaboration and typing

**The arguments are elaborated once.** The patch does not type the
arguments in a separate pass. It lets the ordinary call path elaborate
them (`loopArgs`, `cabs2cil.ml:6643-6655`, `doExp ... (AExp None)` on each,
with their chunks kept), as for a call to an unprototyped function. Then,
at the point where the `None, Var f` case types an unprototyped callee from
its elaborated arguments (`cabs2cil.ml:6663-6712`), a new case, for the
three names, replaces that typing:

- it reads `Cil.typeOf` of each elaborated argument, before any conversion;
- it applies the checks below;
- it gets the function of §5.3 for the combination;
- it converts each argument to the formal type, with `Cil.mkCast`. The
  conversion is an integer promotion or the identity (§5.4), so it keeps
  the value;
- it returns the chunk and the converted arguments, as the `None, Var f`
  case does, and records the chosen function (in a reference local to this
  call of `doExp`).

The callee cannot be replaced inside `loopArgs`: `f''` is bound before it,
and `pf` is made after it (`cabs2cil.ml:6747`). So the callee is set once
`loopArgs` has returned: `pf` starts as `Var chosen` instead of `f''` when
the reference is set.

The callee given to that path while the arguments are elaborated is a
placeholder `varinfo` of type `_Bool ()` (no parameter list), named with
the builtin's own name (`__builtin_add_overflow`, ...). The stock message
"Call to %a in constant." (`cabs2cil.ml:7069-7070`) prints the callee, so
in a constant context the error names the builtin, as §5.1 says. The
placeholder is not in the `reads` list of the call. It is never pushed to
the file and never entered in the environment. So no implicit
prototype is made, no temporary or local is left from a discarded pass, a
statement expression or a label in an argument is met once, and nested
builtin calls cost one elaboration each, not 2^depth.

The checks, on the unrolled types:

- **Operands `a` and `b`.** An integer type: `_Bool`, a char type, a
  standard or extended integer type, an enum, or a bit-field of one of
  these. `_BitInt` is refused (§11).
- **Result `res`.** A pointer `R *`, after array-to-pointer decay (which
  the elaboration already did), with `R` an integer type other than `_Bool`
  and other than an enum. `R` must not be `const`-qualified. It must not be
  `volatile`-qualified either: GCC accepts that, but the patch does not
  support it (§11). `restrict` on the pointer is ignored. `_Atomic` cannot
  occur: Frama-C 34.0 does not lex it (`clexer.mll` has no such keyword).
- **Arity.** Exactly 3 arguments, checked first (§5.1).

Each refusal is a User Error (`Errorloc.abort_context`), as in 0015. The
message names the builtin, the argument and the type, in GCC's words where
GCC has words:

| case | message (shape) |
|---|---|
| operand not an integer | `argument 1 in call to function '__builtin_add_overflow' does not have integral type (double)` |
| third argument not a pointer to an integer | `argument 3 in call to function '__builtin_add_overflow' does not have pointer to integral type (void *)` |
| pointer to `_Bool` | `argument 3 ... has pointer to boolean type` |
| pointer to an enum | `argument 3 ... has pointer to enumerated type (enum e *)` |
| pointer to `const` | `argument 3 ... has pointer to 'const' type ('const int *')` |
| pointer to `volatile` | `argument 3 ... has pointer to a volatile type (volatile int *): not supported by Frama-C` |
| 0, 1 or 2 arguments | `too few arguments to function '__builtin_add_overflow'` |
| 4 arguments | `too many arguments to function '__builtin_add_overflow'` |
| ghost | `__builtin_add_overflow cannot be called in ghost code` |
| a prototype of the name (§5.5) | `__builtin_add_overflow is declared with a prototype at FILE:LINE; GCC would convert the arguments to it; remove the declaration` |
| any other binding of the name (§5.5) | `__builtin_add_overflow is declared at FILE:LINE as something other than the builtin; remove the declaration` |
| a declaration of a generated name that differs (§5.6) | `__fc_add_overflow_int_int_int is declared at FILE:LINE with another type, formals or contract than Frama-C's` |
| a name with the prefix that is no combination (§5.6) | `__fc_add_overflow_int_float_int is reserved by Frama-C and is not a valid combination` |
| a definition of a generated name (§5.6) | `__fc_add_overflow_int_int_int is reserved by Frama-C and cannot be defined` |

### 5.3 The declaration made for a combination

**Canonical types.**

- `A` and `B` are `TInt k`, with `k` the integer kind of the operand's type
  after integer promotion (`Cil.integralPromotion`, ISO C 6.3.1.1; for an
  enum, its `ekind` promoted; for a bit-field, the kind
  `integralPromotion` gives from its width). Since `integralPromotion`
  returns a type of rank `int` or more unchanged (`cil.ml:5015`), with its
  typedef, qualifiers and attributes, the patch then keeps only the kind:
  no typedef, no qualifier, no attribute. `k` is one of `int`,
  `unsigned int`, `long`, `unsigned long`, `long long`,
  `unsigned long long`, `__int128`, `unsigned __int128`.
- `R` is `TInt k'`, with `k'` the kind of the unrolled pointee of `res`:
  no typedef, no qualifier (a `const` or `volatile` pointee is refused
  before, §5.2) and no attribute. `k'` may also be `char`, `signed char`,
  `unsigned char`, `short` or `unsigned short`.
- Two calls with the same kinds therefore want the same name with the same
  type, whatever the spelling of their types (`size_t`, `unsigned long`,
  `const unsigned long`).

**The declaration.** For each `(OP, A, B, R)` met in a translation unit,
the patch gets the function with `memoBuiltin` (no `force_keep`: the
function is always referenced) and, the first time, declares:

```c
/*@ requires valid_res: \valid(res);
    terminates \true;
    exits \false;
    assigns \result, *res \from a, b;
    ensures initialization: \initialized(res);
    ensures res_wrapped: *res == (R)(a OP b);
    ensures result_overflow:
      (R_MIN <= a OP b && a OP b <= R_MAX) ? \result == 0 : \result == 1;
 */
extern _Bool __fc_OPNAME_overflow_KA_KB_KR(A a, B b, R *res);
```

- `OPNAME` is `add`, `sub` or `mul`. `KA` and `KB` are among `int`, `uint`,
  `long`, `ulong`, `llong`, `ullong`, `int128` and `uint128`. `KR` is among
  those and `char`, `schar`, `uchar`, `short` and `ushort`. For example,
  `table_size` gives `__fc_mul_overflow_ulong_ulong_ulong` and
  `__fc_add_overflow_ulong_ulong_ulong` under `gcc_x86_64`.
- `_Bool` is the return type. `__FC_BOOL` of the libc is `_Bool` in C
  (`features.h:143-147`), so it is the same type as the typed builtins'.
- `R_MIN` and `R_MAX` are the decimal bounds of `R` for the current machdep
  (plain `char` follows the machdep's signedness, §7.3). They are written as
  integer literals.
- `a OP b` is ACSL arithmetic: mathematical integers, no overflow.
  `(R)(...)` is the ACSL cast of an integer to a C integer type, which ACSL
  defines as a reduction modulo 2^width(R) into the range of `R`, and which
  WP translates as `to_R` (§4.1 b).
- The flag clause has the predicate form `cond ? \result == 0 : \result ==
  1` of the 18 typed contracts of `__fc_gcc_builtins.h`, which is known to
  type and to prove. Its condition is a conjunction of two comparisons, not
  a chained relation.
- `terminates \true` and `exits \false` are explicit. Otherwise the kernel
  generates default clauses for a prototype, and c68 found that this changes
  the goals (`logs/c68/REPORT.md`, `wp-c68-sizemul-body-smoke.log`).
- **Simplification by type bounds (must).** Let `[lo, hi]` be the interval
  of `a OP b` computed from the bounds of the formal types `A` and `B` (the
  promoted types): for add `[A_MIN + B_MIN, A_MAX + B_MAX]`, for sub
  `[A_MIN - B_MAX, A_MAX - B_MIN]`, for mul the least and the greatest of
  the four corner products. The comparison `R_MIN <= a OP b` is omitted
  when `R_MIN <= lo`, and `a OP b <= R_MAX` is omitted when `hi <= R_MAX`.
  With one comparison left, the condition is that comparison. With none
  left, the flag clause is `ensures result_overflow: \result == 0;` and
  `res_wrapped` is `*res == a OP b`. Each omitted comparison holds for all
  values of `A` and `B`, so the contract is equivalent. The point is smaller
  goals: for `table_size` the flag clause becomes
  `a * b <= 18446744073709551615 ? \result == 0 : \result == 1`, without
  `0 <= a * b`, which is nonlinear.
- **How the contract is built.** It must type exactly as the text above
  would if it were written in the source. The implementer may build it with
  `Logic_const` and `Logic_utils`, as `vla_alloc_fun` does (with the
  implicit conversions of the C operands to `integer` made explicit), or
  produce the text and run it through the ACSL parser and typer that
  cabs2cil already uses for annotations. The second way makes "the contract
  printed" and "the contract used" the same by construction. The round-trip
  test of §8.6 checks either way.
- **Attributes.** `vstorage = Extern`. No `fc_missingproto`. No
  `fc_builtin` (`force_keep` is only for functions that may be unused);
  this departs from `__fc_vla_alloc`, so a test checks that `-print` shows
  the declaration with its contract, as for any declared function (§8.6).
- **Location.** `setupBuiltin` gives a declaration the location
  `Cil_builtins.builtinLoc`. The patch instead gives the declaration, and
  its contract's clauses, the location of the first call that needs it, so
  that WP's reports point at source code. (The implementer may wrap
  `setupBuiltin` or set `vdecl` and the clause locations after it.)
- **Several translation units.** Each unit makes its own declaration. The
  name, the type and the contract are the same, and
  `Logic_utils.merge_funspec` keeps one spec when `is_same_spec` holds
  (`logic_utils.ml:2058-2059`). A test checks that two units calling the
  same combination link without an error, and that the results are those
  of one unit alone (§8.6).

### 5.4 The call

The call `__builtin_OP_overflow(a, b, res)` becomes the ordinary call
`__fc_OP_overflow_KA_KB_KR(a', b', res')`, where `a'`, `b'` and `res'` are
the arguments elaborated once (§5.2) and converted to `A`, `B` and `R *`.
For the operands the conversion is the integer promotion, which keeps the
value. For `res` it is the identity up to typedefs and qualifiers of the
pointer itself, because `R` is the pointee type's kind. The arguments are
evaluated in the order Frama-C uses for every call. GCC leaves the order
unspecified, so this order is one of GCC's behaviours, and a program whose
result depends on it has unspecified behaviour under GCC too. Frama-C
treats an ordinary call the same way.

An operand that is also the target, as in the kernel's
`__overflows_type`: `check_add_overflow((x), v, &v)`, is read before the
call, because `a` and `b` are passed by value. GCC behaves the same.

### 5.5 A declaration of the generic name in the source

GCC converts the arguments to a prototype of the name that is in scope
(§2.3). So a unit that declares the name with a prototype has another
semantics, and the flag depends on the declared types. The patch could
honour that (convert to the declared types, then use the combination of
those types). It does not: that is more code and a second differential
test, for a case that real code does not have (the Linux tree declares none of
the three names).

**Decision: refuse every binding but one.** Under a GCC machdep, the only
declaration of `__builtin_add_overflow`, `__builtin_sub_overflow` or
`__builtin_mul_overflow` that is accepted is a function declaration whose
unrolled type has no parameter list and the return type `_Bool`, with no
storage class or `extern`, and with no body:
`extern _Bool __builtin_add_overflow();` (the C17 reading). A `static`
declaration is refused: GCC treats it as another function, and a call
after it does not build (checked on GCC 15.2.0: "used but never defined",
then `undefined reference`). A contract written on the accepted
declaration is not used, since calls are rewritten before it matters: the
patch warns once per name (`the contract of __builtin_add_overflow at
FILE:LINE is not used: Frama-C gives calls GCC's semantics`). Every
other declaration that binds one of the three names is a User Error, at
the declaration, whether or not the unit calls the name (messages in
§5.2):

- a function declaration whose unrolled type has a parameter list,
  written out or through a typedef of a function type (GCC converts the
  arguments to it, §2.3);
- a function declaration without a parameter list and with another return
  type (`extern int __builtin_add_overflow();`: GCC warns and the call does
  not link), or with the storage class `static`;
- a definition of the name, old style or prototyped;
- an object of any type with that name: a global, a local or a parameter
  (a function pointer of that name is called by GCC, §2.3; an `int` cannot
  be called, but refusing every object is simpler than sorting them);
- a typedef name or an enumeration constant with that name.

The check is made on every path of cabs2cil that binds a name in the
ordinary namespace: global declarations and definitions (the name of a
function being defined among them), local declarations (a local `extern`
declaration takes another path than a global one), formals, typedefs,
enumerators, and ghost declarations (a ghost variable or ghost function,
which lives in the ghost environment), refused by the same rule even
though a call in ghost code is already refused (§5.1). Labels and
struct, union and enum tags are in other namespaces and need no check. At
the call, the lookup of §5.1 applies the same rule as a backstop.

This holds at file scope and at block scope. GCC honours a block-scope
prototype inside its block only (checked on GCC 15.2.0: with
`{ extern _Bool __builtin_add_overflow(unsigned long, unsigned long,
unsigned long *); ... }`, `-1 + 1` into `unsigned long` gives flag 1 in the
block and flag 0 after it). cabs2cil handles a local `extern` declaration
on another path than a global one, and the check must be on both.

The accepted declaration (`TFun` with no argument list and return type
`_Bool`) has no effect, which is GCC's C17 behaviour for it. One case
remains where the patch accepts code GCC does not build: under C23, GCC
reads `()` as an empty parameter list and refuses a three-argument call
after that declaration ("too many arguments ... expected 0, have 3"). The
patch does not follow the language standard here. That is harmless:
code that GCC does not build does not run (§6 point 9).

**The campaign's B0** is a prototype of `__builtin_mul_overflow`
(`(size_t, size_t, size_t *)`) with a contract. With 0016 it is refused,
and the campaign must delete it. In that unit, every call passes
`(size_t, size_t, size_t *)` (the comment of `c68-tcb.h` lists them), so
GCC's semantics is the same with or without the prototype, and deleting it
changes nothing in what GCC computes.

### 5.6 A declaration of a generated name in the source

The names that start with `__fc_add_overflow_`, `__fc_sub_overflow_` and
`__fc_mul_overflow_` belong to Frama-C (`__fc_` is reserved for it). A
source declaration of such a name would otherwise be found by
`memoBuiltin`'s lookup and its contract would be used, or merged by the
link step into the contract another unit uses (`merge_funspec` keeps both
sets of clauses when they differ, `logic_utils.ml:2058-2090`). The patch
must not trust it.

**The check.** Under a GCC machdep, in every unit, whether or not the unit
calls a builtin, every declaration in the source (file scope or block
scope) whose name starts with one of the three prefixes is checked when
cabs2cil processes it:

1. The name must decode to a combination: `__fc_OPNAME_overflow_KA_KB_KR`
   with `OPNAME`, `KA`, `KB` and `KR` among the names of §5.3, and `KA`,
   `KB` among the promoted kinds. Otherwise it is a User Error.
2. It must be a declaration, not a definition. A definition (a body) is a
   User Error, even with the right contract: its body would be checked
   against the contract, but other units would not see it.
3. Its type must be the canonical type for that combination
   (`Cil_datatype.Typ.equal`, after `unroll`).
4. Its formals must be named `a`, `b` and `res`, in that order. The
   comparison of contracts is by the names of the logic variables
   (`Logic_utils.is_same_spec`, `logic_utils.ml:784-787`, `:1069-1082`),
   and the equality of types is not relied on for parameter names. Without
   this rule, `extern _Bool __fc_sub_overflow_int_int_int(int b, int a, int
   *res);` with the generated contract text would compare equal and
   compute `b - a`.
5. Its contract must be equal (`is_same_spec`) to the expected one, which
   the patch rebuilds from the decoded name over the formals of the
   declaration being checked.

A declaration that fails 3, 4 or 5 is a User Error (messages in §5.2). A
declaration that passes is equal to what the patch would make: this is the
case of a file printed by `frama-c -print -ocode` and parsed again. When
`memoBuiltin` then finds it, the call uses it. A declaration that comes
after the first call in the same unit goes through the same check; inside
one unit it is cabs2cil's redeclaration path that merges it
(`merge_funspec`, called at `cabs2cil.ml:8630` and `:9401`), not the link
step. Since every source declaration is checked in every unit, no contract
other than the generated one can reach a generated name, in one unit or
after the link. Tests in §8.6.

### 5.7 `share/libc/__fc_gcc_builtins.h`

- Delete the three `#define __builtin_{add,sub,mul}_overflow` macros and
  their "NB: ... we assume that this is not the case" comments (34.0 lines
  84-95, 151-162 and 218-229). The preprocessor expands a macro before
  cabs2cil sees the name, so with the macros in place the new path would
  never be reached by a unit that includes the libc.
- Keep the 18 typed builtins (`__builtin_sadd_overflow` to
  `__builtin_umulll_overflow`) and their contracts. They are GCC builtins of
  their own, with fixed types, and their contracts are exact for those
  types.
- For a program that calls the generic name with three equal types from the
  six of the macros, the result is the same before and after: the new
  contract is equivalent to the old typed one. The mixed and narrow cases
  were wrong or refused, and now follow GCC.
- Under a non-GCC machdep the header is not included (`machdep.ml:684-685`),
  so the deletion changes nothing there.

### 5.8 What WP sees for `table_size`

Under `gcc_x86_64`, the first condition of `table_size` becomes
`__fc_mul_overflow_ulong_ulong_ulong(len, el_size, & size)`. At the call,
WP has one goal, `\valid(&size)`, which Qed should close for a local.
**Expected** hypotheses after the call (the exact printing of WP may
differ):

```
size_1 = to_uint64(len * el_size)
(len * el_size <= 18446744073709551615 -> r_1 = 0) /\ (len * el_size > 18446744073709551615 -> r_1 = 1)
```

The add call gives the same with `size_1 + 12`. This is the shape of B0,
plus the B1 clause the campaign could not add. The `ALIGN(size, 8)` that
follows (`((size) + 7) & ~7`) is bitwise arithmetic that this patch does
not touch (§8.5).


## 6. Soundness argument

Claim: for every call the patch accepts, made by a caller that satisfies
`\valid(res)`, each execution that the contract allows is the execution GCC
defines, and the contract allows that execution.

1. **The operands.** GCC uses the values of `a` and `b` (no prototype of the
   name is in scope: §5.5 refuses one). The formals have the promoted kinds,
   and integer promotion preserves every value (ISO C 6.3.1.1). In ACSL, `a`
   and `b` in the contract are those values as mathematical integers. So
   `a OP b` in the contract is GCC's infinite-precision result `x`.
2. **The store.** GCC stores `x` cast to `R`, that is, reduced modulo
   2^width(R) into the range of `R` (§2.1). The ACSL cast `(R)(x)` of an
   integer is defined the same way, and WP translates it as `to_R(x)` with
   the machdep's width and signedness. So `res_wrapped` is GCC's store.
3. **The flag.** GCC returns false exactly when the stored value equals `x`.
   The reduction is the identity on `[R_MIN, R_MAX]` and changes every value
   outside it, so this happens exactly when `R_MIN <= x <= R_MAX`. That is
   `result_overflow`, with false as 0 and true as 1 (`_Bool`).
4. **The simplification of §5.3** omits only comparisons that hold for
   every value of `A` and `B`, so it gives an equivalent formula.
5. **The frame.** GCC writes `*res` and nothing else. `assigns \result,
   *res \from a, b` says the same. `\initialized(res)` holds after a store.
6. **The precondition.** `\valid(res)`: GCC writes through `res`, and a
   write through an invalid pointer is undefined. Requiring it adds a goal
   that the C program must meet anyway, and a test checks that the goal is
   really there (§8.3).
7. **Termination.** The builtin always returns (`terminates \true`,
   `exits \false`).
8. **Satisfiable.** For every `a`, `b` and valid `res`, the values
   `*res = (R)(x)` and the flag of point 3 meet every clause, so the
   contract is not contradictory. The `\false` probes and the smoke tests of
   §8.3 check this at the call sites of the tests.
9. **The typing matches GCC's.** What the patch accepts is a subset of what
   GCC 15.2 accepts (§2.2, §5.2): integer operands other than `_BitInt`, and
   a pointer to a non-const, non-volatile integer type other than `_Bool`
   and enum. Everything else is refused with a User Error, never accepted
   silently. `_Atomic` cannot reach the patch (not lexed). The patch refuses
   more than GCC 15.2 in three cases: a `volatile` pointee, `_BitInt`, and a
   prototype of the name (§5.5). It refuses one case that an older GCC may
   accept: a `const` pointee (§12). It refuses every binding of the name
   but `_Bool name()` (§5.5), some of which GCC builds with another meaning
   (a prototype, a function pointer) and some of which it does not build.
   It accepts one case that GCC does not build: under C23, a
   three-argument call after `_Bool name();` (§5.5). Code that GCC does
   not build does not run, so this is harmless.
10. **Order of evaluation.** See §5.4: one of GCC's orders, as for every
    call in Frama-C. Each argument is elaborated, so evaluated, once (§5.2).
11. **No other path.** Under a GCC machdep, the generic names reach cabs2cil
    only as calls handled here, and at each such call the name is bound to
    nothing else: the libc macros are gone (§5.7), and every binding of a
    name other than `_Bool name()` is refused, at file scope, at block
    scope and as a parameter, both where it is declared and at the call
    (§5.1, §5.5). The accepted declaration has no effect, as under GCC
    C17.
12. **No other contract.** A generated name gets only the generated
    contract: every source declaration of a reserved name, in every unit, is
    checked (valid combination, no body, canonical type, formals `a`, `b`,
    `res`, equal contract) and refused if it differs (§5.6).

The trusted part is therefore: the contract template of §5.3, the bounds
`R_MIN` and `R_MAX` from the machdep, and the choice of `A`, `B` and `R`.
The differential grid (§8.7) tests all three against GCC itself.


## 7. Interactions

### 7.1 The other awp patches

- **0015** edits the same function (`doExp`, the `Cabs.CALL` arms). 0016 is
  generated on the tree with 0001-0015 applied, and `apply.sh --check`
  checks it on top of 0015, as it checks 0015 on top of 0013. The comment of
  `apply.sh` that lists these chains gains "0016 on 0015". The two patches
  handle disjoint names. 0015's atomic arm comes before the `Cabs.CALL (f,
  ...)` arm. 0016 works inside that arm and in `loopArgs`.
- **0013** marks the statements that evaluate an `if` condition
  (`fc_condition`). The calls of `table_size` are in such a condition, and
  they are direct calls, so `calls` annotations do not concern them. The
  reduced `table_size` test runs on the full patch set, so it covers the
  combination.
- **0008, 0012** (indirect calls, `\valid_function`): none. The new calls
  are direct.
- **0009, 0010** (RefUsage): `&size` passed to the new function makes
  `size` by-address in the caller, as for any call that takes an address.
  That is the stock rule.
- **0011** (`void *` stride), **0014** (`strndup`), **0001**, **0002**:
  none.
- **`wp-cbits-bound-lemmas`**: none for the builtins. It may help with the
  `ALIGN` that follows in `table_size` (§8.5).
- **macsl**: the new calls are calls to a declared function with an
  `assigns` clause, as libc calls are. The macsl runs of the campaign must
  still parse and instrument a unit with these calls (§8.6).
- **`framac-identity.sh`**: the patch-set digest covers `0*.patch`, so the
  identity of every build changes. Projects and SDKs built before 0016 show
  `DIRTY` until they are rebuilt. The `patched-sources` check of the SDK
  tests gains a test that the installed `__fc_gcc_builtins.h` has no
  `#define __builtin_add_overflow` (§8.6), as it tests `land_le_l` for
  `cbits.mlw`.

### 7.2 `-warn-signed-overflow`, `-warn-unsigned-overflow`, the downcast options

The semantics is in the contract, over mathematical integers. No C
arithmetic and no C cast is evaluated for the builtin (the promotions of the
operands are upcasts, which WP translates without a wrapper,
`CodeSemantics.ml:240`), so these options do not change the goals of a
call. Neither the RTE plugin nor `-wp-rte` adds an overflow or downcast
goal for it. A test runs the positives with the four `-warn-*` options set,
and with `-no-warn-signed-overflow`, and requires the same results (§8.6).

### 7.3 The kernel's dialect: `-fno-strict-overflow` (L38), `-funsigned-char`

`design/learnings-from-apparmor.md` L38 (branch
`design/learnings-from-apparmor` of `/home/fabrice/git/awp`, commit
`8845acb`) notes that the kernel is built with `-fno-strict-overflow`,
which makes signed overflow wrap, while WP checks ISO C. The overflow
builtins are outside that question: GCC defines them for all values
whatever the flags. The kernel uses them, through `check_*_overflow`,
`wrapping_*`, `size_mul` and `size_add`, precisely to get defined wrapping
without depending on the dialect. With this patch, code that wraps through
these helpers proves under the default `-warn-signed-overflow`. L38's
dialect mapping then concerns only plain `+`, `-` and `*` on signed types
(such as `__refcount_add`'s), which this patch does not change.

The kernel is also built with `-funsigned-char`, while `gcc_x86_64` has a
signed plain `char`. A builtin call with a plain `char *` result in kernel
code then gets the bounds `-128..127` from the machdep, and GCC uses
`0..255`. This is a machdep question, not this patch's, and it concerns
every use of plain `char` in WP, not only this one. It belongs with L38's
mapping of the build flags to Frama-C options.

### 7.4 Memory models: `Typed`, `Typed+cast`, `Bytes`

The contract writes and reads `*res` at type `R`, through the pointer the
caller passes. In the ordinary case (`&size`, with `size` of type `R`) the
three models treat it as any callee that `assigns *res`. When the caller
casts the pointer (`(R *)&x` with `x` of another type), that is the caller's
cast, and each model treats it as it treats such a cast for any call. The
patch adds a pointer cast of its own in one case only: when the pointee
carries an attribute other than `const` and `volatile` (which are refused),
such as `aligned`, the argument is converted from that pointer type to the
bare `R *` (§5.3). WP's object for an integer pointee depends on the
integer kind only (`Ctypes.object_of` maps `TInt i` to `C_int (c_int i)`
whatever the attributes, `plugins/wp/src/ctypes.ml:281-283`). **Expected**
from that: this cast is the identity in the three models. Whether each
model's pointer cast compares pointees only through `object_of` was not
read, so this is a prediction. The `c_*` test with an `aligned` typedef as
pointee (§8.3) is the check: as a constant fact it is a gate in every
configuration of §8.1 (§10 criterion 3), so it runs, and must prove, under
`Typed`, `Typed+cast` and `Bytes`. The positives run under the
three models (§8.6). `Bytes` also tracks `\initialized(res)`.

### 7.5 RTE, and goal counts

`-wp-rte` and the RTE plugin generate for the call what they generate for
any call: nothing for the call itself, and the RTE goals of the argument
expressions (the same as before the patch, or as for an ordinary call). WP
adds the call's precondition `valid_res`.

**Count rule.** Each call site of a builtin adds exactly one goal per WP
run: its `valid_res` precondition. Under the stock implicit prototype
there was none. The caller's other goals (`assigns`, `\initialized`, RTE)
are those of an ordinary call to a function with this contract.
Campaigns that compare totals across this change must add one goal per
call site analysed.

### 7.6 Eva

Eva reads the contract. It is sound. For singleton arguments Eva should
evaluate the logic cast and the conditional exactly. For ranges it may
return the whole range of `R` for `*res` and `{0, 1}` for the flag. A
builtin for Eva would be more precise. It is out of scope: awp's campaigns
do not use Eva.

### 7.7 Upgrades

The patch is one case in the `Cabs.CALL` arm (recognition and the
placeholder), one case in `loopArgs` (typing and replacement), a helper for
the contract and the check of §5.6, the check of declarations (§5.5), and
the deletion in the libc header. The risks at the next Frama-C release are
the names of the kernel's logic builders (34.0 renamed several modules,
`design/frama-c-34-plan.md` §1.2), `memoBuiltin`'s signature, and the lines
around `loopArgs`. The drop condition (§9.1) is checked with the draft's
reproducers.


## 8. Tests

### 8.1 Conventions

- **Configurations.** The *default configuration* is the SDK's command line
  (`sdks/frama-c-sdk/tests/run.sh`): `frama-c -wp -wp-rte -wp-timeout 10
  -wp-cache none -wp-prover alt-ergo,z3`, `-machdep gcc_x86_64`, the
  default model (`Typed`) and the default options. The *other
  configurations* are each of: `-machdep gcc_x86_32`; `-wp-model
  typed+cast`; `-wp-model bytes`; the four `-warn-*` options set; and
  `-no-warn-signed-overflow`. Each other configuration changes one thing
  from the default one.
- **Function names.** In the test files, `c_*` functions use constants only
  (Qed is expected to close them), `s_*` functions are symbolic, `n_*`
  functions hold a false claim, and `t_*` functions are the true twins of
  the `n_*` ones.
- **Helpers.** `patch_proved` and `patch_unproved` as they are. A new helper
  `patch_refused <check> <message regex> <frama-c arguments>` passes only if
  frama-c exits non-zero with a User Error whose text matches, with no
  internal error and no backtrace. A new helper
  `patch_unproved_twin <check> <false goal> <true goal> <args>` passes only
  if, in the same run, the false goal is unproved and the true goal is
  proved. It is used for every false claim, so that "unproved" cannot come
  from a broken contract, a parse error or a timeout of the whole run.
- **Places.** The files go in `sdks/frama-c-sdk/tests/cases/patches/`. The
  checks go in `run.sh` and in the table of `sdks/frama-c-sdk/tests/README.md`,
  with names starting `patch-0016-`. The grid generator goes in
  `sdks/frama-c-sdk/tests/grid/p0016_grid.py` (§8.7).

### 8.2 The reproducers of the draft

| file | content | stock 34.0 (to record in the draft) | patched |
|---|---|---|---|
| `p0016a.c` | no libc include. `typedef unsigned long size_t; size_t f(void) { size_t s = 5; __builtin_add_overflow(1UL, 2UL, &s); return s; }` with `ensures sum: \result == 3;` | expected: `sum` unproved (`*res` havocked by the default `assigns`); `/* missing proto */` in `-print` | `sum` proved (missing feature) |
| `p0016b.c` | the `mixed.c` of §1.2 (`#include <limits.h>`, `int` + `int` into `long`), with `ensures wrong_flag: \result == 1;` and its twin `ensures right_flag: \result == 0;` in a second function | expected: `wrong_flag` proved, `right_flag` unproved, under `Typed` and `Typed+cast` (both recorded); `incompatible-types-call` warning | `wrong_flag` unproved, `right_flag` proved (soundness) |
| `p0016c.c` | `#include <limits.h>`, `int r; return __builtin_sub_overflow(0u, 1u, &r);`, with `wrong_flag: \result == 1` and the twin `right_flag: \result == 0 && r == -1` | expected: `wrong_flag` proved (dispatch to `__builtin_usub_overflow`) | `wrong_flag` unproved, `right_flag` proved |

`p0016a.c` is also the kernel case of the campaign: no Frama-C header is
included.

### 8.3 Positives

`p0016pos.c` (no libc include, so the kernel case), one function per fact,
each with `assigns` and `ensures` clauses on the flag and the stored value.

Constant (`c_*`):

- **boundaries, int:** `INT_MAX + 0` into `int`: flag 0, `r == INT_MAX`;
  `INT_MAX + 1`: flag 1, `r == INT_MIN`; `INT_MIN - 1`: flag 1,
  `r == INT_MAX`; `INT_MIN * -1`: flag 1, `r == INT_MIN`.
- **mixed signedness:** `-1 + 0u` into `unsigned`: flag 1, `r == UINT_MAX`;
  `0u - 1u` into `int`: flag 0, `r == -1`; `UINT_MAX + 1u` into `long`:
  flag 0, `r == 4294967296`.
- **mixed widths:** `300 + 0` into `unsigned char`: flag 1, `r == 44`.
- **narrow, enum and bit-field operands:** `_Bool` (1) + `INT_MAX` into
  `int`: flag 1; an enum constant + `int`; `unsigned char` 255 ×
  `unsigned char` 255 into `unsigned short`: flag 0, `r == 65025`; a
  bit-field `unsigned x:3` and a bit-field `long long y:40` operand.
- **64-bit:** `(1UL << 32) * (1UL << 32)` into `unsigned long`: flag 1,
  `r == 0`; `LONG_MIN - 1` into `long`: flag 1, `r == LONG_MAX`;
  `LONG_MIN * -1` into `unsigned long`: flag 0, `r == 2^63`.
- **128-bit:** one `__int128` operand case and one `unsigned __int128`
  result case.
- **parenthesised name:** `(__builtin_add_overflow)(1, 2, &r)`: flag 0,
  `r == 3`.
- **pointee with an attribute:** `typedef unsigned long aul
  __attribute__((aligned(16))); aul r;` and `__builtin_add_overflow(1UL,
  2UL, &r)`: flag 0, `r == 3` (§7.4).

Symbolic (`s_*`):

- `int` + `int` into `long`, for all `a`, `b`: flag 0 and `r == a + b`.
- `unsigned long` + `unsigned long` into `int`: flag 1 exactly when
  `a + b > INT_MAX`.
- **the contract form of B0** (`s_b0_form`): for all `unsigned long a,
  b`: `*r == (unsigned long)(a * b)`, `a * b <= 18446744073709551615 ==>
  *r == a * b`, and `\result == 1 <==> a * b > 18446744073709551615`.
  These are the forms the contract gives, and the form `table_size` needs.
- **the `%` form of B0** (`s_b0_mod`): for all `unsigned long a, b`:
  `*r == (a * b) % 18446744073709551616`. B0 gave this form as a
  hypothesis, so c68's 23/23 does not show that the provers link it to
  `to_uint64(a * b)` on a nonlinear term. Its gate has a stated way out
  (§10 criterion 4).
- **sub, symbolic:** `unsigned` − `unsigned` into `long`: flag 0 and
  `r == a - b`.
- **aliasing:** `v = 7; check_add_overflow(x, v, &v)` written out as in
  `__overflows_type`: the stored value is `x + 7` (the old `v`).
- **the kernel helpers** copied from `include/linux/overflow.h`:
  `wrapping_add(int, a, b)` equals `(int)(a + b)`, `size_mul`'s saturation,
  and `__must_check_overflow` around a call.

Single evaluation (`p0016eval.c`, constant and symbolic):

- an operand with a side effect: `__builtin_add_overflow(i++, 1, &r)`,
  then `i == \old(i) + 1` and `r == \old(i) + 1`;
- an operand that is a call, as `include/vdso/math64.h:72`:
  `__builtin_add_overflow(mul_u32_u32(x, y), b, &ret)` with a specified
  `mul_u32_u32`;
- an operand that is a statement expression with a local declaration:
  `({ int t = x; t + 1; })`;
- a nested builtin call as an operand:
  `__builtin_add_overflow(__builtin_mul_overflow(a, b, &p), 1, &q)`;
- the unevaluated case `c_sizeof` (§8.6);
- `-print` of this file shows each argument expression once, no
  `/* missing proto */`, no implicit declaration of any name, and no
  declaration of the placeholder.

Termination clauses: a caller `t_term` with `terminates \true; exits \false;
assigns *r;` that calls each builtin once. Its goals are proved, and the log
has no "generating default" message (`populate_spec`) for any
`__fc_*_overflow_*` name. A missing `terminates` or `exits` clause in the
generated contract shows there.

### 8.4 False claims, invalid pointers, non-vacuity

`p0016neg.c`. Each `n_*` claim is checked with `patch_unproved_twin`,
against the `t_*` twin named here, in the same file and the same run:

| false claim (`n_*`) | true twin (`t_*`) |
|---|---|
| `INT_MAX + 1` into `int`, flag 0 | the same call, flag 1 |
| `INT_MAX + 1` into `int`, `r == INT_MAX + 1` (the unwrapped value, which ACSL can state) | `r == INT_MIN` |
| `0u - 1u` into `int`, flag 1 (the stock dispatch answer) | flag 0 |
| `int` + `int` into `long`, flag 1 for symbolic `a`, `b` (the stock answer of §1.2) | flag 0 |
| symbolic `unsigned long` add, `r == a + b` without a bound (the wrap is lost) | `r == (a + b) % 2^64` |
| symbolic `unsigned long` mul, flag 0 (overflow ignored) | flag 1 exactly when `a * b > ULONG_MAX` |
| `5u - 7u` into `unsigned`, `r == -2` (sub, stored value) | `r == 4294967294` |
| `65536 * 65536` into `int`, `r == 4294967296` (mul, stored value) | `r == 0` |
| the frame: `s = 5; t = 9; __builtin_add_overflow(1, 2, &s);` claimed `s == 5` | `s == 3 && t == 9` |

Invalid pointers (in `p0016neg.c`):

- `n_ptr_any(int *p) { return __builtin_add_overflow(1, 2, p); }` with no
  precondition: the goal of the call's `valid_res` (named
  `typed_n_ptr_any_call___fc_add_overflow_int_int_int_requires_valid_res`
  or whatever name WP gives that goal) is unproved. Twin: `t_ptr_any`, the same body
  with `requires \valid(p);`, proved.
- `n_ptr_null(void) { return __builtin_add_overflow(1, 2, (int *)0); }`:
  `valid_res` unproved. Twin: the same call on `&local`, proved.

Non-vacuity:

- `ensures \false` on a function that calls each of the three builtins
  once, on symbolic arguments: unproved. Its twin with `ensures \true` is
  proved.
- `-wp-smoke-tests` on `p0016pos.c` and `p0016ts.c`: no goal is `Doomed`,
  and every smoke goal is "passed" (unproved `\false`).

### 8.5 The reduced `table_size` (the campaign's need)

`p0016ts.c`, without libc, with the kernel's own definitions copied:
`struct table_header` (12 bytes: two `u16`, two `u32`, a flexible
`char td_data[]`), `check_mul_overflow` and `check_add_overflow` as macros
over the builtins, `__must_check_overflow`, and `SIZE_MAX`.

```c
/*@ logic integer ts_raw(integer len, integer el) =
      len * el + 12 > 18446744073709551615 - 7 ? 0 : len * el + 12;
    logic integer ts(integer len, integer el) =
      len * el + 12 > 18446744073709551615 - 7 ? 0 : ((len * el + 12 + 7) / 8) * 8;
*/
```

(Under `gcc_x86_32` the constant is `4294967295`, chosen by `#if`.)

- **`s_table_bytes`**: the body of `table_size` with `return size;` in
  place of `return ALIGN(size, 8);`, and `ensures \result == ts_raw(len,
  el_size);`. This is the part the builtins decide: both overflow checks,
  the `SIZE_MAX - 7` test and the exact value.
- **`table_size`**: the kernel body, with `ALIGN(size, 8)` expanded as
  `(((size) + (7)) & ~(size_t)(7))`, and `ensures \result == ts(len,
  el_size);` (the campaign's `c72d_ts`). Informative: the bitwise `& ~7` is
  outside this patch, and stock WP may not link it to `/ 8 * 8`. If it is
  not proved, the campaign's next lever is a lemma on `ALIGN`, not this
  patch.
- **`n_table_bytes`**: `ensures \result == len * el_size + 12;` (no overflow
  case), with `s_table_bytes` as its twin.

### 8.6 Refusals, options, models, declarations

- **Refusals** (`p0016err.c`, one case per `-cpp-extra-args=-DCASE=n`, each
  a `patch_refused` check with the message of §5.2): `double` operand,
  pointer operand, struct operand, `_Bool *` result, `enum e *` result,
  `const int *` result, `volatile int *` result, `int` (non-pointer) result,
  `void *` result, 0, 1, 2 and 4 arguments, a call in ghost code, a call in
  a file-scope initializer ("Call to __builtin_add_overflow in constant"). The draft records
  what stock does with each.
- **`sizeof`**: in `p0016eval.c`, the `c_*` fact `c_sizeof`:
  `sizeof(__builtin_add_overflow(i++, 2, &q))` parses, its value is
  `sizeof(_Bool)`, and `i` is unchanged.
- **Options**: `p0016pos.c` and `p0016ts.c` in each other configuration of
  §8.1. With `-wp-report-json`, no goal of a function whose only arithmetic
  is a builtin call is an RTE goal of kind `signed_overflow`,
  `unsigned_overflow`, `signed_downcast` or `unsigned_downcast` (the
  `_assert_rte_<kind>` part of the goal name).
- **No implicit declaration**: `p0016pos.c`, `p0016eval.c` and `p0016ts.c`
  parse with `-kernel-warn-key typing:implicit-function-declaration=error`,
  as 0015 was verified.
- **A prototype of the name** (`p0016redecl.c`, cases by `-DCASE`): the
  campaign's B0 prototype `extern _Bool __builtin_mul_overflow(unsigned
  long a, unsigned long b, unsigned long *res);` with its contract, then a
  call: refused, with the message of §5.2; the same for add and sub; the
  same prototype at block scope, inside a function body: refused; the
  same prototype through `typedef _Bool f_t(unsigned long, unsigned long,
  unsigned long *); extern f_t __builtin_add_overflow;`: refused; a
  definition of the name, old style and prototyped: refused; a function
  pointer `_Bool (*__builtin_add_overflow)(int, int, int *) = mine;` at
  file scope, as a local, and as a parameter, each followed by a call:
  refused (GCC calls the pointer, §2.3); `int __builtin_add_overflow;`:
  refused; `extern int __builtin_add_overflow();`: refused; `static _Bool
  __builtin_add_overflow();`: refused; a ghost variable named
  `__builtin_add_overflow`: refused; a typedef name and an enumeration
  constant named `__builtin_add_overflow`: refused; the accepted
  declaration with a contract: accepted, with the "not used" warning; a
  declaration `extern _Bool __builtin_add_overflow();`, then `INT_MAX + 1`
  into `long`: accepted, flag 0 and `r == 2147483648` proved (GCC's C17
  result, checked in §2.3).
- **A declaration of a generated name** (`p0016fcname.c`, cases by
  `-DCASE`): `extern _Bool __fc_add_overflow_int_int_int(int a, int b, int
  *res);` with `ensures \result == 0;`, before a call that overflows:
  refused. The same declaration after the call: refused. The same
  declaration at block scope: refused. `extern _Bool
  __fc_sub_overflow_int_int_int(int b, int a, int *res);` with the
  generated contract text (formals swapped): refused. A name that is no
  combination (`__fc_add_overflow_int_float_int`): refused. A definition
  of `__fc_add_overflow_int_int_int` with the generated contract and a
  correct body: refused. A declaration equal to the generated one (copied
  from `-print`): accepted, and the overflowing call proves flag 1.
- **A wrong declaration in a unit with no call** (`p0016fcname_tu1.c` calls
  `__builtin_add_overflow(INT_MAX, 1, &r)`, `p0016fcname_tu2.c` calls no
  builtin and declares `__fc_add_overflow_int_int_int` with `ensures
  \result == 0;`): the run is refused at unit 2, so no merged contract
  reaches unit 1.
- **Round trip**: `frama-c p0016pos.c -print -ocode out.c`, then `frama-c
  out.c -wp ...`: accepted (the declarations are equal to the generated
  ones, §5.6), and the same goals proved.
- **Two units** (`p0016tu1.c`, `p0016tu2.c`, each calling
  `__builtin_add_overflow` on `(unsigned long, unsigned long, unsigned long
  *)`): frama-c links them with no error and no merge warning, `-print`
  shows one declaration of `__fc_add_overflow_ulong_ulong_ulong` with one
  copy of each clause, and the facts of both units prove.
- **Canonical types**: one unit calls with `size_t` operands and result,
  then with `unsigned long` ones, then with a `const unsigned long`
  operand: `-print` shows one declaration, `__fc_add_overflow_ulong_ulong_ulong`.
- **`-print` content**: for `p0016ts.c`, `-print` shows the two
  declarations with their contracts and no `missing proto`.
- **`patched-sources`**: the installed `__fc_gcc_builtins.h` contains
  `__builtin_sadd_overflow` and no `#define __builtin_add_overflow`.
- **macsl**: `p0016ts.c` with `-load-module "$FRAMA_C_SDK_MACSL" -macsl
  -macsl-print` (the form of the campaign's runs) parses and prints the unit
  with no error.

### 8.7 Differential grid against GCC

The main test of the trusted part. A generator
(`sdks/frama-c-sdk/tests/grid/p0016_grid.py`, under the `make lint` rules
if that directory is linted) writes, for each case:

- a line of an oracle C program, compiled by GCC and run, that prints the
  flag and the stored value of the real builtin;
- a function `c_grid_<n>` whose contract states those values, for WP to
  prove (no `-wp-rte`: three goals per case, `valid_res` and the two
  `ensures`).

Types: the operand list `O` is `_Bool`, `char`, `signed char`,
`unsigned char`, `short`, `unsigned short`, `int`, `unsigned`, `long`,
`unsigned long`, `long long`, `unsigned long long` (12 types). The result
list `Rl` is `O` without `_Bool` (11 types). For a type `T`, `lo_T` and
`hi_T` are its bounds and `V_T` is the set `{lo_T, lo_T + 1, -1, 0, 1,
hi_T - 1, hi_T}` restricted to the range of `T` (at most 7 values).

The grid has three parts:

| part | content | cases |
|---|---|---|
| T | every operator, every `A` and `B` in `O`, every `R` in `Rl`, and 6 value pairs: the four corners `(lo_A, lo_B)`, `(lo_A, hi_B)`, `(hi_A, lo_B)`, `(hi_A, hi_B)`, then `(0, 0)` and `(1, 1)` | 3 × 12 × 12 × 11 × 6 = 28 512 |
| V | every operator, 12 fixed triples (`int,int,int`, `unsigned,unsigned,unsigned`, `int,unsigned,int`, `unsigned,int,unsigned`, `long,long,long`, `unsigned long,unsigned long,unsigned long`, `long,unsigned long,long`, `unsigned long,long,unsigned long`, `int,int,long`, `unsigned,unsigned,int`, `short,unsigned char,char`, `long long,unsigned long long,unsigned`), every pair of `V_A × V_B` (`V_T` has 7 values for a signed type and 4 for an unsigned one, so 363 pairs over the 12 triples) | 3 × 363 = 1 089 |
| X | every operator, 10 extra triples: four 128-bit ones (`__int128,long,long`, `long,long,unsigned __int128`, `__int128,__int128,__int128`, `unsigned __int128,unsigned __int128,unsigned __int128`) and six others, written as `A,B,R` (`enum e,int,int`, `enum e,int,unsigned char`, `unsigned:3,int,int`, `unsigned:3,int,long`, `long long:40,long long,int`, `long long:40,long long,long`, with `enum e { E_LO = -5, E_MID = 0, E_HI = 300 }`), the 6 pairs of part T | 3 × 10 × 6 = 180 |

Total: **29 781 cases** under `gcc_x86_64`. Under `gcc_x86_32` the four
128-bit triples of part X are left out (`gcc -m32` has no `__int128`), so
the total is 29 781 − 72 = **29 709 cases**. The generator prints the total
of a run, and it must equal the number of grid functions WP reports.

For the operands of part X, `lo` and `hi` are: for `enum e`, its least and
greatest enumerator (-5 and 300); for a bit-field, the bounds of its width
(`unsigned:3`: 0 and 7; `long long:40`: -2^39 and 2^39 - 1); for the
128-bit types, their bounds. In every part, pairs that coincide (for
`_Bool` and for an unsigned type, `(lo, lo)` is `(0, 0)`, and `(1, 1)` may
equal a corner) are kept as separate cases, so that the totals stay as
computed.

- **Oracle.** Under `gcc_x86_64` the oracle is GCC itself (the version is
  recorded). Under `gcc_x86_32` the oracle is `gcc -m32`, required: if the
  host has no 32-bit multilib, the `gcc_x86_32` grid is not run, and the
  record says so. A Python computation of the formula of §2.1 is not an
  oracle (it is the contract restated) and does not count as a
  differential run.
- **Split and bound.** One C file per `(OP, R)`: 33 files for parts T and
  V, plus one per operator for part X. A file of part T has 12 × 12 × 6 = 864
  cases, plus the part V cases of its `(OP, R)` (at most 126, for `long`), so at
  most 990 cases and 2 970 goals. Each
  file is one frama-c run with `-wp-par 1`, inside `systemd-run --user
  --scope -p MemoryMax=1536M -p MemorySwapMax=0`, with a wall-clock limit of
  15 minutes per file. A file that exceeds the memory or the time limit
  fails the grid.
- **What it tests.** The grid has constants only, so Qed is expected to
  fold everything: it tests the frontend's choices (`A`, `B`, `R`, the
  bounds, the template) against GCC. The provers' view of the contract on
  symbolic values is tested by the `s_*` cases of §8.3 to §8.5.
- **Record.** The patch header gives, per machdep: the GCC version, the
  generator's git revision, the number of cases and of goals, the number
  proved (must equal the number of goals), the number of files, the
  largest wall-clock time and the largest peak memory of one file.
- **Sample in the SDK tests** (`patch-0016-grid`): a fixed sample of 66
  cases (each operator × each `R` in `Rl` × 2 cases from part T), with the
  expected values checked in as a file
  (`sdks/frama-c-sdk/tests/cases/patches/p0016grid.c`; no GCC run in the
  workshop). Every goal proved.
- **Planted failure** (`patch-0016-grid-planted`): a copy of the sample
  with one expected stored value changed by one. Exactly that goal is
  unproved, and the others are proved.

## 9. The patch in the repository

### 9.1 Number, name, table row

- Number **0016**, the next free number. File
  `templates/c/tools/frama-c-patches/0016-cabs2cil-gcc-overflow-builtins.patch`.
- Diff generated against the 34.0 tree with 0001-0015 applied, applied by
  `apply.sh` with `git apply`, no fuzz.
- Row of the table "Patches" of `frama-c-patches/README.md`:

| # | file | component | what it fixes | upstream status | upstream reference | drop when |
|---|---|---|---|---|---|---|
| 0016 | `0016-cabs2cil-gcc-overflow-builtins.patch` | `src/kernel/internals/typing/cabs2cil.ml`, `share/libc/__fc_gcc_builtins.h` (on top of 0015) | **Soundness, and a missing feature.** GCC's type-generic `__builtin_{add,sub,mul}_overflow` (AppArmor campaign, decision B1: `table_size`). Stock, with Frama-C's libc: a `_Generic` macro dispatches on the first operand's type alone, so mixed types prove a flag GCC does not compute (`int`+`int` into `long`: overflow), and narrow operands are refused. Stock, without the libc (kernel units): the name gets an implicit prototype and a default `assigns` that havocs `*res`, so the flag and the stored value are unknown. **Fix:** cabs2cil elaborates the arguments once, types the call by them as GCC does, and calls `__fc_OP_overflow_KA_KB_KR(A a, B b, R *res)` (A, B the promoted operand kinds, R the pointee kind), declared once per unit (`memoBuiltin`) with the contract `requires \valid(res); terminates \true; exits \false; assigns \result, *res \from a, b; ensures *res == (R)(a OP b); ensures (R_MIN <= a OP b && a OP b <= R_MAX) ? \result == 0 : \result == 1` (mathematical integers). Refused (User Error): non-integer operands; a result pointer to a non-integer, `_Bool`, enum, const or volatile type; wrong arity; ghost calls; any binding of the generic name other than `_Bool name()` (a prototype: GCC converts the arguments to it; a function pointer: GCC calls it); a source declaration of a generated name that differs from Frama-C's. The three generic macros leave `__fc_gcc_builtins.h`; the 18 typed builtins stay. No WP change, no RTE or overflow goal for the call, one `valid_res` goal per call site, the same result under every `-warn-*` option. [figures of §10: positives, negatives with twins, grid size and result, `table_size` with `ALIGN`: proved or not] | not submitted | - | upstream types the generic `__builtin_{add,sub,mul}_overflow` by their three arguments, with and without its libc: the three reproducers of the draft give GCC's results |

Other text to update in the same change:

- `frama-c-patches/README.md`: the row above. The "Pinned version" text
  says that each patch header keeps a 32.1 record. 0016 has none, because
  it was written for 34.0: add that sentence.
- `apply.sh`: the comment "(0013 on 0008, 0015 on 0013)" gains "0016 on
  0015".
- `templates/c/tools/bin/fetch-sources.sh:66`: "0001, 0002, 0008-0015"
  becomes "0001, 0002, 0008-0016".
- The current-tense lists of the patch set in
  `templates/c/skills/frama-c-launch/references/toolchain-build.md`,
  `design/auto-wp.md` and `design/workshop-autowp-c-base-spec.md` (the dated
  ones stay as they are).
- `design/frama-c-upstream/README.md`: a row for 0016, class **soundness**,
  and the sentence "0009, 0010 and 0011 are the soundness defects" gains
  0016.
- `CHANGELOG.md`: one line.
- `sdks/frama-c-sdk/tests/README.md` and `run.sh`: the checks of §8.

### 9.2 The patch header

In the form of 0015's header, with the 34.0 paragraph only:

- `From:` the AppArmor campaign (cycle c72, decision B1). `Subject:`
  `[PATCH] cabs2cil, libc: GCC type-generic __builtin_{add,sub,mul}_overflow`.
- PROBLEM: §1.2, both cases, with the reproducers' outputs.
- FIX: §5, with the contract template verbatim and the list of refusals.
- SOUNDNESS: §6, points 1 to 3, 9, 11 and 12, in a few lines.
- VERIFIED: the results of §8 on the patched build, configuration by
  configuration (the gates of §10, and the recorded results), the grid
  record of §8.7, the reduced `table_size` with the informative `ALIGN`
  result, the prover versions and the timeout.

### 9.3 The upstream draft `design/frama-c-upstream/0016.md`

In the form of `0015.md`:

- **Title:** "0016: GCC's `__builtin_add_overflow`, `__builtin_sub_overflow`
  and `__builtin_mul_overflow`: a wrong flag for mixed types with the libc,
  no semantics without it".
- **Status:** draft, not filed. **Class:** soundness (the libc case), and
  missing feature (the case without the libc).
- **Affected version:** Frama-C 34.0, reproduced on the stock image
  `framac/frama-c:34.0` at the digest pinned in `tests/e2e/run.sh`.
- **Upstream `master`:** read `share/libc/__fc_gcc_builtins.h` and
  `cabs2cil.ml` of the current `master` and say whether the macros and the
  missing declaration are still there.
- **Reproducer:** `p0016a.c`, `p0016b.c`, `p0016c.c` (§8.2), with the GCC
  result of each, obtained by compiling and running it with GCC.
- **Observed on stock 34.0:** the outputs of `-print` and of WP for the
  three, copied from the runs, under `Typed` and `Typed+cast` for `p0016b.c`
  and `p0016c.c`. This replaces the predictions of §1.2. If a run shows the
  "possible second defect" of §1.2 (two combinations in one unit without
  the libc), the draft adds it as a fourth reproducer; otherwise it is not
  mentioned.
- **Expected:** under a GCC machdep, the three builtins are typed by their
  three arguments as GCC does, with or without the libc, and WP proves
  GCC's flag and stored value only.
- **Soundness impact:** with the libc, WP proves a flag that is false for
  the compiled program, with only a typing warning. Without it, nothing
  false is proved, but nothing useful either.
- **Not verified here:** as in `0015.md`, what was run on the patched build
  and what was not.

The draft does not need the campaign. The reproducers stand alone.


## 10. Acceptance criteria for the implementation

The implementation is done when all of these hold. "Proved" means proved
by Alt-Ergo or Z3 at `-wp-timeout 10` (or by Qed). A **gate** fails the
acceptance if it is not met. A **record** is written in the patch header,
whatever its value.

1. **Build.** `apply.sh --check` and `apply.sh --verify` pass with 0016 on a
   fresh 34.0 tree. The patched tree builds with `dune build @install`.
2. **Reproducers** (gate). The three reproducers (§8.2) give the "patched"
   column in the default configuration. The draft records the stock column
   from real runs on stock 34.0.
3. **Constant facts** (gate, every configuration of §8.1). Every goal of
   every `c_*` function of `p0016pos.c` and `p0016eval.c` (`c_sizeof`
   among them), and every `valid_res` goal of the positives, is proved.
4. **Symbolic facts** (gate in the default configuration, record in the
   others). Every goal of every `s_*` function of `p0016pos.c`,
   `p0016eval.c` and `p0016ts.c` (so `s_table_bytes` among them) is proved
   in the default configuration. In each other configuration, the number
   proved and the names of the unproved goals are recorded.
   **The way out for `s_b0_mod`** (the `%` form of B0, §8.3), the one
   symbolic goal most likely to time out: if it is unproved at
   `-wp-timeout 10`, it is run again alone at `-wp-timeout 60`. If it is
   proved there, the gate is met and the header records the timeout used.
   If it is still unproved, it becomes a record (the goal, the provers,
   the time), not a gate, provided `s_b0_form` (the contract form, which is
   what `table_size` needs) and `s_table_bytes` are proved at 10 s. If
   either of those is unproved, the gate fails and the spec is revised
   before acceptance.
5. **False claims and twins.** Two rules:
   - *constant pairs* (both claim and twin are constant facts): gate in
     every configuration of §8.1;
   - *symbolic pairs*: gate in the default configuration; in the other
     configurations the false claim must still be unproved, and the twin's
     result is recorded.
   In every configuration, a false claim that is proved fails the
   acceptance. The invalid-pointer goals are unproved and their twins
   proved, and the `\false` probe is unproved and its twin proved (gates,
   default configuration). The smoke tests show no `Doomed` goal.
6. **Termination clauses** (gate). `t_term` is proved, and no "generating
   default" message names a `__fc_*_overflow_*` function.
7. **`table_size` with `ALIGN`** (record). Proved or not, with the
   unproved goal names. Also in the README row's figures.
8. **Refusals** (gate). Every refusal of §8.6 is a User Error with the
   message of §5.2. None is an internal error.
9. **Declarations** (gate). The bindings of the name (prototype at file
   and block scope and through a typedef, definitions, function pointer at
   file scope, as a local and as a parameter, other objects, other return
   type, typedef name, enumeration constant: all refused; `_Bool name()`
   accepted),
   generated-name (including swapped formals, invalid name, definition and
   the unit with no call), round-trip, two-unit, canonical-type, `-print`,
   implicit-declaration, `patched-sources` and macsl checks of §8.6 pass.
10. **Grid** (gate). Under `gcc_x86_64`, the full grid of §8.7 (29 781
    cases) is run with every goal proved, every file within the memory and
    time bounds, and the count printed by the generator equal to the count
    WP reports. Under `gcc_x86_32`, the same with 29 709 cases if
    `gcc -m32` is available, else recorded as not run. The planted case
    fails and the other sample cases are proved. The record of §8.7 is in
    the patch header.
11. **No regression** (gate). The SDK tests pass as a whole
    (`sdks/frama-c-sdk/tests/run.sh`, both bases), so the earlier patches'
    checks are not disturbed.
12. **Text** (gate). The README row, the header, the draft and the files of
    §9.1 are written.

After that, and outside this patch: the campaign deletes B0's prototype
(refused otherwise, §5.5), proves `table_size`'s body, and counts the goals
of `aa_dfa_unpack` again, adding one `valid_res` goal per call site (§7.5).


## 11. Out of scope

- `__builtin_add_overflow_p`, `__builtin_sub_overflow_p`,
  `__builtin_mul_overflow_p` (the constant forms, where the third argument
  only gives a type). The kernel headers of this campaign do not use them.
  They are a later, small extension of the same typing.
- The typed builtins (`__builtin_sadd_overflow`, ...): unchanged, still
  declared by the libc header only.
- A `volatile` result pointee: refused, though GCC accepts it. Supporting it
  means deciding how WP treats a contract write to a volatile location.
- `_BitInt(N)` operands or results (C23, GCC 14 and later): refused if
  Frama-C 34.0 accepts the type at all.
- Honouring a prototype of the generic name (§5.5): refused instead.
- The builtins under a non-GCC machdep.
- An Eva builtin for these functions (§7.6).
- `ALIGN` and other bitwise arithmetic in `table_size` (§8.5).
- The signedness of plain `char` in kernel units (`-funsigned-char`,
  §7.3).
- Other kernel builtins that are still missing. Each is its own decision.


## 12. Open questions for the maintainer

1. **Accept a trusted contract in the patch set.** 0015 kept the rule "no
   contract, no axiom". This patch breaks that rule of 0015 on purpose
   (§4.2), as stock cabs2cil does for `__fc_vla_alloc`: the contract is
   GCC's definition, generated by one rule and tested against GCC. Is that
   acceptable, or must the patch take option (a), pay the larger goals for
   `table_size`, and refuse `__int128` operands?
2. **`const` pointee.** The patch refuses it, as GCC 15.2.0 does. The
   implementer should check from which GCC release it is refused and say so
   in the header. Older releases may accept it.
3. **The libc header.** Deleting the three macros changes the libc that
   every Frama-C user sees under a GCC machdep (nothing changes under
   another machdep, §5.7), also for units that never call the builtins. The
   alternative is to keep them under `#ifndef
   __FRAMAC_GCC_OVERFLOW_BUILTINS` and have the frontend define that macro.
   Deletion is simpler and is what upstream would do. Confirm.
4. **A declaration without a prototype** (`_Bool
   __builtin_add_overflow();`): the patch accepts it with no effect, as GCC
   does under C17. Should it also warn, since under C23 GCC refuses the call
   after it?
5. **The campaign.** Should the campaign wait for an SDK with 0016, or
   continue with B0 and B1 as assumed clauses until then? That is the
   campaign coordinator's decision B1, now with a third option. With 0016,
   B0's prototype must go (§5.5).


## Deviations in the implementation

Written by the implementer (2026-12-25). Where the patch or the tests
differ from the text above, and why.

1. **The contract is built as a logic parse tree**, typed by
   `Ltyping.funspec`, not written as text and parsed (§5.3): ACSL's lexer
   has no `__int128` keyword, so the casts to the 128-bit kinds cannot be
   written. The printed contract is the one of §5.3.
2. **A dedicated memo function** declares the generated function
   (`lookupGlobalVar`, else `makeGlobalVar`, `cabsPushGlobal (GFunDecl
   ...)`) instead of `memoBuiltin`/`setupBuiltin`, so that the declaration
   carries the location of the first call and its formals are named.
3. **The callee is replaced after the builtin intercept block** of the
   `CALL` arm, not inside `loopArgs`: the intercept for a constant context
   then still names the builtin ("Call to __builtin_add_overflow in
   constant.").
4. **The check of a declaration of a generated name is in
   `createGlobal`** (it sees the declaration's own type and contract; a
   redeclaration merges without a new environment entry), with the
   environment hook refusing the other bindings of a reserved name (§5.6).
5. **Five goals per grid case, not three** (§8.7, §10.10): with no
   `-wp-rte`, Frama-C 34.0 also gives each `c_grid_<n>` function (no
   contract) a `terminates` and an `exits` goal, proved from the generated
   `terminates \true` and `exits \false`. The generator and the count
   check use 5.
6. **The kernel helper `__must_check_overflow` has a contract in the
   tests** (`p0016pos.c`, `p0016ts.c`): WP does not look into a callee's
   body, so the helper copied from `include/linux/overflow.h` would leave
   `s_size_mul`, `s_must_check` and `s_table_bytes` unproved for a reason
   outside the patch. Its contract (`ensures \result == overflow`) is
   proved in the same run (gated in the default configuration).
7. **The no-RTE check leaves out one goal**: the promotion of the
   bit-field operand `unsigned x:3` to `int` (`(int)s.x`, signed_downcast
   `s.x <= 2147483647`), which Frama-C gives `s.x * 256` in plain C too.
   It is not the builtin's; it must still be proved.
8. **A fourth reproducer** (`p0016d.c`): without the libc, two type
   combinations in one unit. The first call fixes the implicit prototype
   and the second is converted to it; stock proves that `*q` is
   unchanged. This is the "second defect" of the kernel case, now in the
   draft and a gate of the tests.
9. **`s_b0_mod` took the way out of §10.4**: unproved at 10 s and at 60 s
   by both provers; a record. `s_b0_form` and `s_table_bytes` are proved
   at 10 s.
10. **Test fixtures:** `i64`/`u64` typedefs (`long` or `long long` by
    `__SIZEOF_LONG__`) replace `long` in some cases so that the same file
    runs under both x86 machdeps; redeclaration case 18 uses `long long`.
11. **Environment** (§10): the patched build used the `framac/frama-c:34.0`
    image's OCaml 5.5.2 (the SDK pins 5.4), Alt-Ergo 2.6.4 installed there
    with opam, and Z3 4.13.3 from Debian (the SDK installs Z3 with opam).
    Under the host's resource rules each WP run used `-wp-par 1` and one
    prover (Alt-Ergo, with Z3 run alone where a goal stayed unproved), not
    `-wp-prover alt-ergo,z3`; run.sh keeps `alt-ergo,z3`.
12. **A declaration of a generated name carries no attribute** (§5.6,
    beyond point 3). Point 3 compares the whole unrolled type with
    `Typ.equal`, which also compares the attributes of the function type,
    of its return type and of its formals: `__attribute__((noreturn))` and
    `_Noreturn` are attributes of the function type in CIL. The
    declaration's own attributes (`vattr`, for example
    `warn_unused_result`) are not part of the type, so the patch also
    refuses a declaration that has any. The first implementation compared
    only the return type and the formals' types, so a `noreturn`
    declaration with the generated contract was accepted and WP proved
    `ensures \false` after a call (found by the independent check of
    2026-12-26). Fixed, with the cases `p0016fcname.c` 9 to 12.
13. **The round trip has one exception** (§5.6, "the case of a file printed
    by `frama-c -print -ocode`"). When the result type is `__int128` or
    `unsigned __int128` and the flag clause keeps a comparison, the
    contract keeps the cast `(KR)(a OP b)`, and Frama-C prints it
    `(__int128)(\old(a) + \old(b))`, which the ACSL lexer does not read
    (Deviation 1): the printed unit does not parse again (`annot-error`,
    "unexpected token '('"). No other
    combination prints a 128-bit cast. The same limit means that a source
    declaration of such a combination cannot be written, so a call of it
    always gets the generated declaration; soundness is not affected.
    `patch-0016-round-trip` uses `p0016pos.c`, which has no such
    combination, and `patch-0016-round-trip-int128` records the limit.


## Revision history

- **2026-12-25, first version.**
- **2026-12-25, round 1** (review `overflow-spec-review-1.md`: 1 blocking,
  5 major, 13 minor):
  - A prototype of the generic name changes GCC's result (checked on GCC
    15.2.0). It is now refused (§2.3, §5.5), the campaign's B0 case is
    explicit, and §6 points 1 and 11 name it.
  - The stock case without the libc is a missing feature, not unsound: the
    implicit prototype gets formals from the call, and the default
    `assigns` havocs `*res` (`cabs2cil.ml:6663-6712`,
    `infer_assigns.ml`). Summary, §1.2, `p0016a.c`, §8.4, the README row
    and the draft are corrected. A possible defect with two combinations in
    one unit is noted, to be shown by a run or not mentioned.
  - New tests: invalid and null pointers with twins, a caller with
    `terminates` and `exits` (§8.3, §8.4).
  - The arguments are elaborated once, in `loopArgs`, with a placeholder
    callee (§5.2); new tests with `i++`, a call, a statement expression and
    a nested builtin call as operands (`p0016eval.c`).
  - Canonical formal types (`TInt kind`, no typedef, qualifier or
    attribute), and a source declaration of a generated name is refused
    unless equal to the generated one (§5.3, §5.6, §6 point 12).
  - Acceptance: gates and records by configuration, twins for every false
    claim, a grid of an exact size with a memory and time bound per file
    and a record in the patch header (§8, §10).
  - Minor: `memoBuiltin` cited as the precedent (§4); the flag clause in
    the predicate form of the libc contracts; the simplification is a
    "must" on the formal types; parenthesised name, constant context,
    `sizeof` and ghost code (§5.1); `_Atomic` and `const` facts (§2.2, §6);
    model of the stock predictions; RTE kinds and the
    implicit-declaration key in the option tests; 128-bit, enum and
    bit-field grid rows, the `-m32` oracle, sub and mul stored-value
    negatives; `-funsigned-char` (§7.3); references; open questions; the
    count rule (§7.5); English.
- **2026-12-25, round 2** (review `overflow-spec-review-2.md`: approved,
  9 minor):
  - A prototype of the name is refused at block scope too (GCC honours it
    in its block, checked); the declarations GCC does not build (C23 `()`,
    another return type, a non-function) are listed as accepted with no
    effect (§5.5, §6 point 9); tests.
  - The placeholder: arity checked at recognition, so 0 and 1 arguments
    never reach `loopArgs`; the callee set after `loopArgs` returns; the
    placeholder has the builtin's name and is not in `reads` (§5.1, §5.2);
    tests.
  - Reserved names: checked in every unit and scope, decoded from the name
    (invalid combination refused), no definition, formals `a`, `b`, `res`,
    contract rebuilt over the declaration's formals; the in-unit merge is
    cabs2cil's, not the link step's (§5.6, §6 point 12); tests, including
    swapped formals and a unit with no call.
  - Grid part X: the second operand of each triple, `lo` and `hi` for enum
    and bit-field operands, duplicates kept (§8.7).
  - §10: `c_sizeof` in `p0016eval.c`; criterion 5 split into constant and
    symbolic pairs; the B0 shape split into `s_b0_form` (gate) and
    `s_b0_mod` (gate with a stated way out: 60 s, then a record if
    `s_b0_form` and `s_table_bytes` hold).
  - Location of the generated declaration (the first call's); the
    `aligned`-pointee cast, shown to be the identity for WP
    (`Ctypes.object_of`), with a test (§5.3, §7.4).
  - English.
- **2026-12-25, round 3** (review `overflow-spec-review-3.md`: 1 blocking,
  2 minor):
  - A function pointer named like the builtin, at file scope, as a local or
    as a parameter, is called by GCC (checked; no warning for the last
    two). The rule is now: builtin semantics only if the name is unbound or
    bound to `_Bool name()` with no body; every other binding (prototype,
    also through a typedef, definition, object, other return type, typedef
    name, enumeration constant) is a User Error, where it is declared and,
    as a backstop, at the call (§2.3, §5.1, §5.2, §5.5, §6 points 9 and
    11, summary); tests in `p0016redecl.c` and §10 criterion 9.
  - The test is on the unrolled type, so a typedef'd prototype is refused
    (GCC honours it, checked); definitions are refused (§5.5).
  - §7.4: the cast-identity claim is marked expected, and the `aligned`
    test is stated as a gate in every configuration, so under the three
    models.
- **2026-12-25, round 4** (review `overflow-spec-review-4.md`: approved,
  4 minor):
  - The backstop at the call reads the environment table directly
    (`EnvVar`: the rule; `EnvEnum`: refused), since `lookupVar` does not
    see enumeration constants; the typedef case is closed at the typedef
    (§5.1).
  - The accepted declaration has no storage class or `extern`; `static` is
    refused (GCC does not build a call after it, checked); a contract on it
    is not used and gets a warning (§5.5, tests).
  - Macros of the three names, including `-D` workarounds, are expanded
    before cabs2cil, as before GCC's parser (§5.1).
  - Ghost declarations are refused; labels and tags need no check (§5.5,
    test).
