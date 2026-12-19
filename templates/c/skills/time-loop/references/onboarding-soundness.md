# Onboarding soundness: the preprocessing context is REAL or you STOP

Load before onboarding a unit whose headers or module are not in an existing build (a `--dir`
file whose subsystem was never onboarded, a west module, a vendor HAL, MCUboot's `bootutil`).
Section numbers refer to `../SKILL.md`. The text below was moved verbatim from SKILL.md, Invocation / activation.

**ONBOARDING SOUNDNESS — the preprocessing context is REAL or you STOP; NEVER hand-synthesize it.** A
unit is verifiable only under its REAL compilation context: the actual `-I` include paths, `-D` defines,
force-includes, and — critically — the **real headers that define its structs / unions / enums / macros /
`__packed` layouts**. When a unit depends on a header or module that is NOT in an existing build (e.g. a
`--dir` file whose subsystem was never onboarded, or an external module the build pulls in — MCUboot's
`bootutil`, a west module, a vendor HAL), there are **exactly TWO options**:
1. **Produce a REAL build that compiles it.** Explore the **WHOLE source hierarchy** under the target
   (`./XXX/` — its Kconfig fragments, `west.yml` / module manifests, `CMakeLists.txt`, `modules/`,
   submodules, and the dependency's own tree) to find or enable the config that pulls the dependency and
   compiles the unit; take the `-cpp-extra-args` from **that real `compile_commands.json` entry**. This is
   `frama-c-launch`'s job — drive it, do not shortcut it.
2. **STOP and report the onboarding blocker honestly** — record it as a **class-A onboarding wall** (the
   module/headers are genuinely absent and cannot be built here) routed to `frama-c-launch`, and pause the
   loop. An un-onboardable unit is NOT a terminus and NOT a residue to fake past.

**NEVER hand-synthesize the missing header, nor "faithful-looking" stub structs / enum values / macro
constants / packed type definitions.** At the precision WP's byte-level memory model needs, a hand-written
struct or enum (a wrong field offset, a wrong size, a wrong `__packed`/alignment, a wrong endian or magic
constant) is **silently WRONG**: it yields an UNSOUND or VACUOUS proof about a *fabricated* data layout,
not the shipped one — and the faithfulness gate (`strip(//@)==pristine`) **cannot catch it**, because the
defect lives in the *harness/headers*, not the annotated overlay. Fabricating the data-layout context is
the onboarding analog of a smuggled axiom, and is a hard REJECT. (This is DISTINCT from — and does not
forbid — a faithful `assigns`/`ensures` **contract on an external FUNCTION** whose *body* is the
out-of-scope trusted boundary: that remains the legitimate TCB pattern, but the types that contract ranges
over must still come from the REAL headers. The rule bans fabricating the *type / data-layout context*,
never contracting an external function's behavior over real types.)
