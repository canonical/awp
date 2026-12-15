# Tests

Back to the [README](../README.md). The test plan is
[`design/tests.md`](../design/tests.md); how to contribute is in
[CONTRIBUTING.md](../CONTRIBUTING.md).

## Host tests

```
python3 -m pip install -r tests/requirements.txt  # test-only YAML parser
make test        # program and template tests (seconds)
make help        # every target: container tests, campaigns, SDK builds
```

## Campaign tests in Workshop

Two tests run a real campaign in the [Workshop](https://ubuntu.com/workshop/docs/)
of a freshly generated project, as a user would: GNU gzip 1.9 with Frama-C
([`design/gzip-test.md`](../design/gzip-test.md) §7), and sudo-rs v0.2.15 with Creusot
([`design/sudo-rs-test.md`](../design/sudo-rs-test.md)). The toolchains come from the
SDK Store, not from this repository.

### 1. Host set-up, once

LXD 6.8 or later and Workshop (amd64), as in the generated projects' README:

```bash
sudo snap refresh lxd --channel=6/stable   # or: sudo snap install lxd --channel=6/stable
sudo lxd init --auto                       # if LXD was never initialised
sudo snap install --classic workshop
lxc version                                # client and server 6.x
```

Your user must be in the `lxd` group. To see which SDK revisions the Store
serves, per base (`ubuntu@24.04`, `ubuntu@26.04`):

```bash
for i in rocq lean creusot frama-c-sdk; do sdk info $i; done
```

A base missing from a channel makes `workshop launch` fail with
`"<SDK>" SDK: Revision not found`. In a generated project,
`bin/preflight.sh` checks all of this before the launch and prints the
command that fixes each failure.

### 2. The Claude token, once

The campaigns run Claude Code inside the workshop with a long-lived token of
your Claude subscription, separate from your own login
([`design/tests.md`](../design/tests.md) §7.1). In your own terminal:

```bash
claude setup-token                         # sign in through the browser; it prints the token
install -d -m 700 ~/.config/auto-wp
install -m 600 /dev/null ~/.config/auto-wp/claude-oauth-token
nano ~/.config/auto-wp/claude-oauth-token  # paste the token on one line
date -u +%F > ~/.config/auto-wp/claude-oauth-token.created
ls -l ~/.config/auto-wp/                   # -rw------- claude-oauth-token
```

The tests only check that the file exists, is not empty and has mode 600 or
400; `AUTOWP_TOKEN_FILE=<path>` points them at another file. With
`HARNESS=opencode` the default file is `~/.config/auto-wp/opencode-provider-key`
(provider API key); with `HARNESS=agy` it is `~/.config/auto-wp/agy-api-key`
(Gemini API key, exported as `GEMINI_API_KEY`). The token is
streamed through stdin into a tmpfs file in the workshop, read by the
launcher, then deleted; it never appears on a command line or in LXD's
configuration, and check K2 (G.8, S.6) verifies it was written nowhere.

### 3. Run

```bash
make smoke-c-gzip-ws                       # gzip: 96-hour /time-loop, stopped after 98 h at most
make sudo-rs-rust-ws                       # sudo-rs: 96 hours + 30 min for the report
```

or directly, `WORKSHOP=1 tests/c/gzip-test.sh` and
`WORKSHOP=1 tests/rust/sudo-rs-test.sh`. The `make` targets
keep a log in `tests/out/`. Both can run at the same time (each has its own
workshop); 16 GB of RAM is tight for two, 32 GB is comfortable.

| Variable | Effect |
|---|---|
| `SETUP_ONLY=1` | Stop after the setup checks: no token, no Claude Code, a few minutes. Use it first on a new host. |
| `GZIP_HOURS=<n>` | gzip budget in hours (default 96; stopped at n + 2 h) |
| `SUDORS_HOURS=<n>` | sudo-rs budget in hours (default 96; stopped at n + 30 min, or after 30 idle minutes) |
| `KEEP=1` | Keep the workshop and the project at the end, to inspect them |
| `WORKSHOP_DIR=<dir>` | Generate the project in `<dir>` instead of a new directory under `~/.awp` |
| `WORKSHOP_BASE=ubuntu@26.04` | Rewrite the definition's `base:` (default as generated, `ubuntu@24.04`) |
| `WORKSHOP_TRY="rocq lean"` | Use `try-<name>` SDKs packed on this host with `sdkcraft try` instead of the Store |
| `IDLE_S=<s>` | Stop early when the transcript has been idle that long (default 1800) |

### 4. What a run does

1. Generates the project on the host with `auto-wp.py --c --harness "$HARNESS"`
   (or `--rust` instead of `--c`), in a
   new private directory `~/.awp/autowp-<project>-ws.XXXXXX/` (W.1). It is on
   disk on purpose: `/tmp` may be a tmpfs, where a reboot would lose the
   campaign's work and the files would take RAM.
2. Adds the apt packages the code needs to
   `.workshop/autowp-packages/hooks/setup-base` (`unzip` for gzip,
   `libpam0g-dev` for sudo-rs), as the generated README tells users to.
3. `workshop launch autowp`: the SDKs are downloaded once per host (about 40
   minutes the first time, 3 minutes after), and the workshop must reach
   `ready` (W.2). W.3 checks the toolchain is the SDK's, and W.5 that a file
   the `workshop` user commits under `/project` belongs to you on the host.
4. Fetches the code to analyse and checks it (G.0: gzip's archive, checksum
   and signature; S.0: sudo-rs at its pinned commit), installs Claude Code,
   moves the token in.
5. Starts Claude Code in `tmux` in the workshop and types the campaign
   request, then waits for it to finish.
6. Runs the checks on the result (G.1–G.11, S.1–S.8; the tables are in the
   two specs), prints `SUMMARY: <passed>, <failed>, <skipped>`, and removes
   the workshop and the project directory unless `KEEP=1`.

### 5. Watch a running campaign

```bash
cd ~/.awp/autowp-gzip-analyze-ws.*/gzip-analyze      # or ...sudo-rs-analyze-ws.*/sudo-rs-analyze
workshop exec autowp -- tmux capture-pane -p -t autowp | tail -40   # the Claude Code screen
workshop shell                                       # then: tmux attach -r -t autowp (read-only)
```

Detach from `tmux` with `Ctrl-b d`; do not type into the session, the test
is driving it. The campaign's files are in the project directory on the
host, which the workshop sees as `/project`.
