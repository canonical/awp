# Using auto-wp

How to generate a project and run a campaign. Back to the
[README](../README.md).

## What you get and what it costs

**What you get.** One command produces a self-contained project: a
[Workshop](https://ubuntu.com/workshop/docs/) container with the provers
(Frama-C/WP or Creusot, with Alt-Ergo, Z3, CVC4/CVC5), the agent skills and
slash commands, and a git baseline. Inside it, `/time-loop <repo> <hours>`
runs an unattended campaign that writes specifications, proves what it can,
and keeps a ledger of verdicts, residues and suspected tool bugs.

**What it costs.**

- *Model usage.* A campaign is an agent that runs for as long as you ask it
  to: the example below runs for 96 hours. With a cloud model, that much
  frontier-model usage costs real money. Start with a few hours on one
  directory, or use a local model (see
  [Local inference](local-inference.md)).
- *Machine.* A host with LXD, enough RAM for the provers, and disk for the
  SDKs. The first SDK build takes hours; installing a published SDK does not.
- *Your time.* The output is evidence to review, not a certificate. Each
  verdict comes with a trusted base (assumptions, patched tools) that someone
  has to read.

## Example with gzip

Things to install (the installer of a release does all of it, see the
[README](../README.md#quick-start), and [docs/manual.md](manual.md) to check it first or do it by hand; `bin/setup-linux.sh` of a clone also
initialises LXD, adds you to the `lxd` group and installs poppler-utils):
```bash
# install lxd if not installed
sudo snap install --channel=6/stable lxd
# install workshop if not installed
sudo snap install --classic workshop
```

Clone the awp repo:
```bash
git clone https://github.com/canonical/awp.git
cd awp/
# create a directory named `gzip-1.15-analyze` (or any other name) to analyze a C program
# and install harness opencode (could be also claude|copilot|agy|none)
./auto-wp.py --c --driver rmf --harness opencode gzip-1.15-analyze
cd gzip-1.15-analyze
# optional: check LXD, Workshop, disk space and the Store's SDK revisions
bin/preflight.sh
# now launch the Workshop:
workshop launch
workshop shell
```
That opens a shell in `/project` in the container, which is
`awp/gzip-1.15-analyze/` on the host. Now in the Workshop container type:
```bash
# get the source code we want to analyse, gzip in this example
wget https://ftp.gnu.org/gnu/gzip/gzip-1.15.zip
sudo apt install unzip
unzip gzip-1.15.zip
# launch the harness that was installed previously by `auto-wp.py`
# --dangerously-skip-permissions: only in this disposable container, never on the host
opencode --dangerously-skip-permissions   # log in with /connect and choose model
```
Once logged in, to run a loop for 96 hours on the repo `gzip-1.15/` type:
```
/time-loop gzip-1.15 96
```

### Get back to it

1. Detach — F6 (or Ctrl-b d, since the backend is tmux). The campaign keeps
   running. Then `exit` leaves the container.
2. Reconnect — from the host, in the generated directory:

```
workshop shell
```

Unless the project was generated with `--no-byobu`, `workshop shell`
auto-attaches to the persistent byobu session, so the running campaign is
right there again.

## Command line options

```
./auto-wp.py [-h] [--c|--rust] [--driver rmf|fips|cc] [--level 1|2|3|4]
             [--model-language lean|rocq]
             [--harness claude|opencode|copilot|agy|none]
             [--provers all|no-alt-ergo]
             [--local-inference|--no-local-inference] [--no-byobu]
             [<directory-name>]
```

Missing choices are asked in order: language, harness (then, for OpenCode,
local inference), then directory, only when both stdin and stderr are
terminals. There are no language or harness
defaults; Enter does not select an answer. Fully explicit commands never
prompt. Scripts must supply all three choices, for example:

```sh
./auto-wp.py --c --harness claude foobar
```

Run `./auto-wp.py` in a terminal to answer all three questions, or
`./auto-wp.py --rust foobar` to choose just the harness. Directory answers
are literal paths: internal spaces need no quotes, and `~` is not expanded.
EOF exits 1; Ctrl-C exits 130 and rolls back generation.

`claude` selects Claude Code; `opencode` selects OpenCode; `copilot`
selects GitHub Copilot CLI for supervised, manual use; `agy` selects Google
Antigravity CLI (interactive choice 4; pinned, sha256-verified install and MCP
registration, Level 3 campaign verification pending, `--driver cc` code-blind
sessions refused); `none` (interactive choice 5) leaves harness installation to
you inside `workshop shell`. Workshop installs the selected harness without
credentials; login happens inside the container. `--harness copilot` and
interactive choice 3 install the standalone CLI and document in-container login.
Automated `HARNESS=copilot` campaigns remain gated on the runtime spike
([`design/choose-harness.md`](../design/choose-harness.md)).

Local inference (`--local-inference`, `--no-local-inference`) is described
in [local-inference.md](local-inference.md).

`--model-language lean|rocq`, with `--driver cc` only, chooses the language
of the code-blind model: `lean` (the default) or `rocq`, Rocq 9.2 with its
standard library only, checked by `bin/cc-model-check.sh` (experimental: no
code-blind Rocq session has been captured yet). It is fixed for the project
([`design/proove-with-rocq.md`](../design/proove-with-rocq.md)).

`--provers all|no-alt-ergo` chooses which provers the project's tools and
skills use; the default, `all`, is what every project used before the
option. `no-alt-ergo` leaves Alt-Ergo out (C: `z3,cvc5,coq`; Rust: Alt-Ergo
removed from each `why3find.json`). What it changes and what it costs is in
[provers.md](provers.md).

By default the workshop is set up so that `workshop shell` auto-attaches to a
persistent [byobu](https://www.byobu.org/) session (tmux backend, with
tmux-resurrect/continuum so the session survives a container restart): detach
with F6, reconnect with `workshop shell`, and the running campaign is right
there again. Pass `--no-byobu` to skip that configuration; `workshop shell`
then opens a plain shell and you manage `tmux` yourself. `--no-byobu` removes
the `setup-project` hook that configures byobu, so under `--local-inference`
that hook is recreated carrying only the configuration writer.

## Platforms

Workshop runs on Linux only. The installers of a release (`install.sh` for
Linux and macOS, `install.ps1` for Windows 11,
[`design/easy-install.md`](../design/easy-install.md)) take the routes
below; their tests on GitHub's runners create no VM and no WSL distro, so
each route is also tried by hand before a release, and the result is in its
release notes. What is tested where:

| Platform | State |
|---|---|
| amd64 Linux with snapd, LXD and Workshop | The tested route: the container tests and the campaigns run there, and the SDK Store has the amd64 SDKs (channel `latest/edge`). |
| Windows 11 | Through an Ubuntu distro in WSL2, with the amd64 SDKs above: [Windows 11 (WSL2)](#windows-11-wsl2). On 2026-12-29 a generated C project was launched there to `ready` and proved `examples/mini-c`; no campaign has been run. |
| arm64 Linux | The four SDKs are built for arm64 in CI (`.github/workflows/sdks.yml`), and the SDK Store lists arm64 revisions on `latest/edge` for both bases (`sdk info <name> --arch arm64`, seen 2026-12-14). The `frama-c-sdk`, `rocq` and `lean` ones have run, on the `ubuntu@26.04` base, in the workshops of the macOS route below; the arm64 `creusot` SDK and the `ubuntu@24.04` base on arm64 have not been run in a workshop, and no arm64 machine other than those Mac VMs has been tried. [`sdks/README.md`](../sdks/README.md) ("arm64") says how they are built and what differs on arm64. |
| macOS | Through an arm64 Ubuntu VM, so with the arm64 SDKs above. The route is way B of the generated project's README ([C](../templates/c/README.md), [Rust](../templates/rust/README.md)). Since 2026-12-26, test campaigns of the `cc` driver (C, Claude Code; dqlite with a Rocq model, OpenSSL's ML-DSA with a Lean model) have run for days on an Apple Silicon Mac, each in a VM made by `bin/create-multipass-instance.sh` with its default sizes, with LXD 6.10.3 and Workshop 0.9.11; the project was generated in the VM. The `rmf` and `fips` drivers, the other harnesses and Rust have not been run there. `bin/create-multipass-instance.sh` creates that VM — `multipass launch` with way B's sizes (6 CPUs, 24G RAM, 150G disk), then LXD 6, Workshop and an 8 GiB swapfile through cloud-init. Copy the project into the VM; do not use `multipass mount`. |
| Stock GitHub runners | The level-1 tests run on `ubuntu-24.04` and `ubuntu-26.04` (Python 3.10 and 3.12 on each); `ubuntu-26.04`, the release of the default Workshop base, runs the linters and the end-to-end job (`.github/workflows/e2e.yml`: a generated project proves a small C file with the stock Frama-C image, without LXD). The SDK workflow builds the SDKs there with LXD, on `ubuntu-24.04` and `ubuntu-24.04-arm`. |

A generated project can also run in a plain LXD container, without
Workshop and the SDKs (way C of its README). There is no OCI image or
devcontainer of the toolchain; `make e2e` (docker, podman or bubblewrap)
runs one smoke proof without LXD, with the stock Frama-C, not the patched
one of the campaigns.

### Windows 11 (WSL2)

Workshop [runs in WSL2](https://ubuntu.com/workshop/docs/tutorial/part-1-get-started/),
where it keeps its containers on Btrfs instead of ZFS. Give awp an Ubuntu
distro of its own. The release's `install.ps1` does the steps below
([README](../README.md#windows-11)); its `-KeepAwake` and `-NoIdleShutdown`
switches apply the two settings of *Keep the PC and WSL running*, and record
the old values. By hand, in PowerShell (as administrator, with a restart, if
WSL is not installed yet):

```powershell
wsl --install Ubuntu-26.04 --name autowp   # choose a Linux user name and password
```

In the Ubuntu shell it opens:

```bash
cd ~ && git clone https://github.com/canonical/awp.git
awp/bin/setup-wsl.sh
exit
```

`bin/setup-wsl.sh` updates the packages, installs LXD 6, Workshop and
poppler-utils, and adds you to the `lxd` group. By default a distro can read
and write your Windows drives (`/mnt/c`) and start Windows programs. The
script turns both off in `/etc/wsl.conf`, because the agents of a campaign
work without permission prompts; `--keep-windows-access` leaves them on. The
workshop's container sees neither in any case. This is hardening, not the
boundary of a separate VM: all WSL distros share one VM, and root in the
distro can mount a drive again.

Restart the distro, so that both changes apply, and enter it:

```powershell
wsl --terminate autowp
wsl -d autowp --cd ~
```

From there, follow the [example with gzip](#example-with-gzip) from
`cd awp/` on. Keep the project in the distro's own file system, never under
`/mnt/c`. File Explorer opens it at `\\wsl.localhost\autowp\home\<user>\awp`.

What was seen on 2026-12-29 (Windows 11 Home, WSL 3.0.5, Ubuntu 26.04.1, LXD
6.10.3, Workshop 0.9.11, amd64): `bin/preflight.sh` passed, `workshop launch`
reached `ready` in about three minutes, and `bin/framac-smoke.sh` proved
`examples/mini-c/sum.c` (17/17) and rejected its two mutants. AppArmor did not
appear active in the distro (`snap debug confinement` says `partial`), so the
AppArmor profiles of snapd and LXD probably do not apply. Not run yet: a
campaign, and a workshop after a restart of WSL.

**Memory.** WSL gets half of the PC's memory by default. The macOS VM of the
same campaigns has 24 GB. `memory=` and `swap=` under `[wsl2]` in
`%UserProfile%\.wslconfig` change that, for all your distros.

**Keep the PC and WSL running.** Windows may put the PC to sleep, and WSL
stops a distro about 15 seconds after its last window closes, even if a
workshop is still working. Change both before a long campaign.

Turn off automatic sleep while plugged in. This is for the whole PC; the
screen can still turn off:

```powershell
powercfg /change standby-timeout-ac 0
powercfg /change hibernate-timeout-ac 0
powercfg /setacvalueindex SCHEME_CURRENT SUB_SLEEP UNATTENDSLEEP 0
powercfg /setactive SCHEME_CURRENT
```

Add this to `%UserProfile%\.wslconfig` (WSL 2.5.4 or later, see
`wsl --version`). It is for all your distros:

```ini
[general]
instanceIdleTimeout=-1
```

Then run `wsl --shutdown`, which stops every distro, and open yours again.
This follows [Microsoft's documentation](https://learn.microsoft.com/en-us/windows/wsl/wsl-config)
and has not been tested with a campaign. To check it, close all WSL windows,
wait two minutes and run `wsl --list --running`: `autowp` must be listed. If
it is not, keep one WSL window open during the campaign.

During a campaign, lock the PC instead of signing out, and do not run
`wsl --update` or `wsl --shutdown`. Install the Windows updates before: a
restart ends the run.

To delete the distro **and every file in it**: `wsl --unregister autowp`.

### macOS (Multipass)

Workshop runs only on Linux, so on a Mac the project runs inside an arm64
Ubuntu VM. The release's `install.sh` installs Multipass, runs the script
below and waits for the VM's setup ([README](../README.md#mac-os-x)); run
again, it brings the VM's `~/awp` to its release without recreating the VM.
`bin/create-multipass-instance.sh` creates it — `multipass launch`
with way B's sizes (6 CPUs, **24G** RAM, 150G disk), then LXD 6, Workshop,
poppler-utils (`pdftotext`, for the `cc` driver's `cc-specs/import-cc-specs.py`)
and an **8 GiB swapfile** (`/swap.img`, in `/etc/fstab`) through cloud-init.
The memory and the swapfile are for a code-blind Rocq model build: a
`rocqworker` pool reached 8.6 GiB on a 12G VM with no swap and the kernel
OOM-killed it (`design/2026-12-17-fix.md` §2):

```bash
git clone https://github.com/canonical/awp.git && cd awp
brew install --cask multipass           # only if the multipass client is missing
bin/create-multipass-instance.sh autowp
multipass shell autowp                  # or: ssh ubuntu@<vm-ip>
```

The disk holds the VM's LXD storage pool, so it is the value to be generous
with. The script also puts your SSH public keys (`~/.ssh/*.pub`) in the VM,
so `ssh ubuntu@<ip>` works even when `multipass shell` fails with
`ssh connection failed: No route to host` — on macOS that is Local Network
privacy refusing the multipass daemon: run `multipass` from the Mac's own
console, or turn Local Network on in System Settings > Privacy & Security >
Local Network. It copies this repository into the VM as `/home/ubuntu/awp`,
ready to generate the project there (`cd ~/awp && ./auto-wp.py --c --driver
rmf --harness opencode <DIR>`), or copy one in with `multipass transfer -r
<DIR> autowp:` (never `multipass mount`); then follow way A of its README. It
also sets the VM's git identity (`user.name`, `user.email`) from the host, so
`auto-wp.py`'s commit of the generated project has an author; `--no-git-info`
leaves it unset.

`--ssh-key <file.pub>` (repeatable) authorizes only the keys named, instead
of `~/.ssh/*.pub`, for example a supervisor's role keys, so the VM never
trusts a personal key. Each file holds one key line (blank lines and `#`
comments are skipped); a private key, a file with more than one key line, a
control character, `authorized_keys` options, or anything that is not an
OpenSSH public key is refused. When the private key sits beside the `.pub`,
the repository copy uses it, and the closing hint shows `ssh -i`.

For a VM created before this change, raise its memory and add the swapfile by
hand (a VM's cloud-init cannot be re-run):

```bash
multipass set local.autowp.memory=24G && multipass restart autowp
multipass shell autowp
```

then, in the VM, the same swapfile:

```bash
sudo fallocate -l 8G /swap.img && sudo chmod 600 /swap.img \
  && sudo mkswap /swap.img && sudo swapon /swap.img \
  && echo '/swap.img none swap sw 0 0' | sudo tee -a /etc/fstab
```

Observed on 2026-12-29 with snap Multipass 1.17.2 on a Linux amd64 host:

- `multipass exec` cut its standard input at about 2 MiB. Copy files with
  `multipass transfer`, not through the standard input of `multipass exec`.
- The workshop's LXD storage pool in the VM was a ZFS loop file of about 20%
  of the VM's free disk, and 5 GiB at least. A 35G VM got 5 GiB, too small
  for the `frama-c-sdk` and `rocq` SDKs; a VM of 120G or more (the script's
  default is 150G) avoids it.

## The generated directory

The generated directory is stand-alone. It has its own `README.md` with the
quick start: clone the code to analyse next to the configuration, then run
your agent harness in a container (for example `/time-loop grub 72` for a
72-hour campaign on GRUB). Python 3.10 or later, standard library only.

It is also a git repository with one commit already in it: `auto-wp.py` runs
`git init -b main` in the project and commits what it generated, so the
campaign's own checkpoints have a baseline to diff against instead of starting
from `No commits yet on main`. `./auto-wp.py foobar` always yields
`foobar/.git`, including inside another repository — the project then is a
nested repository, which keeps the campaign's checkpoints in its own history
and leaves the containing one untouched (git does not recurse into a nested
repository, so it sees one untracked directory). A directory that is *already*
a repository is left exactly as it is, with the generated files unstaged for
its owner to commit. If git has no `user.name` and `user.email` the commit is
skipped with a warning and the tree is left staged.

## Drivers

`--driver rmf` (NIST RMF) is the default and the main path. `--driver fips`
and `--driver cc` are experimental: `auto-wp.py` prints a `note:` line
saying so, and the generated README carries the same sentence. Their known
weak points are in [limitations.md](limitations.md).

### fips (experimental)

`--driver fips` also copies the FIPS 140-3 corpus, `specs/`, into the
project. Only its index is in git; import the documents once before
generating ([`specs/README.md`](../specs/README.md)):

```sh
specs/import-specs.py --checklist ../NIST-Specs/FIPS-Checklist ../NIST-Specs
./auto-wp.py --c --harness claude --driver fips --level 1 gnutls-fips
```

### cc (experimental)

`--driver cc` carries a C code base through the three-step cleanroom
(English extraction, a code-blind Lean model, WP enforcement of the model)
and then through a simulated Common Criteria CC:2022 EAL7 evaluation
([`design/cc-driver-impl.md`](../design/cc-driver-impl.md)). It is a C driver:
it implies `--c` and is refused with `--rust`; `--level` is refused. It
installs `/cc`, copies the CC:2022 corpus `cc-specs/` (only its index is in
git; import the six CCMB PDFs once, [`cc-specs/README.md`](../cc-specs/README.md)),
and installs a git push guard: the campaign commits locally and git refuses
a push until a human decides `H6`. The result is a readiness report and a
simulated ETR; no certificate is granted or implied.

The cleanroom barrier of this driver is a record and a sandbox. The
sessions that screen the outline, write the intent, and write and audit
the Lean model are started without the code, inside
[bubblewrap](https://github.com/containers/bubblewrap) (`bwrap`): their
file system holds a stage, the system, the harness and the Lean toolchain,
and no file of the project or of the user's home beyond the harness login.
Their tool calls are logged and judged (`HELD`, `UNVERIFIED`, `NOT-HELD`).
The sandbox is what confines Lean code, which runs when it is built
(`#eval IO.FS.readFile …` in a model, then the allowed `lake build`): the
log cannot see such code, and in the sandbox it finds nothing to read.
Where `bwrap` is missing or cannot create a user namespace the sessions
still run, the launch record says `sandbox: no`, and a model built that
way is never attested (cap `R-SANDBOX`). A launch is never refused because
of a file of the user's account: without the sandbox, the instruction and
settings files a harness would load (`~/.claude/settings.json`,
`~/.config/opencode/opencode.json`, …) are announced and recorded, and such
a record caps the verdict (`R-USERFILES`). Under Claude Code the two Lean
sessions run with `--permission-mode dontAsk`, which refuses a shell
command outside the few their prompt lists; the harness still runs some
read-only commands (`ls -la`), and the log accepts an exact set of those
over files of the stage, for a session in the sandbox only. In a workshop
the sessions log in with `CLAUDE_CODE_OAUTH_TOKEN`, which the launcher
passes to them and never records (Claude Code 2.1.353 and later remove it
from the commands of its Bash tool: start `claude` with `CLAUDE_ENV_FILE`
naming a file, mode 600, that exports it, as `tests/lib/harness.sh` does); a session the account refuses is
recorded `DEAD` with its reason. The network is not confined: a
harness must reach its provider
(`config/skills/cleanroom-sl/references/barrier.md` in a generated project,
*The sandbox*). The generated workshop installs the `bubblewrap` package,
`universal-ctags` for the function list of phase 1, and `poppler-utils`
(`pdftotext`) for `cc-specs/import-cc-specs.py`;
`bin/cc-actor.sh sandbox model-author` says whether the sandbox works there.

With `--model-language rocq` the code-blind model is a Rocq 9.2
development (`_RocqProject`, `theories/`, the standard library only) instead
of a Lean one; everything else of the driver is the same. The two model
sessions get Rocq prompts, the `rocq` skill and a shell opened for `rocq
compile`, `rocq dep` and `rocqchk` only (never `coqc`: a workshop also has
the Coq 8.20.1 of Frama-C), no proof server, and a sandbox that holds the
switch of the `rocq` SDK. The model's gate is `bin/cc-model-check.sh
PREFIX-formal`: it compiles the sources in an empty directory, runs `Print
Assumptions` on every `[thm]` and `rocqchk`, and accepts no axiom but the
idealizations of `IDEALIZATIONS.md`, each the one declaration of the model
its name resolves to (a logical axiom of the standard library only as one,
with a human decision). The evaluation re-runs it and records
the toolchain's identity in `repro/model-identity.txt`. This is
experimental: no Rocq session has been captured yet
([`design/proove-with-rocq.md`](../design/proove-with-rocq.md)). The names
of step 3 no longer say Lean (`model-acsl-sl`, plane `MODEL`,
`oracles.model`, `// model:`); a campaign started before keeps its names.

```sh
cc-specs/import-cc-specs.py --download    # the six CC:2022 PDFs, after asking; keeps their text
./auto-wp.py --c --harness claude --driver cc toy-eal7
```
