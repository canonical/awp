# Draft upstream issue for sudo-rs (not filed; the person files it)

Kept current by the rust-cc spike; FI-1 of `design/rust-cc-spike/sudo-rs-found-issues.md`.

**Title:** `SysLogMessageWriter::write_str` panics when the buffer is exactly full, and on an interior NUL

**sudo-rs:** `e4cfa9cf7b71e287dd5046633c0f5276072d147d`.

`SysLogMessageWriter::write_str` (`src/log/syslog.rs:105-128`) panics when a previous `write_str` left the buffer
exactly full (`cursor == MAX_MSG_LEN`, `available() == 0`, reached when a message fits exactly, `:125`) and the next
message is non-empty: `suggested_break` slices `message.as_bytes()[1..0]` (`:93`). Example:
`auth_warn!("warning: non-unix group {name} was ignored")` with an ASCII `name` without whitespace of 936 bytes, or of
`936 + 954·k` bytes for any `k` (after a line break 954 bytes are available); names with multi-byte characters can
break earlier. Separately, `commit_to_syslog` unwraps `CStr::from_bytes_with_nul` (`:56`), so a logged message with an
interior NUL panics.

**Reproducer:** `syslog.rs` up to its `#[cfg(test)]`, with `syslog(3)` stubbed, and a `main` that calls
`Syslog.log(Level::Warn, &format_args!("warning: non-unix group {name} was ignored"))` with `name = "a".repeat(n)`
(`rustc --edition 2024`): `n = 935, 937, 1891` log; `n = 936, 1890` panic "slice index starts at 1 but ends at 0";
`"\0"` panics `InteriorNul`. (The spike's `checks/s-static-x/main.rs`.)

**Reach:** not from the sudoers parser at `match_user`'s sites (a `Username` is at most 255 bytes, and has no NUL).
Other callers log user-controlled text (e.g. `log_command_execution`'s `PWD=` and `COMMAND=`,
`src/sudo/pipeline.rs:283-307`); whether an input reaches the exact length there is not tested.

**Suggested fixes:** commit the line (break) when `available() == 0` before calling `suggested_break`, or guard
`max_size == 0` in `suggested_break`; replace interior NULs (or drop the message) instead of unwrapping.
