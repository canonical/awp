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

Each release carries an installer: `install.sh` for Linux and macOS,
`install.ps1` for Windows 11. It installs that release only, checks the
release's source archive against a sha256 written into it, and stops before
any login or campaign, printing what is left to do. Download it with the
release's `SHA256SUMS`, check it, read it, then run the file; `--dry-run`
(`-DryRun`) shows every command first. What the checks are worth:
[SECURITY.md](SECURITY.md#awps-own-installer). The commands it replaces are
under each platform, and still work.

> **Not published yet.** The installers ship with 0.12.0, whose release is
> not published yet: until it is, the release URLs below return 404. Until
> then, use the commands under *By hand instead* in each section.

### Windows 11

In PowerShell (not as administrator; Windows asks for your consent before
WSL is enabled):

```powershell
$v = 'v0.12.0'
$u = "https://github.com/canonical/awp/releases/download/$v"
Invoke-WebRequest "$u/install.ps1" -OutFile install.ps1 -UseBasicParsing
Invoke-WebRequest "$u/SHA256SUMS"  -OutFile SHA256SUMS  -UseBasicParsing
$h = (Get-FileHash install.ps1 -Algorithm SHA256).Hash.ToLower()
if (-not (Select-String -Path SHA256SUMS -Pattern "^$h  install\.ps1$" -Quiet)) { throw 'install.ps1 does not match SHA256SUMS' }
gh attestation verify install.ps1 --repo canonical/awp `
  --signer-workflow canonical/awp/.github/workflows/release.yml `
  --source-ref "refs/tags/$v"     # optional, needs gh: where it was built
notepad install.ps1
powershell -ExecutionPolicy Bypass -File .\install.ps1 -DryRun
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

If WSL was not enabled yet, it stops for a restart (exit code 10): run the
last line again after it. Ubuntu asks for a Linux user name and password,
then opens a shell: type `exit` there to continue. `-Project <DIR> -AutoWpArgs
'--c','--driver','rmf','--harness','opencode'` also generates and launches a
project; `-KeepAwake` and `-NoIdleShutdown` apply the settings of a long
campaign (both are for the whole PC or every distro, so they are opt-in).

By hand instead, in PowerShell (as administrator, with a restart, if WSL is
not installed yet):

```powershell
wsl --install Ubuntu-26.04 --name autowp   # choose a Linux user name and password
```

In the Ubuntu shell it opens, install LXD and Workshop:

```bash
cd ~ && git clone https://github.com/canonical/awp.git
awp/bin/setup-wsl.sh   # also turns off the distro's access to your Windows files
exit
```

Back in PowerShell, restart the distro and enter it:

```powershell
wsl --terminate autowp
wsl -d autowp --cd ~
```

Then generate the project and launch its workshop:

```bash
cd ~/awp && ./auto-wp.py --c --driver rmf --harness opencode gzip-1.15-analyze
cd gzip-1.15-analyze && workshop launch && workshop shell
```

Continue in the workshop as on [Linux](#linux). Before a long campaign, stop
the PC from sleeping and WSL from shutting down when idle:
[Windows 11 (WSL2)](docs/usage.md#windows-11-wsl2).

### Mac OS X

The installer installs Multipass (with Homebrew when it is there, otherwise
its signed package), puts awp in `~/awp`, creates an Ubuntu VM in which
cloud-init installs LXD 6 and Workshop, and waits for that to finish:

```bash
v=v0.12.0
base=https://github.com/canonical/awp/releases/download/$v
curl -fsSLO "$base/install.sh"
curl -fsSLO "$base/SHA256SUMS"
grep -E '^[0-9a-f]{64}  install\.sh$' SHA256SUMS | shasum -a 256 -c -
gh attestation verify install.sh --repo canonical/awp \
  --signer-workflow canonical/awp/.github/workflows/release.yml \
  --source-ref "refs/tags/$v"     # optional, needs gh: where it was built
less install.sh
bash install.sh --dry-run
bash install.sh
```

It prints how to enter the VM (`ssh ubuntu@<ip>` or `multipass shell
autowp`). By hand instead:

```bash
brew install --cask multipass
git clone https://github.com/canonical/awp.git && cd awp
bin/create-multipass-instance.sh autowp
multipass shell autowp
```

The script prints how to wait for the end of the installation. Then, in the
VM, generate the project and launch its workshop, in a directory named here
`gzip-1.15-analyze`:

```bash
cd ~/awp && ./auto-wp.py --c --driver rmf --harness opencode gzip-1.15-analyze
cd gzip-1.15-analyze && workshop launch && workshop shell
```

Continue in the workshop as on [Linux](#linux). On an Apple Silicon Mac this
route has run `cc` campaigns of several days since 2026-12-26; the `rmf`
driver and OpenCode have not been run there: see
[Platforms](docs/usage.md#platforms). Keep the Mac awake during a campaign
(`caffeinate -s`).

### Linux

On Ubuntu 24.04 or 26.04, the installer installs LXD 6 and Workshop (snaps),
initialises LXD, adds you to the `lxd` group, installs poppler-utils and puts
awp in `~/awp`, through `bin/setup-linux.sh`:

```bash
v=v0.12.0
base=https://github.com/canonical/awp/releases/download/$v
curl -fsSLO "$base/install.sh"
curl -fsSLO "$base/SHA256SUMS"
grep -E '^[0-9a-f]{64}  install\.sh$' SHA256SUMS | sha256sum -c -
gh attestation verify install.sh --repo canonical/awp \
  --signer-workflow canonical/awp/.github/workflows/release.yml \
  --source-ref "refs/tags/$v"     # optional, needs gh: where it was built
less install.sh
bash install.sh --dry-run
bash install.sh --project gzip-1.15-analyze -- --c --driver rmf --harness opencode
```

Without `--project` it stops before the project. Log out and in again so
the `lxd` group applies. By hand instead:

```bash
git clone https://github.com/canonical/awp.git && cd awp
bin/setup-linux.sh     # LXD 6, lxd init, the lxd group, Workshop, poppler-utils
newgrp lxd             # or log out and in again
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
