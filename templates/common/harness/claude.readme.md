<!-- The README text of one harness: auto-wp.py substitutes each section
     into the placeholder of the same name in the language layer's
     README.md (design/auto-wp.md 3.4). A section ends at the next marker
     or at end of file; its single trailing newline is not part of it,
     and an empty section is a placeholder that expands to nothing. -->

<!-- HARNESS -->
Claude Code

<!-- HARNESS_INSTALL -->
command -v claude >/dev/null || { curl -fsSL -o /tmp/claude-install.sh https://claude.ai/install.sh &&
    bash /tmp/claude-install.sh {{HARNESS_VERSION}}; }

<!-- HARNESS_START -->
# --dangerously-skip-permissions: only in this disposable container, never on the host
claude --dangerously-skip-permissions

<!-- HARNESS_LOGIN -->
On first start, log in using the URL and code printed by Claude Code. Login stays in the container. Never copy the host's `~/.claude/.credentials.json` into it.

<!-- HARNESS_HOST -->
`--dangerously-skip-permissions` belongs only in a disposable container or workshop, where the agent reaches only the container, the mounted project and the network (the container is not confined from the network). Outside a container, never use it: start `claude` with its default permission mode and approve actions individually, or `claude --permission-mode acceptEdits` with a `permissions.allow` list in `.claude/settings.json` for the few commands a campaign repeats (for example `"Bash(git commit:*)"`) and a `permissions.deny` list for what it must never run (for example `"Bash(git push:*)"`, `"Bash(curl:*)"`).
