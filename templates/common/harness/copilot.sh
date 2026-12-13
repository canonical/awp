# Pinned and verified, never `curl | bash`: the Copilot CLI release
# COPILOT_VERSION is downloaded from its GitHub release (github/copilot-cli)
# and checked against the SHA256SUMS.txt published with that release; no
# Node is needed. To move to another release, change COPILOT_VERSION only
# (the README takes the same value, auto-wp.py substitutes it) and
# `workshop refresh`.
(
    set -eu
    set -o pipefail
    umask 022
    # renovate: datasource=github-releases depName=github/copilot-cli extractVersion=^v(?<version>.+)$
    COPILOT_VERSION=1.0.125
    export PATH="/usr/local/bin:$PATH"
    if ! command -v copilot >/dev/null; then
        unset GITHUB_TOKEN GH_TOKEN COPILOT_GITHUB_TOKEN
        case "$(uname -m)" in
            x86_64|amd64) asset=copilot-linux-x64 ;;
            aarch64|arm64) asset=copilot-linux-arm64 ;;
            *) echo "Copilot CLI: unsupported architecture $(uname -m)" >&2; exit 1 ;;
        esac
        base=https://github.com/github/copilot-cli/releases/download/v$COPILOT_VERSION
        tmp=$(mktemp -d)
        trap 'rm -rf "$tmp"' EXIT
        curl -fsSL -o "$tmp/$asset.tar.gz" "$base/$asset.tar.gz"
        curl -fsSL -o "$tmp/SHA256SUMS.txt" "$base/SHA256SUMS.txt"
        # Exactly the asset's line; no line at all fails (no "--ignore-missing").
        (cd "$tmp" && grep -E "^[0-9a-f]{64}  $asset\.tar\.gz\$" SHA256SUMS.txt | sha256sum -c --quiet -)
        tar -xzf "$tmp/$asset.tar.gz" -C "$tmp" copilot
        install -m 755 "$tmp/copilot" /usr/local/bin/copilot
    fi
    copilot --version
)
