# sudo-rs: found issues (the rust-cc spike)

The spike's own findings ledger on sudo-rs, in the format of awp's
`templates/common/skills/sl-monitoring-sl/references/found-issues-format.md`. It is kept on the spike side because the
bench never writes a run's own found-issues file. The person may compare it with the ledgers of the `sudo-rs rmf` runs;
this file was written without reading them.

## Status legend

- **FINDING / `FI-<n>`**: a defect (a bug); one section per finding, numbered below.
- **latent**: a real but unreachable weakness; a CONFIRMED `FI-<n>` whose Status text says latent.
- **WITNESSED**: a discharged proof, proven safe, not a bug.
- **REVIEWED-CAREFUL**: safe by inspection, not a bug.
- **DISCHARGED-by-delegation**: safe because it calls a WITNESSED primitive, not a bug.
- **CANDIDATE**: an `FI-<n>` found, not yet confirmed or refuted.
- **CONFIRMED**: an `FI-<n>` shown on the code (a final status).
- **REFUTED**: an `FI-<n>` shown not to hold (a final status); its section stays.

## Index

| FI | status | where | first cycle | last cycle |
|---|---|---|---|---|
| FI-1 | CONFIRMED | src/log/syslog.rs:SysLogMessageWriter::write_str | 2027-01-01 | 2027-01-01 |

## FI-1 — the syslog writer panics on a buffer filled exactly, and on a NUL byte (src/log/syslog.rs:SysLogMessageWriter::write_str)

- **Status:** CONFIRMED on the module's own code (a reproducer); latent at the three logging sites of `src/sudoers`
  (the parser cannot produce the input there); its reach elsewhere in sudo-rs is inferred, not tested.
- **Found:** 2027-01-01, rule-10 phase 1 of patch P16 (`design/creusot-logging-spec.md` §1.5 in the bench repo),
  confirmed by the spec's Fable reviews 1 and 2; counted as a campaign found issue by the person (2027-01-01).
- **Where:** sudo-rs `e4cfa9cf7b71e287dd5046633c0f5276072d147d`, `src/log/syslog.rs` (`SysLogMessageWriter`, the
  `impl` at `:32-64`, `write_str` at `:105-128`) and `src/log/mod.rs`.
- **Trigger:**
  1. `write_str` after the 960-byte buffer is exactly full. A `write_str` whose message fits exactly (`:125`) leaves
     `cursor = 960`, so `available() == 0` (`:61-63`). The next non-empty `write_str` enters the loop (`:106`) and calls
     `suggested_break(message, 0)`, which slices `message.as_bytes()[1..max_size]` with `max_size = 0` (`:93`): panic
     "slice index starts at 1 but ends at 0". After a line break 954 bytes are available (the 6-byte `"[...] "`
     prefix), so it recurs: with `match_user`'s message `auth_warn!("warning: non-unix group {name} was ignored")`
     (`src/sudoers/mod.rs:639`: 24 bytes, the name, then `" was ignored"`), **every ASCII name of `936 + 954·k`
     bytes (`k ≥ 0`) without whitespace panics** (such a name breaks at `floor_char_boundary`, exactly at the available
     length; a name with multi-byte chars can break earlier).
  2. An interior NUL: `commit_to_syslog` unwraps `CStr::from_bytes_with_nul` (`:56`), so any logged `\0` panics
     (`InteriorNul`).
  3. By reading: `SudoLogger::into_global_logger` calls `panic!("Could not set previously set logger")` when the logger
     is already set (`src/log/mod.rs:95-99`).
- **Evidence:** the reproducer `checks/s-static-x/main.rs` (`syslog.rs` up to its `#[cfg(test)]`, verbatim but for its
  `use crate::log::{Level, Log};` line, with `syslog(3)` and the `libc` constants stubbed), built with
  `rustc --edition 2024 -O main.rs -o sx` on `nightly-2026-12-06` (`rustc 1.102.0-nightly (522d96a57 2026-12-05)`;
  the default edition fails with E0433 on `use core::fmt`). Its output on the Mac (line `L` of `main.rs` is line
  `L - 9` of `syslog.rs`; the run below predates the 9-line header, so `main.rs:98` is `syslog.rs:93` and `:61` is
  `:56`):
  ```
  n=0:    ok n=0 commits=1
  n=100:  ok n=100 commits=1
  n=935:  ok n=935 commits=2
  n=936:  thread 'main' panicked at main.rs:98:42: slice index starts at 1 but ends at 0
  n=937:  ok n=937 commits=2
  n=1890: thread 'main' panicked at main.rs:98:42: slice index starts at 1 but ends at 0
  n=1891: ok n=1891 commits=3
  n=2000: ok n=2000 commits=3
  nul:    thread 'main' panicked at main.rs:61:82: called `Result::unwrap()` on an `Err` value: InteriorNul { position: 1 }
  ```
  The same program runs on `win` as test X1 of `scripts/s-static.sh` (`evidence/…/s-static/x1.out`), and the same
  cases run as a unit test appended to a scratch copy of sudo-rs itself (`Syslog.log(Level::Warn, &format_args!(…))`,
  `cargo +stable test`): 936 and 1890 bytes and the NUL panic, 0, 100, 935, 937, 1891 and 2000 log
  (`evidence/win-2026-12-31-pin-d58c6ef13/run37-p16-batch45/s-static/x1-sudo.out`).
- **Reach:**
  - not from the parser at the three in-scope logging sites (`src/sudoers/mod.rs:639`, `:640`, `:665`): the name is a
    `Username` token (`src/sudoers/ast.rs:194`), at most 255 bytes plus one char (`basic_parser.rs:206`, `:252-257`),
    also in the quoted form (`ast.rs:288-292`); a `SudoString` has no NUL; the `#{num}` message is at most 47 bytes and
    the literal one 67, both without NUL;
  - a modular proof of `match_user` cannot know that: its closure is callable with any name;
  - elsewhere the same writer logs user-controlled text (the `PWD=` and `COMMAND=` of `log_command_execution`,
    `src/sudo/pipeline.rs:283-307`), where trigger 1 is plausibly reachable: **inferred, not tested**.
- **Consequence for the spike's records:** the module hatch on `log` assumes its functions return without panic; that
  is false for `SudoLogger::log` to `Sink::AuthLog` (triggers 1 and 2) and for `into_global_logger` (trigger 3). The A6
  row and the fixed note of the E1m row on `log` cite FI-1 (`design/rust-cc.md`); the upstream draft is
  `upstream/sudo-rs-syslog-writer-panic.md` (not filed).
- **History:**
  - 2027-01-01: candidate (spec draft 1, the Mac reproducer).
  - 2027-01-01: confirmed (reviews 1 and 2 reran it: 936 and 1890 panic, the NUL panics); the person counts it as a
    campaign found issue.
  - 2027-01-01: confirmed on sudo-rs's own code by a unit test on `win` (job 88).
