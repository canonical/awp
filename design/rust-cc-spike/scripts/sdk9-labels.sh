#!/bin/sh
# sdk9-labels.sh <out dir> <stem>...: each split_vc sub-goal of creusot-std's str_iter .coma files
# (as why3find splits them: compute_specified, then split_vc), one line per child: its index, its
# `[@expl:…]` label and the end of its goal. Under sdk9-env.sh, on $WORK/creusot.
set -u
O=$1; shift; mkdir -p "$O"
C=$WORK/creusot; SW=$HOME/.local/share/creusot
PRE=$(dirname "$(dirname "$(find "$SW" -path '*creusot/creusot/prelude.coma' | head -1)")")
for st in "$@"; do
  f=$(find "$C/tests/creusot-std/verif/creusot_std_rlib/std/str_iter" -name "$st.coma" | head -1)
  od=$O/$st; rm -rf "$od"; mkdir -p "$od"
  opam exec --switch="$SW" -- why3 -C "$HOME/.config/creusot/why3.conf" prove -L "$PRE" \
    --warn-off=unused_variable --warn-off=clone_not_abstract --warn-off=axiom_abstract \
    -a compute_specified -a split_vc -D why3 -o "$od" "$f" > "$od.log" 2>&1
  python3 - "$od" "$st" > "$O/$st.labels.txt" <<'PY'
import os, re, sys
od, st = sys.argv[1:3]
tasks = sorted(os.listdir(od), key=lambda x: [int(n) for n in re.findall(r"\d+", x)])
for i, t in enumerate(tasks):
    txt = open(os.path.join(od, t)).read()
    g = txt[txt.rfind("goal "):]
    m = re.findall(r"\[@expl:([^\]]*)\]", g)
    loc = re.findall(r'\[#"[^"]*" (\d+) (\d+) (\d+) (\d+)\]', g)
    print(i, (m[0] if m else "?"), "line=%s" % (loc[0][0] if loc else "?"), re.sub(r"\s+", " ", g)[-260:])
PY
done
