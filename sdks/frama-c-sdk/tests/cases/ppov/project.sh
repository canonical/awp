#!/usr/bin/env bash
# project.sh <dir>: lay, in <dir>, a small cc project for the ppov-* checks:
# bin/ (the shipped scripts, copied by run.sh into bin/ beside this file),
# frama-c-patches/ (the patch set, copied by run.sh beside this file),
# src/ (the units of this directory), p-cc7/toe.json and its baseline,
# p-acsl/ with pp-args.tsv, the insertion files, the three ledgers, and
# verify.sh, which runs a unit as a banked run does:
#   verify.sh <unit> <log> [<analysis options>...]
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
D=$1
mkdir -p "$D/bin" "$D/src" "$D/p-cc7/repro" "$D/p-acsl/insertions" "$D/p-acsl/logs"
cp "$HERE"/bin/* "$D/bin/"
cp -a "$HERE/frama-c-patches" "$D/frama-c-patches"
cp "$HERE"/fill.c "$HERE"/k5.c "$HERE"/eof.c "$HERE"/ghost.c "$HERE"/cwd.c "$HERE"/comma.c "$D/src/"
cp "$HERE"/fill.c "$D/src/twin.c"
for u in fill.c k5.c eof.c ghost.c; do cp "$HERE/$u.ins" "$D/p-acsl/insertions/"; done
cp "$HERE/fill.c.ins" "$D/p-acsl/insertions/twin.c.ins"
printf '#error "a stdlib.h of the project root was read"\n' > "$D/stdlib.h"
cd "$D"
(cd src && for f in *; do printf '%s  %s\n' "$(sha256sum "$f" | cut -d' ' -f1)" "$f"; done) > p-cc7/repro/baseline.sha256
cat > p-cc7/toe.json <<J
{"source_dir": "src", "overlay_dir": "p-acsl",
 "baseline": {"kind": "sha256", "anchor": "p-cc7/repro/baseline.sha256", "files": $(wc -l < p-cc7/repro/baseline.sha256)}}
J
{
    printf 'unit\targs\n'
    printf 'fill.c\t["-cpp-extra-args=-DTWIN=0"]\n'
    printf 'twin.c\t["-cpp-extra-args=-DTWIN=1"]\n'
    printf 'k5.c\t["-cpp-extra-args=-DTOY_MAX_FRAME=64"]\n'
    printf 'eof.c\t[]\n'
    printf 'ghost.c\t[]\n'
    printf 'cwd.c\t[]\n'
    printf 'comma.c\t["-cpp-extra-args=-DTOY_A=1,-DTOY_B=2"]\n'
} > p-acsl/pp-args.tsv
printf 'id\ttheorem\tmodule\tgrade\tkind\tunit\tstatus\ttcb\tphi\tevidence\n' > p-acsl/catalogue.tsv
printf 'T1\tToy.load\tToy.lean\tthm\tK1\tfill.c\tPROVEN\t-\tCHECKED\tp-acsl/logs/T1.log\n' >> p-acsl/catalogue.tsv
printf 'id\tkind\tstatement\twhere_used\treducibility\n' > p-acsl/tcb.tsv
printf 'unit\tSA#\tfunction\tverdict\tgoals\tnotes\nfill.c\tT1\tload\tVERIFIED\t-\t-\n' > p-acsl/verdicts.tsv
cat > p-acsl/verify.sh <<'V'
#!/usr/bin/env bash
# verify.sh <unit> <log> [<analysis options>...]: the banked run of a unit.
set -euo pipefail
u=$1 log=$2
shift 2
exec bin/cc-insert.sh run p "$u" --log "$log" -- -wp -wp-rte -wp-prover=alt-ergo,z3 -wp-timeout=10 "$@" \
    -no-asm-contracts -kernel-warn-key=typing:implicit-function-declaration=error
V
chmod +x p-acsl/verify.sh
