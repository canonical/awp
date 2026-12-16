#!/usr/bin/env bash
# End-to-end check (design/tests.md §2, "e2e"): generate a C project, then prove
# a tiny unit with the project's own bin/framac-smoke.sh under the stock
# Frama-C 34.0 of the official image, and require that two mutants of it do
# not prove. No harness, no credential, a few minutes.
#
#   tests/e2e/run.sh                 ENGINE=auto (docker, podman, then bwrap)
#   ENGINE=docker|podman|bwrap|local tests/e2e/run.sh
#
# ENGINE=bwrap needs no daemon: it fetches the pinned image from Docker Hub
# with curl, checks every blob's sha256, unpacks it once under
# E2E_CACHE (default ~/.cache/auto-wp/e2e) and runs Frama-C in it with
# bubblewrap. ENGINE=local uses the frama-c on the PATH (its version is
# reported, not enforced). Logs and WP reports go to E2E_OUT (default
# tests/out/e2e/). KEEP=1 keeps the generated project.
#
# The image is the STOCK Frama-C, not the patched SDK of the campaigns: the
# patch-stamp identity gate (bin/framac-identity.sh, tests/c/identity-test.sh)
# is not exercised here.
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
REPO=$(cd "$HERE/../.." && pwd)

# framac/frama-c:34.0, single-arch linux/amd64 manifest, pushed
# 2026-12-15T00:10:56Z, checked on 2026-12-15 against registry-1.docker.io.
IMAGE_NAME=framac/frama-c
IMAGE_DIGEST=sha256:592fe7451fa13ff977d741d37127ec885e55778e5b69b7b01cb9085508418037
IMAGE="docker.io/$IMAGE_NAME@$IMAGE_DIGEST"
FRAMAC_VERSION=34.0

ENGINE=${ENGINE:-auto}
OUT=${E2E_OUT:-$REPO/tests/out/e2e}
CACHE=${E2E_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/auto-wp/e2e}
KEEP=${KEEP:-0}
# The image ships alt-ergo-free 2.4.3 and no Z3 (opam's switch of the image;
# frama-c -wp-list-provers lists "[Alt-Ergo:]": Why3 1.8.2 does not recognise
# that version, and WP still runs it). Naming z3 would make WP stop with
# "Prover 'z3' not found".
PROVER=${E2E_PROVER:-alt-ergo}
UNIT=$HERE/sum.c

npass=0; nfail=0
pass() { echo "PASS: $1"; npass=$((npass + 1)); }
fail() { echo "FAIL: $1: $2"; nfail=$((nfail + 1)); }
die()  { echo "FAIL: $1: $2"; exit 1; }

# --- engine -------------------------------------------------------------------
if [ "$ENGINE" = auto ]; then
    if command -v docker >/dev/null 2>&1; then ENGINE=docker
    elif command -v podman >/dev/null 2>&1; then ENGINE=podman
    elif command -v bwrap >/dev/null 2>&1 && command -v curl >/dev/null 2>&1; then ENGINE=bwrap
    else die E2E.0 "no docker, podman or bwrap+curl; set ENGINE=local to use the frama-c on the PATH"
    fi
fi
case "$ENGINE" in docker|podman|bwrap|local) ;; *) die E2E.0 "unknown ENGINE=$ENGINE" ;; esac
if [ "$ENGINE" = local ]; then echo "INFO: E2E.0: engine local"; else echo "INFO: E2E.0: engine $ENGINE, image $IMAGE"; fi

