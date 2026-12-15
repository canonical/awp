# cabs2cil-c23-auto: Frontend: C23 `auto`, `return` of a void expression, `offsetof` with a runtime index

- **Status:** draft. Not filed; nothing has been sent to Frama-C.
- **Class:** frontend (C23 and GNU C rejected)
- **Affected version:** Frama-C 32.1 (Germanium), reproduced on the stock
  image `framac/frama-c:32.1` (digest `sha256:4f0b7a2b…`, pinned in `tests/e2e/run.sh` until 2026-12-15;
  Alt-Ergo 2.5.4, no Z3).
- **Upstream `master`:** not fixed. In `cabs2cil.ml`, `Cabs.AUTO -> NoStorage` is unchanged, the `RETURN` case still reports `Return statement with a value in function returning void`, and `cil.ml` still raises `Index is not constant`. Checked by reading the source of
  `f796548e` (`VERSION` 35~dev, committed 2026-12-11); `master` was not built or run.
- **Patch carried here:** `templates/c/tools/frama-c-patches/cabs2cil-c23-auto/cabs2cil-c23-auto.patch` (`cabs2cil.ml`). It is not numbered: `apply.sh` does not apply it, the build recipe does.

## Reproducer

Three files.

`c23a.c` (C23 6.7.10, type inference):

```c
unsigned long *id(unsigned long *p) { const auto x = p; return x; }
```

`c23b.c` (accepted by GCC and Clang; ISO C forbids it, C11 6.8.6.4p1, and GCC warns only with `-pedantic`):

```c
void h(void);
void w(void) { return h(); }
```

`c23c.c` (GNU, as in the Linux kernel's `container_of(node, struct latch_tree_node, node[idx])`):

```c
struct node { int v; };
struct ltn { struct node node[2]; };
unsigned long off(int idx) { return __builtin_offsetof(struct ltn, node[idx]); }
```

## Observed on stock 32.1

`frama-c -machdep gcc_x86_64 -print c23a.c` (exit 1):

```
$ frama-c -machdep gcc_x86_64 -print c23a.c
[kernel:typing:implicit-int] c23a.c:1: User Error:
  type specifier missing, defaults to 'int'; ISO C99 and later do not support implicit int
[kernel:typing:int-conversion] c23a.c:1: Warning:
  Conversion from a pointer to an integer without an explicit cast
[kernel] User Error: stopping on file "c23a.c" that has errors. Add '-kernel-msg-key pp'
  for preprocessing command.
[kernel] Frama-C aborted: invalid user input.
(exit 1)
```

`frama-c -machdep gcc_x86_64 c23b.c` (exit 1):

```
$ frama-c -machdep gcc_x86_64 c23b.c
[kernel] c23b.c:2: User Error:
  Return statement with a value in function returning void
[kernel] User Error: stopping on file "c23b.c" that has errors. Add '-kernel-msg-key pp'
  for preprocessing command.
[kernel] Frama-C aborted: invalid user input.
(exit 1)
```

`frama-c -machdep gcc_x86_64 c23c.c` (exit 1):

```
$ frama-c -machdep gcc_x86_64 c23c.c
[kernel] c23c.c:3: User Error:
  Unable to compute offset .node[idx] in type struct ltn: Index is not constant
[kernel] User Error: stopping on file "c23c.c" that has errors. Add '-kernel-msg-key pp'
  for preprocessing command.
[kernel] Frama-C aborted: invalid user input.
(exit 1)
```

## Expected

The three files are accepted: `x` has the type of its initialiser; `return h();` evaluates `h()`; the offset is the runtime value `(size_t)&((struct ltn *)0)->node[idx]`.

## Soundness impact

None on stock: the files are refused. For the patch: the `auto` deduction types the initialiser twice, which the patch's own notes flag for an initialiser with side effects.

## Not verified here

The results with the patch applied (in the patch header) were measured in the campaign that wrote the patch, on a patched build with Alt-Ergo and Z3. They were not run again for this draft: only the stock behaviour was. The directory's README says that `return e;` with a void `e` is legal C11; C11 6.8.6.4p1 says otherwise (it is a GNU extension). The report should ask for it under GCC machdeps only. `c23a.c` was run without a C23 option; whether 32.1 has one that changes the result was not checked.
