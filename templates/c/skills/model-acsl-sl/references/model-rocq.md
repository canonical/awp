# The model in Rocq

What `model-acsl-sl` and `model-acsl-monitoring` read differently when
`model_language` of `config/auto-wp.json` is `rocq`: a model written in Rocq
9.2 with its standard library only (`design/proove-with-rocq.md`).

## Names and modules

- The model is a Rocq development: `_RocqProject` (`-Q theories <Root>`,
  then the `.v` files in dependency order) and the files under `theories/`.
  `theories/A/B.v` is the module `<Root>.A.B`; a declaration `x` of it is
  `<Root>.A.B.x`, and `<Root>.A.B.M.x` inside an inner `Module M`. A
  `Section` adds nothing to a name.
- The `theorem` cell of a catalogue row is that qualified name, for example
  `ToyModel.Checksum.accept_sound`; the `module` cell is the file,
  `theories/Checksum.v`. Rule C-V1 checks that the file declares the last
  component of the name and that the name starts with the module's name.
- A declaration is a sentence that starts a line with one of these keywords,
  after optional attributes (`#[…]`) and the prefixes `Local`, `Global`,
  `Polymorphic`, `Monomorphic`, `Program`, outside a `(* *)` comment (a
  comment nests, and a string inside it is read as a string):

  | Grade | Keywords |
  |---|---|
  | `[thm]` | `Theorem`, `Lemma`, `Fact`, `Remark`, `Corollary`, `Proposition`, `Property`, closed by `Qed` |
  | `[def]` | `Definition`, `Fixpoint`, `CoFixpoint`, `Function`, `Inductive`, `CoInductive`, `Variant`, `Record`, `Structure`, `Class`, `Instance`, `Example` |
  | `[assumed]` | a field of a `Record` or `Class` (preferred); a `Variable`, `Hypothesis` or `Context` of a `Section`; a top-level `Parameter` or `Axiom` named in `IDEALIZATIONS.md` |

- `X.vo`, `X.glob` and `.X.aux` beside `X.v` are build products of
  `rocq compile`: in no digest, never staged, never committed.

## Axiom-clean

A cited theorem is axiom-clean when `bin/cc-model-check.sh PREFIX-formal`
passes: `Print Assumptions` on it prints `Closed under the global context`,
or an `Axioms:` list whose every name is an idealization of
`IDEALIZATIONS.md` (a `Parameter` or `Axiom` of the model, or one of the four
logical axioms of the standard library, each with its own decision
`H3.<n>`), and `rocqchk` agrees. There is no axiom allowed by default: an
`Admitted` lemma is an axiom, and a `[thm]` closed by anything but `Qed` is
not a theorem. The model oracle of `toe.json` (`oracles.model`) is
`{"id": "check", "cmd": "bin/cc-model-check.sh PREFIX-formal"}`.
