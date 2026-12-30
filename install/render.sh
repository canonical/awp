#!/usr/bin/env bash
# The release side of the installers (design/easy-install.md §4): the checks
# of a release tag, the source archive, the rendering of the installer
# templates and SHA256SUMS. .github/workflows/release.yml,
# .github/workflows/installers.yml and tests/test_installers.py all call this
# script, so that the tests run what the release runs.
#
#   install/render.sh check-tag TAG [--main-ref REF]
#       Fail unless TAG is v<VERSION> or v<VERSION>-rc<N> (VERSION of
#       auto-wp.py at TAG), the tag's commit is an ancestor of REF (default
#       origin/main), and design/release-notes/v<VERSION>.md exists at TAG;
#       for a final tag (no -rc), the notes hold no "TO BE FILLED" section
#       (the record of the level-3 run, CONTRIBUTING.md, Make a release).
#       Prints version=, tag=, commit=, prerelease= lines (for $GITHUB_OUTPUT).
#   install/render.sh archive TAG OUTDIR [REF]
#       git archive of REF (default TAG), prefix awp-<version>/, through
#       gzip -n, as OUTDIR/awp-<version>.tar.gz; prints its path. <version>
#       is TAG without its v.
#   install/render.sh render TEMPLATE OUT NAME=VALUE...
#       Copy TEMPLATE to OUT with each @NAME@ replaced by VALUE. Only the
#       placeholders of design/easy-install.md §4.2 are accepted, each value
#       is checked for its form, and the rendering fails if any @[A-Z0-9_]+@
#       remains in OUT.
#   install/render.sh sha256 FILE
#       Print the sha256 of FILE.
#   install/render.sh sums DIR
#       Write DIR/SHA256SUMS: the sha256 of the release assets in DIR
#       (awp-*.tar.gz, install.sh, install.ps1), in the format `sha256sum -c`
#       reads.
#   install/render.sh multipass-version TEMPLATE
#       Print the MULTIPASS_VERSION= value of TEMPLATE (the Renovate line).
#   install/render.sh assets OUTDIR [--tag TAG] [--ref REF]
#                     [--multipass-pkg-sha256 SHA]
#       The release assets in OUTDIR: the archive of REF (default TAG) as
#       TAG (default v<VERSION of auto-wp.py at REF, default HEAD>), then
#       install.sh and install.ps1 rendered from the templates next to this
#       script (each one that exists), then SHA256SUMS. release.yml runs it
#       on the release's tag; installers.yml and the tests on the checked-out
#       commit.
#
# Exit status: 0 done, 1 a check failed, 2 usage error.
set -euo pipefail

die() { printf 'render: %s\n' "$*" >&2; exit 1; }
usage_error() { printf 'render: %s (see the header of %s)\n' "$*" "$0" >&2; exit 2; }

sha256_of() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | awk '{ print $1 }'
    else
        shasum -a 256 "$1" | awk '{ print $1 }'
    fi
}

# The version of auto-wp.py at a git revision.
version_at() {
    git show "$1:auto-wp.py" | sed -n 's/^VERSION = "\([^"]*\)"$/\1/p' | head -n 1
}

check_tag() {
    local tag=$1 main_ref=$2 version commit notes
    version=$(version_at "$tag") || die "no auto-wp.py at $tag"
    [ -n "$version" ] || die "no VERSION line in auto-wp.py at $tag"
    case $tag in
        "v$version") prerelease=false ;;
        "v$version"-rc*)
            [[ ${tag#"v$version"-rc} =~ ^[1-9][0-9]*$ ]] \
                || die "tag $tag: the suffix must be -rc<N>, N a positive number"
            prerelease=true ;;
        *) die "tag $tag does not match VERSION $version of auto-wp.py (v$version or v$version-rc<N>)" ;;
    esac
    commit=$(git rev-parse --verify "$tag^{commit}") || die "no commit for $tag"
    git rev-parse --verify --quiet "$main_ref^{commit}" >/dev/null \
        || die "no ref $main_ref to check the tag against"
    git merge-base --is-ancestor "$commit" "$main_ref" \
        || die "the commit of $tag ($commit) is not on $main_ref"
    git cat-file -e "$tag:design/release-notes/v$version.md" 2>/dev/null \
        || die "design/release-notes/v$version.md does not exist at $tag"
    if [ "$prerelease" = false ]; then
        notes=$(git show "$tag:design/release-notes/v$version.md")
        case $notes in
            *"TO BE FILLED"*) die "design/release-notes/v$version.md at $tag still has a section TO BE FILLED: a final release records its level-3 run first" ;;
        esac
    fi
    printf 'version=%s\ntag=%s\ncommit=%s\nprerelease=%s\n' "${tag#v}" "$tag" "$commit" "$prerelease"
}

