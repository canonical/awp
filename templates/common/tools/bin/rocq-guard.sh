#!/bin/bash
# rocq-guard — run ONE Rocq build under a per-process resource cap (campaign rule R6).
# A Rocq `compile` is a heavy job: it spawns a `rocqworker` proof pool and can grow to
# several GiB. The session's own `rocq` is not routed through bin/heavy, so a code-blind
# Rocq model build was unguarded and one `rocqworker` reached 8.6 GiB and OOM-killed the
# VM (2026-12-17). cc-actor.sh binds this script as `rocq` early on the sandbox PATH,
# ahead of the SDK's `rocq`, so the session's `rocq compile …` runs guarded while the
# barrier log still records `rocq compile …` (the wrapper is invisible to the log).
#
#   ROCQ_GUARD_REAL     the real `rocq` to exec (cc-actor.sh sets it); when unset, the
#                       first `rocq` on PATH that is not this script
#   ROCQ_GUARD_MEM_KB   RLIMIT_AS (ulimit -v) per process, KiB (default 8388608 = 8 GiB)
#   ROCQ_GUARD_WORKERS  the `rocqworker` pool, `-async-proofs-j` (default 2)
#
# What it enforces, whatever the session does:
#   1. MEMORY CAP  — `ulimit -v` of ROCQ_GUARD_MEM_KB per process; the proof pool inherits
#                    it, so a runaway fails with an allocation error instead of OOMing the VM.
#   2. OOM TARGET  — oom_score_adj=1000 on the job and its children, so bin/mem-watchdog,
#                    which sweeps only heavy groups, can end a runaway before the kernel
#                    OOM-killer picks a victim (it never touches `rocq` otherwise).
#   3. WORKER CAP  — `-async-proofs-j N` (Rocq 9.2, stmargs.ml) bounds the proof pool per
#                    process; the pool is what eats memory, not the master.
# The value is overridable because §8 of design/2026-12-17-fix.md settles it from one real
# model build. `heavy`'s 1.5 GiB default is too low for a theories tree; 8 GiB is a
# deliberate start, and the cap is confirmed against Rocq 9.2's documented `-async-proofs-j`.
set -u

MEM_KB=${ROCQ_GUARD_MEM_KB:-8388608}       # 8 GiB per process
WORKERS=${ROCQ_GUARD_WORKERS:-2}
REAL=${ROCQ_GUARD_REAL:-}

if [ -z "$REAL" ]; then
  # Find the real rocq: the first on PATH that is not this wrapper (a direct call,
  # without cc-actor.sh, is rare; the launcher always sets ROCQ_GUARD_REAL).
  self=$(readlink -f -- "$0" 2>/dev/null || echo "$0")
  IFS=: read -r -a dirs <<<"$PATH"
  for d in "${dirs[@]}"; do
    c="$d/rocq"
    [ -x "$c" ] || continue
    [ "$(readlink -f -- "$c" 2>/dev/null || echo "$c")" = "$self" ] && continue
    REAL=$c
    break
  done
fi
[ -n "$REAL" ] || { echo "rocq-guard: no real rocq to run (set ROCQ_GUARD_REAL)" >&2; exit 127; }

ulimit -v "$MEM_KB" 2>/dev/null || echo "rocq-guard: warning: could not set ulimit -v $MEM_KB" >&2
echo 1000 > /proc/self/oom_score_adj 2>/dev/null || true

# Cap the proof-worker pool for the subcommand that spawns it; the other shapes
# (`--version`, `--help`, `dep`) get no flag, which Rocq rejects for some of them.
if [ "${1:-}" = "compile" ]; then
  exec "$REAL" compile -async-proofs-j "$WORKERS" "${@:2}"
fi
exec "$REAL" "$@"
