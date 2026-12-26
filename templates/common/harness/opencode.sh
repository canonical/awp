# Install outside /root so the workshop user can execute the native binary.
#
# Pinned and verified, never `curl | bash`: the OpenCode V2 release
# OPENCODE_VERSION is downloaded from its GitHub release and checked against
# the SHA256SUMS published with that release. (The opencode.ai/v2/install
# script takes the same version but downloads from npm without any check.)
# To move to another release, change OPENCODE_VERSION only (the README takes
# the same value, auto-wp.py substitutes it) and `workshop refresh`.
(
    set -eu
    set -o pipefail
    umask 022
    # renovate: datasource=github-releases depName=anomalyco/opencode extractVersion=^v(?<version>.+)$
    OPENCODE_VERSION=2.6.7
    if ! command -v opencode >/dev/null; then
        case "$(uname -m)" in
            x86_64|amd64) asset=opencode-linux-x64
                          grep -qw avx2 /proc/cpuinfo || asset=$asset-baseline ;;
            aarch64|arm64) asset=opencode-linux-arm64 ;;
            *) echo "OpenCode: unsupported architecture $(uname -m)" >&2; exit 1 ;;
        esac
        base=https://github.com/anomalyco/opencode/releases/download/v$OPENCODE_VERSION
        tmp=$(mktemp -d)
        trap 'rm -rf "$tmp"' EXIT
        curl -fsSL -o "$tmp/$asset.tar.gz" "$base/$asset.tar.gz"
        curl -fsSL -o "$tmp/SHA256SUMS" "$base/SHA256SUMS"
        # Exactly the asset's line; no line at all fails (no "--ignore-missing").
        (cd "$tmp" && grep -E "^[0-9a-f]{64}  $asset\.tar\.gz\$" SHA256SUMS | sha256sum -c --quiet -)
        install -d -m 755 /opt/autowp/opencode/.opencode/bin
        tar -xzf "$tmp/$asset.tar.gz" -C "$tmp" opencode
        install -m 755 "$tmp/opencode" /opt/autowp/opencode/.opencode/bin/opencode
        ln -sf /opt/autowp/opencode/.opencode/bin/opencode /usr/local/bin/opencode
    fi
    version=$(opencode --version)
    case "$version" in
        "opencode v2."*|2.*) printf '%s\n' "$version" ;;
        *) echo "OpenCode V2 required; found $version" >&2; exit 1 ;;
    esac
)