ROOTFS=$CACHE/${IMAGE_DIGEST#sha256:}/rootfs

# fetch_rootfs: unpack the pinned image for ENGINE=bwrap (once). Every blob is
# checked against the digest the manifest names, and the manifest against
# IMAGE_DIGEST. Layers are untrusted data: Python's tarfile 'tar' filter
# refuses members that would land outside the root (absolute names, '..',
# or a path through a symlink leading out).
fetch_rootfs() {
    [ -f "$ROOTFS/.complete" ] && return 0
    local dir=$CACHE/${IMAGE_DIGEST#sha256:} token accept
    rm -rf "$dir"; mkdir -p "$dir/blobs" "$ROOTFS"
    token=$(curl -fsS "https://auth.docker.io/token?service=registry.docker.io&scope=repository:$IMAGE_NAME:pull" \
        | python3 -I -c 'import json,sys; print(json.load(sys.stdin)["token"])')
    accept='application/vnd.docker.distribution.manifest.v2+json, application/vnd.oci.image.manifest.v1+json'
    curl -fsS -H "Authorization: Bearer $token" -H "Accept: $accept" \
        -o "$dir/manifest.json" "https://registry-1.docker.io/v2/$IMAGE_NAME/manifests/$IMAGE_DIGEST"
    [ "sha256:$(sha256sum "$dir/manifest.json" | cut -d' ' -f1)" = "$IMAGE_DIGEST" ] \
        || die E2E.0 "manifest digest is not $IMAGE_DIGEST"
    local d n=0
    for d in $(python3 -I -c 'import json,sys; [print(l["digest"]) for l in json.load(open(sys.argv[1]))["layers"]]' "$dir/manifest.json"); do
        n=$((n + 1))
        curl -fsSL -H "Authorization: Bearer $token" -o "$dir/blobs/$n.tgz" \
            "https://registry-1.docker.io/v2/$IMAGE_NAME/blobs/$d"
        [ "sha256:$(sha256sum "$dir/blobs/$n.tgz" | cut -d' ' -f1)" = "$d" ] \
            || die E2E.0 "layer $n: digest is not $d"
    done
    echo "INFO: E2E.0: $n layers fetched and checked, unpacking into $ROOTFS"
    python3 -I - "$ROOTFS" "$dir/blobs" "$n" <<'PY'
import os, shutil, sys, tarfile
root, blobs, n = sys.argv[1], sys.argv[2], int(sys.argv[3])
def rm(p):
    if os.path.isdir(p) and not os.path.islink(p): shutil.rmtree(p)
    elif os.path.lexists(p): os.unlink(p)
for i in range(1, n + 1):
    with tarfile.open(os.path.join(blobs, f"{i}.tgz")) as tf:
        members = tf.getmembers()
        for m in members:                      # whiteouts apply to lower layers
            d, b = os.path.split(m.name)
            if b == ".wh..wh..opq":
                p = os.path.join(root, d)
                if os.path.isdir(p) and not os.path.islink(p):
                    for e in os.listdir(p): rm(os.path.join(p, e))
            elif b.startswith(".wh."):
                rm(os.path.join(root, d, b[4:]))
        for m in members:
            if os.path.basename(m.name).startswith(".wh.") or m.ischr() or m.isblk() or m.isfifo():
                continue
            p = os.path.join(root, m.name)
            if os.path.lexists(p) and not (m.isdir() and os.path.isdir(p) and not os.path.islink(p)):
                rm(p)
            tf.extract(m, root, set_attrs=not m.issym(), filter="tar")
            if m.isdir():
                os.chmod(p, os.stat(p).st_mode | 0o700)
PY
    rm -rf "$dir/blobs"
    touch "$ROOTFS/.complete"
}

# fc_run CMD...: run CMD in the generated project, mounted at /work.
fc_run() {
    case "$ENGINE" in
        docker|podman)
            "$ENGINE" run --rm --network none -v "$PROJ:/work" -w /work "$IMAGE" "$@" ;;
        bwrap)
            bwrap --bind "$ROOTFS" / --dev /dev --proc /proc --tmpfs /tmp \
                --bind "$PROJ" /work --chdir /work \
                --unshare-all --die-with-parent --uid 1000 --gid 1000 \
                --clearenv --setenv HOME /home/opam --setenv USER opam \
                --setenv PATH /usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
                --setenv OPAMYES 1 \
                -- opam exec -- "$@" ;;
        local)
            (cd "$PROJ" && "$@") ;;
    esac
}

case "$ENGINE" in
    docker|podman)
        t0=$SECONDS
        # The image is public: when the stored registry login is refused (a runner's
        # stale Docker Hub credentials), pull again anonymously with an empty config.
        if ! "$ENGINE" pull -q "$IMAGE" >/dev/null; then
            [ "$ENGINE" = docker ] || die E2E.0 "$ENGINE pull $IMAGE failed"
            echo "INFO: E2E.0: docker pull failed; retrying without stored credentials"
            anon=$(mktemp -d)
            DOCKER_CONFIG=$anon docker pull -q "$IMAGE" >/dev/null || { rm -rf "$anon"; die E2E.0 "docker pull $IMAGE failed"; }
            rm -rf "$anon"
        fi
        echo "INFO: E2E.0: image pulled in $((SECONDS - t0)) s" ;;
    bwrap)
        t0=$SECONDS; fetch_rootfs
        echo "INFO: E2E.0: rootfs ready in $((SECONDS - t0)) s" ;;
    local)
        command -v frama-c >/dev/null 2>&1 || die E2E.0 "ENGINE=local: frama-c is not on the PATH" ;;
esac

# --- E2E.1: generate the project ----------------------------------------------
WORK=$(mktemp -d "${TMPDIR:-/tmp}/autowp-e2e.XXXXXX")
PROJ=$WORK/proj
cleanup() {
    if [ "$KEEP" = 1 ]; then echo "INFO: kept $PROJ"; return; fi
    # docker and podman write as the image's opam user: reclaim before removing.
    case "$ENGINE" in docker|podman) [ -d "$PROJ" ] && fc_run chmod -R a+rwX /work >/dev/null 2>&1 || true ;; esac
    rm -rf "$WORK"
}
trap cleanup EXIT
rm -rf "$OUT"; mkdir -p "$OUT"

