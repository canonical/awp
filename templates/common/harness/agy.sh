# Install outside /root so the workshop user can execute the native binary.
#
# Pinned and verified, never `curl | bash`: the Antigravity CLI release
# AGY_VERSION (build AGY_BUILD) is downloaded directly from Google's release
# storage bucket and checked against the pinned sha256 digest for this
# architecture. (install.sh fetches a moving manifest with a sha512 and pipes
# into `agy install`; no GitHub release or npm package publishes the build ID,
# so AGY_VERSION, AGY_BUILD and the two sha256 digests are bumped together.)
# Installing root-owned mode 0755 under /opt/autowp/agy/bin also prevents a
# non-root workshop user from self-replacing the binary during a campaign.
# To move to another release, update AGY_VERSION, AGY_BUILD and the sha256
# values here (and the matching build ID and digests in agy.readme.md; the
# README takes AGY_VERSION from this file via auto-wp.py) and `workshop refresh`.
(
    set -eu
    set -o pipefail
    umask 022
    AGY_VERSION=1.5.31
    AGY_BUILD=6688508300099584
    if ! command -v agy >/dev/null; then
        case "$(uname -m)" in
            x86_64|amd64)
                platform=linux-x64
                archive=cli_linux_x64.tar.gz
                sha256=5aa8b7ef5fe9c5d008bfceeb9db6ad9519f5a4be4b32d15711e5991e9138d076
                ;;
            aarch64|arm64)
                platform=linux-arm
                archive=cli_linux_arm64.tar.gz
                sha256=821aa8ed33fc494b53f178b1a77b6fb9e9bbb4fd3f9e41ea32fb6ded19be4d08
                ;;
            *) echo "Antigravity CLI: unsupported architecture $(uname -m)" >&2; exit 1 ;;
        esac
        url="https://storage.googleapis.com/antigravity-public/antigravity-cli/$AGY_VERSION-$AGY_BUILD/$platform/$archive"
        tmp=$(mktemp -d)
        trap 'rm -rf "$tmp"' EXIT
        curl -fsSL -o "$tmp/$archive" "$url"
        echo "$sha256  $tmp/$archive" | sha256sum -c --quiet -
        tar -xzf "$tmp/$archive" -C "$tmp" antigravity
        install -d -m 755 /opt/autowp/agy/bin
        install -m 755 "$tmp/antigravity" /opt/autowp/agy/bin/agy
        ln -sf /opt/autowp/agy/bin/agy /usr/local/bin/agy
    fi
    agy --version
)
