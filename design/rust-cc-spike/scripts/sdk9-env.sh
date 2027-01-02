# Sourced by the sdk9-* scripts (creusot-sdk-plan.md §7 steps 1, 2 and 7: the first SDK's tree,
# P1-P7, P14 and patch P15, without P8). The spike slot runs one job at a time, but other spike
# jobs (patch P16's phase 2) run between ours and some of them reuse the Creusot installed by the
# job before (no setup.sh). So every sdk9 job has its own HOME, CARGO_HOME, opam root and Creusot
# data dir under $WORK/sdk9 (the slot's $WORK), and never touches the slot's own ~/.cargo/bin,
# ~/.local/share/creusot, ~/.config/creusot, ~/.opam or $WORK/creusot. Only RUSTUP_HOME is shared
# (toolchains are added, never removed). The outputs go to $OUT/sdk9-<tag>/ (spike-fetch takes the
# whole of $OUT), set by the caller as SDK9_TAG.
if [ -z "${SDK9_REAL_HOME:-}" ]; then
  SDK9_REAL_HOME=$HOME
  SDK9_SLOT_WORK=${WORK:-$HOME/spike/work}
  SDK9_SLOT_OUT=${OUT:-$SDK9_SLOT_WORK/evidence}
  export SDK9_REAL_HOME SDK9_SLOT_WORK SDK9_SLOT_OUT
fi
SDK9_B=$SDK9_SLOT_WORK/sdk9
export HOME=$SDK9_B/home
export RUSTUP_HOME=$SDK9_REAL_HOME/.rustup
export CARGO_HOME=$HOME/.cargo
unset XDG_DATA_HOME XDG_CONFIG_HOME XDG_CACHE_HOME CREUSOT_DATA_HOME OPAMROOT OPAMSWITCH
mkdir -p "$CARGO_HOME/bin"
cat > "$CARGO_HOME/env" <<EOF
export RUSTUP_HOME="$RUSTUP_HOME"
export CARGO_HOME="$CARGO_HOME"
case ":\$PATH:" in *":$CARGO_HOME/bin:"*) ;; *) export PATH="$CARGO_HOME/bin:$SDK9_REAL_HOME/.cargo/bin:\$PATH";; esac
EOF
case ":$PATH:" in *":$CARGO_HOME/bin:"*) ;; *) export PATH="$CARGO_HOME/bin:$SDK9_REAL_HOME/.cargo/bin:$PATH";; esac
export WORK=$SDK9_B/work
export OUT=$SDK9_SLOT_OUT/sdk9-${SDK9_TAG:?SDK9_TAG unset}
mkdir -p "$WORK" "$OUT"
export SDK9_APPLIED=$OUT/applied.txt   # written by setup-sdk9.sh; read by the checks for their patch-set line
