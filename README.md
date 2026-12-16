# auto-wp

`auto-wp.py` creates a project directory pre-loaded with the agent skills and
slash commands for a long-running formal-verification campaign, driven by
[Squeeze Loops](https://github.com/canonical/squeeze-loop). In a Squeeze
Loop, disjoint actors check each other's work between an upper bound (the
specification or norm) and a lower bound (a prover or another executable
check), so that a plausible but wrong result is caught. It supports C with
[Frama-C/WP](https://frama-c.com) and [macsl](https://github.com/canonical/macsl),
and Rust with [Creusot](https://github.com/creusot-rs/creusot). The project
runs in a [Workshop](https://ubuntu.com/workshop/docs/) container with the
provers, and works with Claude Code, OpenCode, GitHub Copilot or Google
Antigravity CLI (`agy`). Inside it,
`/time-loop <repo> <hours>` runs an unattended campaign that writes
specifications, proves what it can, and keeps a ledger of verdicts, residues
and suspected tool bugs. The output is evidence to review, not a certificate.

## Status

An early research prototype (first commit 2026-10-28). Versions are tagged
from 0.11.0 on (`v0.11.0`, see the [changelog](CHANGELOG.md)); interfaces
still change.

- `--driver rmf` (NIST RMF risk study, the default) is the main path.
- `--driver fips` (FIPS 140-3) and `--driver cc` (Common Criteria) are
  **experimental**. `auto-wp.py` says so when it generates such a project.
- "EAL7-ready" in the `cc` driver names a simulated CC:2022 EAL7
  evaluation. No certification body takes part, and no certificate is
  granted or implied.

Read [Known limitations](docs/limitations.md) before you rely on a result:
the FIPS level budgets are placeholders, Frama-C runs with unreviewed
patches, and the `cc` sandbox does not confine the network.

## Quick start

On a Linux host, with LXD and Workshop:

```bash
sudo snap install --channel=6/stable lxd
sudo snap install --classic workshop
git clone https://github.com/canonical/awp.git && cd awp
./auto-wp.py --c --driver rmf --harness opencode gzip-1.15-analyze
cd gzip-1.15-analyze && workshop launch && workshop shell
```

In the workshop, fetch the code and start the harness:

```bash
wget https://ftp.gnu.org/gnu/gzip/gzip-1.15.zip && sudo apt install unzip && unzip gzip-1.15.zip
# --dangerously-skip-permissions: only in this disposable container, never on the host
opencode --dangerously-skip-permissions   # log in with /connect and choose a model
```

Then run a 96-hour campaign with `/time-loop gzip-1.15 96`. A campaign
uses a model for as long as it runs: start with a few hours.

On macOS, Workshop runs only inside an arm64 Ubuntu VM:
`bin/create-multipass-instance.sh` creates it (Multipass, with LXD 6 and
Workshop through cloud-init), then copy the project in — way B of the
generated project's README. See [Platforms](docs/usage.md#platforms).

## Documentation

- [docs/usage.md](docs/usage.md): costs, the full example, command line options, platforms, drivers
- [docs/limitations.md](docs/limitations.md): known limitations
- [docs/glossary.md](docs/glossary.md): Squeeze Loop, ledger, verdict, residue, gates and the other terms
- [examples/mini-c/](examples/mini-c/): a five-minute walkthrough, one contract, its proof and two mutants
- [docs/provers.md](docs/provers.md): the provers, `--provers no-alt-ergo` and what it costs
- [docs/local-inference.md](docs/local-inference.md): OpenCode with a local model
- [docs/campaign-tests.md](docs/campaign-tests.md): host tests and campaign tests in Workshop
- [docs/layout.md](docs/layout.md): repository layout, `design/` vs `specs/` vs `cc-specs/`, the specifications
- [docs/licensing.md](docs/licensing.md): GPL-3.0; Alt-Ergo in the SDKs is non-commercial
- [CONTRIBUTING.md](CONTRIBUTING.md), [SECURITY.md](SECURITY.md), [CHANGELOG.md](CHANGELOG.md)
