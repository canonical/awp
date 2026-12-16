# Install outside /root so the workshop user can execute the native binary.
#
# Pinned and verified, never `curl | bash`: the release manifest of
# CLAUDE_CODE_VERSION is checked against Anthropic's release signing key
# (fingerprint pinned below, as published in the Claude Code setup docs,
# "Binary integrity and code signing"), and the binary against the sha256 the
# signed manifest lists. install.sh itself is not used: it is a moving script
# (no stable digest to pin) that always fetches the `latest` binary first. To
# move to another release, change CLAUDE_CODE_VERSION only (the README takes
# the same value, auto-wp.py substitutes it) and `workshop refresh`.
(
    set -eu
    set -o pipefail
    umask 022
    # renovate: datasource=npm depName=@anthropic-ai/claude-code
    CLAUDE_CODE_VERSION=2.1.345
    CLAUDE_CODE_KEY=31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE
    if ! command -v claude >/dev/null; then
        command -v gpg >/dev/null || apt-get install gnupg
        case "$(uname -m)" in
            x86_64|amd64) platform=linux-x64 ;;
            aarch64|arm64) platform=linux-arm64 ;;
            *) echo "Claude Code: unsupported architecture $(uname -m)" >&2; exit 1 ;;
        esac
        base=https://downloads.claude.ai/claude-code-releases/$CLAUDE_CODE_VERSION
        tmp=$(mktemp -d)
        trap 'rm -rf "$tmp"' EXIT
        curl -fsSL -o "$tmp/key.asc" https://downloads.claude.ai/keys/claude-code.asc
        curl -fsSL -o "$tmp/manifest.json" "$base/manifest.json"
        curl -fsSL -o "$tmp/manifest.json.sig" "$base/manifest.json.sig"
        export GNUPGHOME="$tmp/gnupg"
        install -d -m 700 "$GNUPGHOME"
        gpg --batch --quiet --import "$tmp/key.asc"
        # VALIDSIG ends with the primary key's fingerprint: a good signature
        # by any other key (or a key the download swapped) is refused.
        gpg --batch --status-fd 1 --verify "$tmp/manifest.json.sig" "$tmp/manifest.json" 2>/dev/null \
            | grep -q "^\[GNUPG:\] VALIDSIG .* $CLAUDE_CODE_KEY\$" \
            || { echo "Claude Code: manifest signature not valid for $CLAUDE_CODE_KEY" >&2; exit 1; }
        manifest=$(tr -d '\n\r' < "$tmp/manifest.json")
        [[ $manifest =~ \"version\"[[:space:]]*:[[:space:]]*\"$CLAUDE_CODE_VERSION\" ]] \
            || { echo "Claude Code: manifest is not version $CLAUDE_CODE_VERSION" >&2; exit 1; }
        [[ $manifest =~ \"$platform\"[[:space:]]*:[[:space:]]*[{][^{}]*\"checksum\"[[:space:]]*:[[:space:]]*\"([a-f0-9]{64})\" ]] \
            || { echo "Claude Code: no $platform in the manifest" >&2; exit 1; }
        checksum=${BASH_REMATCH[1]}
        curl -fsSL -o "$tmp/claude" "$base/$platform/claude"
        echo "$checksum  $tmp/claude" | sha256sum -c --quiet -
        chmod 755 "$tmp/claude"
        install -d -m 755 /opt/autowp/claude
        # The verified binary installs itself (launcher, versions directory),
        # as install.sh would make it do; the result is checked again below.
        (cd "$tmp" && HOME=/opt/autowp/claude "$tmp/claude" install "$CLAUDE_CODE_VERSION")
        installed=$(readlink -f /opt/autowp/claude/.local/bin/claude)
        echo "$checksum  $installed" | sha256sum -c --quiet -
        ln -sf /opt/autowp/claude/.local/bin/claude /usr/local/bin/claude
    fi
    claude --version
)
