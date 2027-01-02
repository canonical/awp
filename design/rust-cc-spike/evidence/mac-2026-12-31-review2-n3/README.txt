Review 2, n3, on the Mac (aarch64-apple-darwin, nightly-2026-12-06, the upstream ui harness with a
debug creusot-rustc), before P7 admitted no logic definer: checks/s-iter-m3-logic-contract.rs with
the P1-P8 + P14 tree of that time (P7 2a9294477586...). The log holds the internal error:
"panicked at creusot/src/backend/module_context.rs:596:71: not found [Item(... ::l), [])]",
with its backtrace (module_context.rs:596-597, backend/logic.rs:115, backend.rs:66,
translation.rs:88). The same file on the P1-P6 tree translated (blessed). Scratch paths are
replaced by <scratch>.
