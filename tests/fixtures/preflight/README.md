# Captured output for `tests/test_preflight.py`

Real output of the tools `bin/preflight.sh` reads, captured on 2026-12-14
with Workshop 0.9.11 and LXD 6.10.3 on an amd64 host.

| File | Command |
|---|---|
| `sdk-info.<name>.ubuntu@24.04.amd64.txt` | `sdk info <name> --base ubuntu@24.04 --arch amd64` (exit 0) |
| `sdk-info.rocq.ubuntu@22.04.amd64.txt` | `sdk info rocq --base ubuntu@22.04 --arch amd64` (exit 0): a base no revision exists for, so no `CHANNELS` table |
| `sdk-info.unknown-name.txt` | `sdk info nosuchsdkzz --base ubuntu@24.04 --arch amd64` (exit 1) |
| `lxc-version.txt` | `lxc version` |

Rewritten before the commit, values only:

| Value | Neutral form |
|---|---|
| the `publisher:` line | `Example Publisher (example)` |
| each project path of the `INSTALLED` table (the user's directories) | `~/projects/p<n>`, padded to the column width |

No output of an unreachable Store is here: none could be captured. The test
of that case uses a stub that fails with a message of its own.
