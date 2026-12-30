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

It is tested on Windows, MacOS and Linux.

## Status

An early research prototype (first commit 2026-10-28). Versions are tagged
from 0.11.0 on (`v0.11.0`, see the [changelog](CHANGELOG.md)), and published
as GitHub releases with their installers from 0.12.0 on; interfaces still
change.

- `--driver rmf` (NIST RMF risk study, the default) is the main path.
- `--driver fips` (FIPS 140-3) and `--driver cc` (Common Criteria) are
  **experimental**. `auto-wp.py` says so when it generates such a project.
- `--driver cc` ends in a simulated CC:2022 EAL7 evaluation ("EAL7-ready").
  No certification body takes part, and no certificate is granted or implied.

Read [Known limitations](docs/limitations.md) before you rely on a result:
the FIPS level budgets are placeholders, Frama-C runs with unreviewed
patches, and the `cc` sandbox does not confine the network.

## Quick start

Each release carries an installer: `install.sh` for macOS and Linux,
`install.ps1` for Windows 11. It installs that release only, checks the
release's source archive against a sha256 written into it, and stops before
any login or campaign, printing what is left to do. The commands below run
it straight from the release.

**Prefer not to pipe a script into your shell?** The same installer can be
downloaded, checked against the release's `SHA256SUMS` and its provenance,
read and then run as a file: [docs/manual.md](docs/manual.md), for
[Windows 11](docs/manual.md#windows-11-check-and-run-the-installer),
[macOS](docs/manual.md#macos-check-and-run-the-installer) and
[Linux](docs/manual.md#linux-check-and-run-the-installer). Every step can
also be done by hand from a clone, without the installer:
[Windows 11](docs/manual.md#windows-11-by-hand),
[macOS](docs/manual.md#macos-by-hand),
[Linux](docs/manual.md#linux-by-hand). The careful path runs the same file
as the one-liner and installs the same release; what the checks are worth:
[SECURITY.md](SECURITY.md#awps-own-installer).

<!-- not-published: delete from here to /not-published once v0.12.0 is
published, with the paragraph marked the same way in docs/manual.md. -->
> **Not published yet.** The installers ship with 0.12.0, whose release is
> not published yet: until it is, the `v0.12.0` URLs below return 404. To
> try them now, use the pre-release `v0.12.0-rc1` instead:
> `curl -fsSL https://github.com/canonical/awp/releases/download/v0.12.0-rc1/install.sh | bash`
> (macOS, Linux) or
> `irm https://github.com/canonical/awp/releases/download/v0.12.0-rc1/install.ps1 | iex`
> (Windows 11), or follow the *by hand* routes of
> [docs/manual.md](docs/manual.md).
<!-- /not-published -->

### Windows 11

In PowerShell (not as administrator; Windows asks for your consent before
WSL is enabled):

```powershell
irm https://github.com/canonical/awp/releases/download/v0.12.0/install.ps1 | iex
```

It installs the Ubuntu distro `autowp` and runs `install.sh` of the same
release in it, which puts awp in `~/awp` and calls `bin/setup-wsl.sh`. If
WSL was not enabled yet, it stops for a restart: restart Windows and run
the same line again. Ubuntu asks for a Linux user name and password, then
opens a shell: type `exit` there to continue. To pass options, run it as a
script block:

```powershell
& ([scriptblock]::Create((irm https://github.com/canonical/awp/releases/download/v0.12.0/install.ps1))) -KeepAwake -NoIdleShutdown
```

`-KeepAwake` and `-NoIdleShutdown` apply the settings of a long campaign
(both are for the whole PC or every distro, so they are opt-in:
[Windows 11 (WSL2)](docs/usage.md#windows-11-wsl2)); `-DryRun` shows every
command first; `-Project <DIR> -AutoWpArgs
'--c','--driver','rmf','--harness','opencode'` also generates and launches a
project. Then enter the distro with `wsl -d autowp --cd ~` and continue as
on [Linux](#linux), from the project.

### Mac OS X

```bash
curl -fsSL https://github.com/canonical/awp/releases/download/v0.12.0/install.sh | bash
```

It installs Multipass (with Homebrew when it is there, otherwise its signed
package), puts awp in `~/awp`, creates an Ubuntu VM in which cloud-init
installs LXD 6 and Workshop, and waits for that to finish. It prints how to
enter the VM (`ssh ubuntu@<ip>` or `multipass shell autowp`); continue
there as on [Linux](#linux), from the project. On an Apple Silicon Mac this
route has run `cc` campaigns of several days since 2026-12-26; the `rmf`
driver and OpenCode have not been run there: see
[Platforms](docs/usage.md#platforms). Keep the Mac awake during a campaign
(`caffeinate -s`).

### Linux

On Ubuntu 24.04 or 26.04, the installer installs LXD 6 and Workshop (snaps),
initialises LXD, adds you to the `lxd` group, installs poppler-utils and puts
awp in `~/awp`, through `bin/setup-linux.sh`:

```bash
curl -fsSL https://github.com/canonical/awp/releases/download/v0.12.0/install.sh | bash
```

Options go after `bash -s --`, for instance `--dry-run`, or `--git-name NAME
--git-email EMAIL` to set a git identity if none is set. Log out and in
again so the `lxd` group applies. Then generate the project, here
`gzip-1.15-analyze`, and launch its workshop:

```bash
cd ~/awp
# you can also use `--harness claude` or `--harness copilot`:
./auto-wp.py --c --driver rmf --harness opencode gzip-1.15-analyze
cd gzip-1.15-analyze && workshop launch && workshop shell
```

In the workshop, fetch the code and start the harness for instance on the gzip C source code:

```bash
wget https://ftp.gnu.org/gnu/gzip/gzip-1.15.zip && sudo apt install unzip && unzip gzip-1.15.zip
# --dangerously-skip-permissions: only in this disposable container, never on the host
opencode --dangerously-skip-permissions   # log in with /connect and choose a model
```

Then run a 96-hour campaign with `/time-loop gzip-1.15 96`. A campaign
uses a model for as long as it runs: start with a few hours.

## Documentation

- [docs/manual.md](docs/manual.md): install without piping a script into your shell: check and run the installer, or every step by hand
- [docs/usage.md](docs/usage.md): costs, the full example, command line options, platforms, drivers
- [docs/limitations.md](docs/limitations.md): known limitations
- [docs/glossary.md](docs/glossary.md): Squeeze Loop, ledger, verdict, residue, gates and the other terms
- [examples/mini-c/](examples/mini-c/): a five-minute walkthrough, one contract, its proof and two mutants
- [docs/provers.md](docs/provers.md): the provers, `--provers no-alt-ergo` and what it costs
- [docs/local-inference.md](docs/local-inference.md): OpenCode with a local model
- [docs/campaign-tests.md](docs/campaign-tests.md): host tests and campaign tests in Workshop
- [docs/layout.md](docs/layout.md): repository layout, `design/` vs `specs/` vs `cc-specs/`, the specifications
- [design/easy-install.md](design/easy-install.md): the installers, their checks, options and exit codes
- [docs/licensing.md](docs/licensing.md): GPL-3.0; Alt-Ergo in the SDKs is non-commercial
- [CONTRIBUTING.md](CONTRIBUTING.md), [SECURITY.md](SECURITY.md), [CHANGELOG.md](CHANGELOG.md)
