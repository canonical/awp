<!-- The README text of one harness: auto-wp.py substitutes each section
     into the placeholder of the same name in the language layer's
     README.md (design/auto-wp.md 3.4). A section ends at the next marker
     or at end of file; its single trailing newline is not part of it,
     and an empty section is a placeholder that expands to nothing. -->

<!-- HARNESS -->
Google Antigravity CLI

<!-- HARNESS_INSTALL -->
command -v agy >/dev/null || (cd "$(mktemp -d)" &&
    case "$(uname -m)" in x86_64|amd64) p=linux-x64; a=cli_linux_x64.tar.gz; s=5aa8b7ef5fe9c5d008bfceeb9db6ad9519f5a4be4b32d15711e5991e9138d076 ;; aarch64|arm64) p=linux-arm; a=cli_linux_arm64.tar.gz; s=821aa8ed33fc494b53f178b1a77b6fb9e9bbb4fd3f9e41ea32fb6ded19be4d08 ;; esac &&
    curl -fsSLO "https://storage.googleapis.com/antigravity-public/antigravity-cli/{{HARNESS_VERSION}}-6688508300099584/$p/$a" &&
    echo "$s  $a" | sha256sum -c - && mkdir -p ~/.local/bin && tar -xzf "$a" -C ~/.local/bin antigravity && mv ~/.local/bin/antigravity ~/.local/bin/agy)

<!-- HARNESS_START -->
# --dangerously-skip-permissions: only in this disposable container, never on the host
agy --dangerously-skip-permissions

<!-- HARNESS_LOGIN -->
Inside the container, sign in with `agy login --no-browser` and paste the authorization code from your host browser; the login stays in the container under `~/.gemini/antigravity-cli/`. Alternatively, for headless or API-key use, set `"modelProvider": "gemini"` in `~/.gemini/antigravity-cli/settings.json` and export `GEMINI_API_KEY`. Never copy the host's `~/.gemini/` directory into the container. The SDKs' MCP servers (`framac`, `rocq`, `creusot`, `lean-lsp`) are registered locally at launch (`agy mcp list`).

<!-- HARNESS_HOST -->
`--dangerously-skip-permissions` belongs only in a disposable container or workshop, where the agent reaches only the container, the mounted project and the network. Outside a container, never use it: start `agy` without `--dangerously-skip-permissions` so tool approvals stay enabled, or configure scoped `permissions.allow` and `permissions.deny` rules in `~/.gemini/antigravity-cli/settings.json`.