# auto-wp.py commits the project; give git an identity when it has none.
if [ -z "$(git config user.email 2>/dev/null || true)" ]; then
    export GIT_AUTHOR_NAME=auto-wp-e2e GIT_AUTHOR_EMAIL=e2e@localhost
    export GIT_COMMITTER_NAME=auto-wp-e2e GIT_COMMITTER_EMAIL=e2e@localhost
fi
if python3 "$REPO/auto-wp.py" --c --driver rmf --harness claude "$PROJ" >"$OUT/generate.log" 2>&1 \
        && [ -x "$PROJ/bin/framac-smoke.sh" ]; then
    pass E2E.1
else
    die E2E.1 "auto-wp.py did not generate a project with bin/framac-smoke.sh (see $OUT/generate.log)"
fi

# The units: the original and two mutants of its executable C (never of the
# ACSL). Each substitution must apply exactly once.
mkdir -p "$PROJ/e2e" "$PROJ/e2e-out"
cp "$UNIT" "$PROJ/e2e/sum.c"
mutate() {  # mutate NAME FROM TO
    local count
    count=$(grep -cF -- "$2" "$UNIT" || true)
    [ "$count" = 1 ] || die E2E.0 "mutant $1: '$2' occurs $count times in sum.c, expected 1"
    FROM=$2 TO=$3 python3 -I -c 'import os,sys; s=open(sys.argv[1]).read(); open(sys.argv[2],"w").write(s.replace(os.environ["FROM"], os.environ["TO"], 1))' \
        "$UNIT" "$PROJ/e2e/$1.c"
}
mutate mutant-bound 'for (int i = 0; i < n; i++)' 'for (int i = 0; i <= n; i++)'
mutate mutant-init  'int s = 0;'                  'int s = 1;'
# The opam user of the image is not the owner of the bind mount.
case "$ENGINE" in docker|podman) chmod -R a+rwX "$PROJ" ;; esac

# --- E2E.2: the Frama-C version -----------------------------------------------
ver=$(fc_run frama-c -version 2>&1 | head -1 || true)
echo "INFO: E2E.2: frama-c -version: $ver"
fc_run frama-c -wp-list-provers >"$OUT/wp-list-provers.log" 2>&1 || true
case "$ver" in
    "$FRAMAC_VERSION"*) pass E2E.2 ;;
    *) if [ "$ENGINE" = local ]; then echo "INFO: E2E.2: ENGINE=local, version not enforced"
       else fail E2E.2 "frama-c -version is '$ver', expected $FRAMAC_VERSION"; fi ;;
esac

# --- E2E.3..5: prove the unit, refute the mutants ------------------------------
# smoke NAME: bin/framac-smoke.sh (frama-c -wp -wp-rte, PROVER) on
# e2e/NAME.c, then the same run with -then -report for the artifact. Prints the
# smoke verdict line.
smoke() {
    local name=$1 log=$OUT/$1.smoke.log
    fc_run bin/framac-smoke.sh --prover "$PROVER" "e2e/$name.c" >"$log" 2>&1 || true
    fc_run frama-c -wp -wp-rte -machdep gcc_x86_64 -wp-prover "$PROVER" -wp-timeout 20 \
        "e2e/$name.c" -then -report >"$OUT/$name.wp-report.txt" 2>&1 || true
    grep -E '^SMOKE-(PASS|FAIL|ERROR)' "$log" | tail -1 || echo "SMOKE-ERROR no verdict"
}

v=$(smoke sum)
echo "INFO: E2E.3: sum.c: $v"
case "$v" in
    "SMOKE-PASS 0/0") fail E2E.3 "sum.c produced no goal" ;;
    SMOKE-PASS*)      pass E2E.3 ;;
    *)                fail E2E.3 "sum.c is not fully proved: $v (see $OUT/sum.wp-report.txt)" ;;
esac

i=4
for m in mutant-bound mutant-init; do
    v=$(smoke "$m")
    echo "INFO: E2E.$i: $m.c: $v"
    case "$v" in
        SMOKE-FAIL*) pass "E2E.$i" ;;
        SMOKE-PASS*) fail "E2E.$i" "$m.c proves: the contract is vacuous" ;;
        *)           fail "E2E.$i" "$m.c gave no verdict ($v): not a refutation" ;;
    esac
    i=$((i + 1))
done

echo "SUMMARY: $npass passed, $nfail failed (logs and WP reports in $OUT)"
[ "$nfail" -eq 0 ]
