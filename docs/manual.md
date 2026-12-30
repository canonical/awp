# Install without piping a script into your shell

Back to the [README](../README.md#quick-start).

The README's quick start runs the installer of a release straight from
the network (`curl … | bash`, `irm … | iex`). Nothing requires it. This
page has two other routes, for each platform:

- **The careful path:** download the same installer with the release's
  `SHA256SUMS`, check it, optionally check where it was built (`gh
  attestation verify`), read it, try it with `--dry-run` (`-DryRun`), then
  run the file. The file that was checked and read is the file that runs,
  and the run has an exit status.
- **By hand:** type the commands the installer would run, from a clone of
  the repository. The commands below clone `main`; to get the code of the
  release instead, add its tag: `git clone --branch v0.12.0
  https://github.com/canonical/awp.git`.

| platform | careful path | by hand |
|---|---|---|
| Windows 11 (WSL2) | [Windows 11: check and run the installer](#windows-11-check-and-run-the-installer) | [Windows 11: by hand](#windows-11-by-hand) |
| macOS | [macOS: check and run the installer](#macos-check-and-run-the-installer) | [macOS: by hand](#macos-by-hand) |
| Linux | [Linux: check and run the installer](#linux-check-and-run-the-installer) | [Linux: by hand](#linux-by-hand) |

Each route ends where the README goes on: [the project and the
campaign](#the-project-and-the-campaign). What each check is worth:
[SECURITY.md](../SECURITY.md#awps-own-installer); the installers' options
and exit codes: [`design/easy-install.md`](../design/easy-install.md) §6.

<!-- not-published: delete from here to /not-published once v0.12.0 is
published, with the paragraph marked the same way in README.md. -->
> **Not published yet.** `v0.12.0` is not released yet, so its URLs below
> return 404. To try the installers now, use the pre-release: set
> `v=v0.12.0-rc1` (`$v = 'v0.12.0-rc1'`) instead of `v0.12.0` in the
> commands below. Its assets are at
> `https://github.com/canonical/awp/releases/download/v0.12.0-rc1/`. The
> *by hand* routes work today.
<!-- /not-published -->

## Windows 11

### Windows 11: check and run the installer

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

It installs the Ubuntu distro `autowp`, downloads `install.sh` of the same
release into it, checks its sha256 and runs it there; `install.sh` puts awp
in the distro's `~/awp` and calls `bin/setup-wsl.sh`. If WSL was not
enabled yet, it stops for a restart (exit code 10): run the last line again
after it. Ubuntu asks for a Linux user name and password, then opens a
shell: type `exit` there to continue. `-Project <DIR> -AutoWpArgs
'--c','--driver','rmf','--harness','opencode'` also generates and launches a
project; `-KeepAwake` and `-NoIdleShutdown` apply the settings of a long
campaign (both are for the whole PC or every distro, so they are opt-in).
Then enter the distro with `wsl -d autowp --cd ~`.

### Windows 11: by hand

In PowerShell (as administrator, with a restart, if WSL is not installed
yet):

```powershell
wsl --install Ubuntu-26.04 --name autowp   # choose a Linux user name and password
```

In the Ubuntu shell it opens, install LXD and Workshop:

```bash
cd ~ && git clone https://github.com/canonical/awp.git
awp/bin/setup-wsl.sh   # also turns off the distro's access to your Windows files
exit
```

`bin/setup-wsl.sh` updates the packages, installs LXD 6, Workshop and
poppler-utils, and adds you to the `lxd` group. Back in PowerShell, restart
the distro, so that both changes apply, and enter it:

```powershell
wsl --terminate autowp
wsl -d autowp --cd ~
```

Before a long campaign, stop the PC from sleeping and WSL from shutting
down when idle: [Windows 11 (WSL2)](usage.md#windows-11-wsl2).

## macOS

### macOS: check and run the installer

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
autowp`).

### macOS: by hand

```bash
brew install --cask multipass
git clone https://github.com/canonical/awp.git && cd awp
bin/create-multipass-instance.sh autowp
multipass shell autowp
```

`bin/create-multipass-instance.sh` creates the VM (6 CPUs, 24G RAM, 150G
disk), installs LXD 6, Workshop, poppler-utils and a swapfile through
cloud-init, copies this repository into the VM as `~/awp`, and sets the
VM's git identity from the Mac's (`--no-git-info` leaves it unset). It
prints how to wait for the end of the installation. Details:
[macOS (Multipass)](usage.md#macos-multipass).

On an Apple Silicon Mac this route has run `cc` campaigns of several days
since 2026-12-26; the `rmf` driver and OpenCode have not been run there:
see [Platforms](usage.md#platforms). Keep the Mac awake during a campaign
(`caffeinate -s`).

## Linux

### Linux: check and run the installer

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

Without `--project` it stops before the project. `--git-name` and
`--git-email` set a git identity if none is set (without one, `auto-wp.py`
cannot commit the project). Log out and in again so the `lxd` group
applies.

### Linux: by hand

```bash
git clone https://github.com/canonical/awp.git && cd awp
bin/setup-linux.sh     # LXD 6, lxd init, the lxd group, Workshop, poppler-utils
newgrp lxd             # or log out and in again
```

`bin/setup-linux.sh --dry-run` prints what it would do first. With
`--git-name NAME --git-email EMAIL` it also sets the git identity, if none
is set; without them it prints the two `git config --global` commands to
run, since `auto-wp.py` cannot commit the project without an identity.

## The project and the campaign

In the Linux shell (on Windows the distro, on macOS the VM), generate the
project, here `gzip-1.15-analyze`, and launch its workshop:

```bash
cd ~/awp
# you can also use `--harness claude` or `--harness copilot`:
./auto-wp.py --c --driver rmf --harness opencode gzip-1.15-analyze
cd gzip-1.15-analyze && workshop launch && workshop shell
```

Then continue in the workshop as the [README](../README.md#linux) shows.