archive() {
    local tag=$1 out=$2 ref=${3:-$1} version
    version=${tag#v}
    [ -d "$out" ] || die "$out is not a directory"
    git rev-parse --verify --quiet "$ref^{commit}" >/dev/null || die "no commit for $ref"
    git archive --format=tar --prefix="awp-$version/" "$ref" | gzip -n -9 >"$out/awp-$version.tar.gz"
    printf '%s\n' "$out/awp-$version.tar.gz"
}

assets() {
    local out=$1 tag='' ref='' mp='' here commit version tarball_sha mp_args=()
    shift
    while [ $# -gt 0 ]; do
        case $1 in
            --tag) [ $# -ge 2 ] || usage_error "--tag needs a value"; tag=$2; shift 2 ;;
            --ref) [ $# -ge 2 ] || usage_error "--ref needs a value"; ref=$2; shift 2 ;;
            --multipass-pkg-sha256) [ $# -ge 2 ] || usage_error "--multipass-pkg-sha256 needs a value"; mp=$2; shift 2 ;;
            *) usage_error "unknown argument: $1" ;;
        esac
    done
    [ -n "$ref" ] || ref=${tag:-HEAD}
    [ -n "$tag" ] || tag=v$(version_at "$ref")
    commit=$(git rev-parse --verify "$ref^{commit}") || die "no commit for $ref"
    version=${tag#v}
    mkdir -p "$out"
    archive "$tag" "$out" "$ref" >/dev/null
    tarball_sha=$(sha256_of "$out/awp-$version.tar.gz")
    here=$(cd "$(dirname "$0")" && pwd)
    [ -z "$mp" ] || mp_args=("MULTIPASS_PKG_SHA256=$mp")
    render "$here/install.sh.in" "$out/install.sh" "AWP_VERSION=$version" "AWP_TAG=$tag" \
        "AWP_COMMIT=$commit" "AWP_TARBALL_SHA256=$tarball_sha" ${mp_args[@]+"${mp_args[@]}"}
    chmod 755 "$out/install.sh"
    if [ -f "$here/install.ps1.in" ]; then
        render "$here/install.ps1.in" "$out/install.ps1" "AWP_VERSION=$version" "AWP_TAG=$tag" \
            "AWP_COMMIT=$commit" "AWP_TARBALL_SHA256=$tarball_sha" \
            "AWP_INSTALL_SH_SHA256=$(sha256_of "$out/install.sh")"
    fi
    sums "$out"
}

# check_value NAME VALUE: the form each placeholder's value must have.
check_value() {
    local name=$1 value=$2
    case $name in
        AWP_VERSION)
            [[ $value =~ ^[0-9]+\.[0-9]+\.[0-9]+(-rc[1-9][0-9]*)?$ ]] || die "$name: not a version: $value" ;;
        AWP_TAG)
            [[ $value =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-rc[1-9][0-9]*)?$ ]] || die "$name: not a tag: $value" ;;
        AWP_COMMIT)
            [[ $value =~ ^[0-9a-f]{40}$ ]] || die "$name: not a full commit id: $value" ;;
        AWP_TARBALL_SHA256|AWP_INSTALL_SH_SHA256|MULTIPASS_PKG_SHA256)
            [[ $value =~ ^[0-9a-f]{64}$ ]] || die "$name: not a sha256: $value" ;;
        *) die "unknown placeholder name: $name" ;;
    esac
}

render() {
    local template=$1 out=$2 text pair name value left
    shift 2
    [ -f "$template" ] || die "no template $template"
    text=$(cat "$template"; printf x)
    text=${text%x}
    for pair in "$@"; do
        case $pair in
            *=*) name=${pair%%=*}; value=${pair#*=} ;;
            *) usage_error "not NAME=VALUE: $pair" ;;
        esac
        check_value "$name" "$value"
        text=${text//@"$name"@/$value}
    done
    left=$(printf '%s' "$text" | grep -o '@[A-Z0-9_]*@' | sort -u | tr '\n' ' ' || true)
    [ -z "$left" ] || die "$template: placeholders left after rendering: $left"
    printf '%s' "$text" >"$out"
}

sums() {
    local dir=$1 f n=0
    [ -d "$dir" ] || die "$dir is not a directory"
    (
        cd "$dir"
        : >SHA256SUMS.tmp
        for f in awp-*.tar.gz install.sh install.ps1; do
            [ -f "$f" ] || continue
            printf '%s  %s\n' "$(sha256_of "$f")" "$f" >>SHA256SUMS.tmp
        done
        mv SHA256SUMS.tmp SHA256SUMS
    )
    n=$(wc -l <"$dir/SHA256SUMS")
    [ "$n" -gt 0 ] || die "no release asset in $dir"
    cat "$dir/SHA256SUMS"
}

[ $# -ge 1 ] || usage_error "no command"
cmd=$1
shift
case $cmd in
    check-tag)
        [ $# -ge 1 ] || usage_error "check-tag needs a TAG"
        tag=$1 main_ref=origin/main
        shift
        while [ $# -gt 0 ]; do
            case $1 in
                --main-ref) [ $# -ge 2 ] || usage_error "--main-ref needs a value"; main_ref=$2; shift 2 ;;
                *) usage_error "unknown argument: $1" ;;
            esac
        done
        check_tag "$tag" "$main_ref" ;;
    archive)
        [ $# -eq 2 ] || [ $# -eq 3 ] || usage_error "archive needs TAG and OUTDIR"
        archive "$@" ;;
    assets)
        [ $# -ge 1 ] || usage_error "assets needs an OUTDIR"
        assets "$@" ;;
    render)
        [ $# -ge 2 ] || usage_error "render needs TEMPLATE and OUT"
        render "$@" ;;
    sha256)
        [ $# -eq 1 ] || usage_error "sha256 needs a FILE"
        sha256_of "$1" ;;
    sums)
        [ $# -eq 1 ] || usage_error "sums needs a DIR"
        sums "$1" ;;
    multipass-version)
        [ $# -eq 1 ] || usage_error "multipass-version needs a TEMPLATE"
        v=$(sed -n 's/^[[:space:]]*MULTIPASS_VERSION=\([0-9][0-9.]*\)$/\1/p' "$1" | head -n 1)
        [ -n "$v" ] || die "no MULTIPASS_VERSION= line in $1"
        printf '%s\n' "$v" ;;
    -h|--help) sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//' ;;
    *) usage_error "unknown command: $cmd" ;;
esac
