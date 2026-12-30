"""The release side and the installers (design/easy-install.md §9.1).

install/render.sh is the script release.yml runs: the tag checks (R5), the
source archive (R3) and the rendering of the templates (R1). The tests build
their own git repositories in temporary directories; nothing reaches the
network.

The installer, install/install.sh.in, is rendered with a test tag and the
digest of a small archive made here (a fake auto-wp.py and the real
bin/setup-linux.sh and bin/setup-wsl.sh), and run on a PATH of its own: stub
commands for everything that installs or reaches the network (sudo, snap,
lxc, lxd, apt-get, dpkg-query, usermod, curl, workshop, sg, id, uname, df,
python3), whose calls are written to a log and whose answers come from a
state directory, and the host's own tools, linked by name, for the rest.
No test needs a terminal: they run in a new session, without /dev/tty.
"""
import io
import os
from concurrent.futures import ThreadPoolExecutor
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hermetic  # noqa: E402

# No variable of the host reaches a test (tests/hermetic.py).
setUpModule, tearDownModule = hermetic.scrub, hermetic.restore

REPO = Path(__file__).resolve().parent.parent
RENDER = REPO / "install/render.sh"
INSTALL_SH = REPO / "install/install.sh.in"
TAG, VERSION = "v0.12.0", "0.12.0"
COMMIT = "0123456789abcdef0123456789abcdef01234567"
LAST_LINE = '{ main "$@"; exit; }'
# The host tools the installer may use, linked by name into the bench.
TOOLS = ("bash", "sh", "env", "git", "tar", "gzip", "awk", "sed", "grep", "cut", "sort", "comm",
         "find", "mkdir", "rm", "rmdir", "mv", "cp", "cat", "ls", "tee", "date", "mktemp", "tr",
         "wc", "head", "tail", "dirname", "basename", "chmod", "touch", "sleep", "shasum",
         "sha256sum", "base64", "cmp", "printf", "pwd", "uniq", "xargs", "stat", "readlink")


def run(cmd, cwd=None, env=None, input=None, timeout=120):
    return subprocess.run([str(c) for c in cmd], cwd=cwd, env=env, input=input,
                          capture_output=True, text=True, timeout=timeout)


def git(repo, *args):
    r = run(["git", "-C", repo, *args])
    if r.returncode:
        raise AssertionError(f"git {' '.join(args)}: {r.stderr}")
    return r.stdout.strip()


def make_repo(d, version="0.12.0", notes=True):
    """A repository with auto-wp.py at VERSION and, if notes, its release
    notes, on a branch main."""
    repo = Path(d) / "repo"
    repo.mkdir()
    git(repo, "init", "-q", "-b", "main")
    (repo / "auto-wp.py").write_text(f'#!/usr/bin/env python3\nVERSION = "{version}"\n')
    if notes:
        (repo / "design/release-notes").mkdir(parents=True)
        (repo / f"design/release-notes/v{version}.md").write_text("### Added\n\n- things\n")
    (repo / "README.md").write_text("readme\n")
    git(repo, "add", "-A")
    git(repo, "commit", "-q", "-m", "first")
    return repo


class TestRelease(unittest.TestCase):
    """R3 and R5: the archive and the tag checks of release.yml."""

    def check_tag(self, repo, tag, main_ref="main"):
        return run([RENDER, "check-tag", tag, "--main-ref", main_ref], cwd=repo)

    def test_R5_tag_checks(self):
        with tempfile.TemporaryDirectory() as d:
            repo = make_repo(d)
            head = git(repo, "rev-parse", "HEAD")
            for tag in ("v0.12.0", "v0.12.0-rc1", "v0.12.0-rc12", "v0.13.0", "v0.12.0-rc0", "v0.12.0-beta"):
                git(repo, "tag", tag)
            r = self.check_tag(repo, "v0.12.0")
            self.assertEqual(r.returncode, 0, r.stderr)
            self.assertEqual(r.stdout, f"version=0.12.0\ntag=v0.12.0\ncommit={head}\nprerelease=false\n")
            r = self.check_tag(repo, "v0.12.0-rc1")
            self.assertEqual(r.returncode, 0, r.stderr)
            self.assertIn("version=0.12.0-rc1\n", r.stdout)
            self.assertIn("prerelease=true\n", r.stdout)
            self.assertEqual(self.check_tag(repo, "v0.12.0-rc12").returncode, 0)
            for tag in ("v0.13.0", "v0.12.0-rc0", "v0.12.0-beta"):
                with self.subTest(tag=tag):
                    r = self.check_tag(repo, tag)
                    self.assertEqual(r.returncode, 1, r.stdout)
            self.assertIn("does not match VERSION 0.12.0", self.check_tag(repo, "v0.13.0").stderr)
            # A tag on a side branch releases nothing.
            git(repo, "checkout", "-q", "-b", "side")
            (repo / "x").write_text("x\n")
            git(repo, "add", "x")
            git(repo, "commit", "-q", "-m", "side")
            git(repo, "tag", "v0.12.0-rc2")
            r = self.check_tag(repo, "v0.12.0-rc2")
            self.assertEqual(r.returncode, 1)
            self.assertIn("is not on main", r.stderr)
            self.assertEqual(self.check_tag(repo, "v0.12.0", main_ref="nosuchref").returncode, 1)
        with tempfile.TemporaryDirectory() as d:
            repo = make_repo(d, notes=False)
            git(repo, "tag", "v0.12.0")
            r = self.check_tag(repo, "v0.12.0")
            self.assertEqual(r.returncode, 1)
            self.assertIn("design/release-notes/v0.12.0.md", r.stderr)
        # Notes whose level-3 section is still a placeholder: a
        # pre-release, not a final release.
        with tempfile.TemporaryDirectory() as d:
            repo = make_repo(d)
            (repo / "design/release-notes/v0.12.0.md").write_text("### Level-3 run\n\nTO BE FILLED before the final release.\n")
            git(repo, "commit", "-q", "-am", "draft notes")
            git(repo, "tag", "v0.12.0-rc1")
            git(repo, "tag", "v0.12.0")
            self.assertEqual(self.check_tag(repo, "v0.12.0-rc1").returncode, 0)
            r = self.check_tag(repo, "v0.12.0")
            self.assertEqual(r.returncode, 1)
            self.assertIn("TO BE FILLED", r.stderr)
            self.assertEqual(r.stdout, "")

    def test_R3_archive_is_reproducible(self):
        with tempfile.TemporaryDirectory() as d:
            repo = make_repo(d)
            git(repo, "tag", "v0.12.0-rc1")
            shas = []
            for n in (1, 2):
                out = Path(d) / f"out{n}"
                out.mkdir()
                r = run([RENDER, "archive", "v0.12.0-rc1", out], cwd=repo)
                self.assertEqual(r.returncode, 0, r.stderr)
                path = Path(r.stdout.strip())
                self.assertEqual(path, out / "awp-0.12.0-rc1.tar.gz")
                shas.append(run([RENDER, "sha256", path]).stdout.strip())
            self.assertRegex(shas[0], r"^[0-9a-f]{64}$")
            self.assertEqual(shas[0], shas[1])
            names = run(["tar", "-tzf", path]).stdout.split()
            self.assertIn("awp-0.12.0-rc1/auto-wp.py", names)
            self.assertTrue(all(n.startswith("awp-0.12.0-rc1/") for n in names), names)

    def test_assets(self):
        """What release.yml and installers.yml publish, from one command."""
        with tempfile.TemporaryDirectory() as d:
            repo = make_repo(d)
            git(repo, "tag", "v0.12.0-rc1")
            out = Path(d) / "dist"
            r = run([RENDER, "assets", out, "--tag", "v0.12.0-rc1"], cwd=repo)
            self.assertEqual(r.returncode, 1)
            self.assertIn("@MULTIPASS_PKG_SHA256@", r.stderr)
            r = run([RENDER, "assets", out, "--tag", "v0.12.0-rc1", "--multipass-pkg-sha256", "d" * 64], cwd=repo)
            self.assertEqual(r.returncode, 0, r.stderr)
            names = sorted(p.name for p in out.iterdir())
            expected = ["SHA256SUMS", "awp-0.12.0-rc1.tar.gz", "install.sh"]
            if (REPO / "install/install.ps1.in").exists():
                expected.append("install.ps1")
            self.assertEqual(names, sorted(expected))
            sums = (out / "SHA256SUMS").read_text()
            for name in expected[1:]:
                self.assertIn(f"{sha256(out / name)}  {name}\n", sums)
            r = run(["bash", out / "install.sh", "--version"])
            head = git(repo, "rev-parse", "HEAD")
            self.assertEqual(r.stdout, f"awp 0.12.0-rc1 (v0.12.0-rc1, commit {head})\n")
            self.assertIn(sha256(out / "awp-0.12.0-rc1.tar.gz"), (out / "install.sh").read_text())
            # Without a tag: v<VERSION> of the commit.
            out2 = Path(d) / "dist2"
            r = run([RENDER, "assets", out2, "--multipass-pkg-sha256", "d" * 64], cwd=repo)
            self.assertEqual(r.returncode, 0, r.stderr)
            self.assertTrue((out2 / "awp-0.12.0.tar.gz").exists())

    def test_sums(self):
        with tempfile.TemporaryDirectory() as d:
            out = Path(d)
            (out / "awp-0.12.0.tar.gz").write_bytes(b"archive")
            (out / "other.txt").write_text("not an asset\n")
            r = run([RENDER, "sums", out])
            self.assertEqual(r.returncode, 0, r.stderr)
            lines = (out / "SHA256SUMS").read_text().splitlines()
            self.assertEqual(len(lines), 1)
            self.assertRegex(lines[0], r"^[0-9a-f]{64}  awp-0\.12\.0\.tar\.gz$")
            self.assertEqual(run([RENDER, "nosuch"]).returncode, 2)


# --- the bench of the installer ------------------------------------------------

STUBS = {
    # sudo: logged, then the command itself (a stub, or a host tool for
    # cp and tee), without the env assignments of `sudo env A=B cmd`.
    "sudo": r"""printf 'sudo %s\n' "$*" >> "$CALLS"
if [ "$1" = env ]; then shift; while case $1 in *=*) true ;; *) false ;; esac; do shift; done; fi
AWP_STUB_ROOT=1 exec "$@"
""",
    "snap": r"""printf 'snap %s\n' "$*" >> "$CALLS"
cat >> "$STATE/stdin"
cmd=$1; shift
case $cmd in
  list) f="$STATE/snap-$1"; [ -f "$f" ] || { echo "error: no matching snaps installed" >&2; exit 1; }
        printf 'Name  Version  Rev  Tracking  Publisher  Notes\n%s  1.0  1  %s  canonical**  -\n' "$1" "$(cat "$f")" ;;
  install|refresh)
        name= ch=latest/stable
        for a in "$@"; do case $a in --channel=*) ch=${a#--channel=} ;; -*) ;; *) name=$a ;; esac; done
        if [ "$cmd" = refresh ] && [ ! -f "$STATE/snap-$name" ]; then echo "snap $name is not installed" >&2; exit 1; fi
        printf '%s\n' "$ch" > "$STATE/snap-$name"
        if [ -f "$SNAPSTUBS/$name" ]; then cp "$SNAPSTUBS/$name" "$SNAPBIN/$name"; fi ;;
esac
exit 0
""",
    # lxc as the real one: LXD's socket needs root or a session in the lxd
    # group; `lxc list` shows the current project only, --all-projects every
    # one; lxc-fails is an LXD that does not answer.
    "lxc": r"""printf 'lxc %s\n' "$*" >> "$CALLS"
if [ -z "$AWP_STUB_ROOT" ] && [ ! -f "$STATE/session-lxd" ]; then
  echo "Error: LXD unix socket \"/var/snap/lxd/common/lxd/unix.socket\" not accessible: permission denied" >&2; exit 1
fi
[ -f "$STATE/lxc-fails" ] && { echo "Error: LXD unix socket not accessible: connection refused" >&2; exit 1; }
case "$1" in
  storage) cat "$STATE/pools" 2>/dev/null ;;
  list) cat "$STATE/instances" 2>/dev/null
        case " $* " in *" --all-projects "*) cat "$STATE/instances-other-projects" 2>/dev/null ;; esac ;;
esac
exit 0
""",
    "lxd": r"""printf 'lxd %s\n' "$*" >> "$CALLS"
[ "$1" = init ] && echo "default,dir" > "$STATE/pools"
exit 0
""",
    "apt-get": r"""printf 'apt-get %s\n' "$*" >> "$CALLS"
cat >> "$STATE/stdin"
[ "$1" = install ] && for a in "$@"; do touch "$STATE/deb-$a"; done
exit 0
""",
    "dpkg-query": r"""for last in "$@"; do :; done
[ -f "$STATE/deb-$last" ] || exit 1
printf 'install ok installed'
""",
    "usermod": r"""printf 'usermod %s\n' "$*" >> "$CALLS"
touch "$STATE/group-lxd"
""",
    "gpasswd": r"""printf 'gpasswd %s\n' "$*" >> "$CALLS"
""",
    "id": r"""case "$1" in
  -u) cat "$STATE/uid" 2>/dev/null || echo 1000 ;;
  -un) echo tester ;;
  -nG|-Gn) if [ -n "$2" ]; then f=group-lxd; else f=session-lxd; fi
           if [ -f "$STATE/$f" ]; then echo "tester lxd"; else echo tester; fi ;;
  *) echo "uid=1000(tester) gid=1000(tester)" ;;
esac
""",
    "uname": r"""case "$1" in
  -m) cat "$STATE/uname-m" 2>/dev/null || echo x86_64 ;;
  *) cat "$STATE/uname-s" 2>/dev/null || echo Linux ;;
esac
""",
    "python3": r"""case "$*" in *print*) echo 3.12.3 ;; esac
exit 0
""",
    "df": r"""printf 'Filesystem 1024-blocks Used Available Capacity Mounted on\n'
printf '/dev/sda1 200000000 1000 %s 1%% /\n' "$(cat "$STATE/df" 2>/dev/null || echo 524288000)"
""",
    "curl": r"""out= url=
while [ $# -gt 0 ]; do case $1 in -o) out=$2; shift ;; https://*|http://*) url=$1 ;; esac; shift; done
printf 'curl %s\n' "$url" >> "$CALLS"
f="$ASSETS/${url##*/}"
[ -f "$f" ] || { echo "curl: (22) The requested URL returned error: 404" >&2; exit 22; }
cp "$f" "$out"
""",
    # workshop as the real one (templates/common/skills/workshop/references/
    # workshop-usage.md): `launch` builds a workshop that is off and fails on
    # a launched one; `info` prints its status.
    "workshop": r"""printf 'workshop %s (in %s)\n' "$*" "$PWD" >> "$CALLS"
cat >> "$STATE/stdin"
case $1 in
  launch) if [ -f .workshop/launched ]; then echo "error: workshop \"autowp\" is already launched" >&2; exit 1; fi
          mkdir -p .workshop && : > .workshop/launched ;;
  info) [ -f "$STATE/workshop-info-fails" ] && { echo "error: cannot reach the workshop daemon" >&2; exit 1; }
        printf 'name: autowp\nbase: ubuntu@24.04\n'
        # Never launched: Workshop 0.9.11 says so on stderr, exit 1 (seen in
        # the linux-full job of installers.yml). launched-status NONE: an
        # output without a status line.
        [ -f .workshop/launched ] || { echo "error: workshop not launched" >&2; exit 1; }
        s=$(cat .workshop/launched-status 2>/dev/null || echo Ready)
        [ "$s" = NONE ] || echo "status: $s" ;;
esac
exit 0
""",
    "sg": r"""printf 'sg %s\n' "$*" >> "$CALLS"
exec sh -c "$3"
""",
    "iptables": r"""printf 'iptables %s\n' "$*" >> "$CALLS"
""",
}

SNAP_COMMANDS = ("workshop",)
MULTIPASS_PKG = "multipass-1.17.2+mac-Darwin.pkg"

# The VM of the macOS route is the directory $VMROOT: its /home/ubuntu and
# /var/{lib,log}/autowp-* paths are mapped there, and HOME is its home.
VM_MAP = r"""vmap() {
    case $1 in
        /home/ubuntu*) printf '%s' "$VMROOT$1" ;;
        /var/lib/autowp*|/var/log/autowp*) printf '%s' "$VMROOT$1" ;;
        *) printf '%s' "$1" ;;
    esac
}
vsed() { sed -e "s#/home/ubuntu#$VMROOT/home/ubuntu#g" -e "s#/var/lib/autowp#$VMROOT/var/lib/autowp#g" -e "s#/var/log/autowp#$VMROOT/var/log/autowp#g"; }
"""

MAC_STUBS = {
    "sw_vers": "cat \"$STATE/sw-vers\" 2>/dev/null || echo 15.2\n",
    "xcode-select": '[ -f "$STATE/clt" ] && echo /Library/Developer/CommandLineTools\n',
    "brew": r"""printf 'brew %s\n' "$*" >> "$CALLS"
cat >> "$STATE/stdin"
cp "$SNAPSTUBS/multipass" "$SNAPBIN/multipass"
""",
    "pkgutil": r"""printf 'pkgutil %s\n' "$*" >> "$CALLS"
if [ -f "$STATE/pkg-unsigned" ]; then echo "Status: no signature"; exit 1; fi
printf 'Package "x.pkg":\n   Status: signed by a developer certificate issued by Apple for distribution\n'
printf '   Notarization: trusted by the Apple notary service\n   Certificate Chain:\n'
printf '    1. %s\n' "$(cat "$STATE/pkg-signer" 2>/dev/null || echo 'Developer ID Installer: Canonical Group Limited (X4QN7LTP59)')"
printf '    2. Developer ID Certification Authority\n    3. Apple Root CA\n'
""",
    "spctl": r"""printf 'spctl %s\n' "$*" >> "$CALLS"
[ ! -f "$STATE/spctl-reject" ]
""",
    "installer": r"""printf 'installer %s\n' "$*" >> "$CALLS"
cp "$SNAPSTUBS/multipass" "$SNAPBIN/multipass"
""",
    "multipass": "#!/bin/bash\n" + VM_MAP + r"""printf 'multipass %s\n' "$*" >> "$CALLS"
cmd=$1; shift
case $cmd in
  version) echo "multipass   1.17.2+mac" ;;
  list) if [ "$1" = --format ]; then
            printf 'Name,State,IPv4,IPv6,Release,AlternateIPs\n'
            [ -f "$STATE/vm-exists" ] && printf 'autowp,Running,192.168.64.5,,Ubuntu 24.04 LTS,\n'
        fi
        exit 0 ;;
  info) [ -f "$STATE/vm-exists" ] ;;
  transfer) [ -f "$STATE/mp-exec-fails" ] && exit 2
            cp "$1" "$(vmap "${2#*:}")" ;;
  exec) [ -f "$STATE/mp-exec-fails" ] && { echo "exec failed: ssh connection failed: No route to host" >&2; exit 2; }
        shift 2
        m=(); for a in "$@"; do m+=("$(vmap "$a")"); done
        if [ "${m[0]}" = bash ] && [ "${m[1]}" = -s ]; then
            vsed | tee -a "$STATE/vm-stdin" | HOME="$VMROOT/home/ubuntu" "${m[@]}"
        else
            cat >> "$STATE/stdin"
            cd "$VMROOT/home/ubuntu" && HOME="$VMROOT/home/ubuntu" "${m[@]}"
        fi ;;
esac
""",
    "ssh": "#!/bin/bash\n" + VM_MAP + r"""printf 'ssh %s\n' "${@: -1}" >> "$CALLS"
while [ $# -gt 1 ]; do case $1 in -o) shift 2 ;; ubuntu@*) shift; break ;; *) shift ;; esac; done
[ -f "$STATE/ssh-fails" ] && { echo "ssh: connect to host 192.168.64.5 port 22: No route to host" >&2; exit 255; }
c=$(printf '%s' "$1" | vsed)
case $c in
  "bash -s"*) tee -a "$STATE/vm-stdin" | (cd "$VMROOT/home/ubuntu" && HOME="$VMROOT/home/ubuntu" bash -c "$c") ;;
  *) cat >> "$STATE/stdin"; cd "$VMROOT/home/ubuntu" && HOME="$VMROOT/home/ubuntu" bash -c "$c" ;;
esac
""",
    "scp": "#!/bin/bash\n" + VM_MAP + r"""printf 'scp %s\n' "${@: -1}" >> "$CALLS"
[ -f "$STATE/ssh-fails" ] && exit 1
src=${@: -2:1}; dst=${@: -1}
cp "$src" "$(vmap "${dst#*:}")"
""",
}

CREATE_VM_STUB = r"""#!/bin/sh
printf 'create-multipass-instance.sh %s\n' "$*" >> "$CALLS"
repo=$(cd "$(dirname "$0")/.." && pwd)
cp -R "$repo" "$VMROOT/home/ubuntu/"
touch "$STATE/vm-exists"
[ -f "$STATE/vm-setup-fails" ] || touch "$VMROOT/var/lib/autowp-setup-done"
"""

# auto-wp.py refuses a directory that holds a project, as the real one does
# (auto-wp.py, check_target and RESERVED).
AUTOWP_STUB = r"""#!/bin/sh
printf 'auto-wp.py %s (in %s)\n' "$*" "$PWD" >> "$CALLS"
for last in "$@"; do :; done
for rel in config .workshop/autowp.yaml; do
  if [ -e "$last/$rel" ]; then echo "auto-wp.py: error: $last/$rel already exists" >&2; exit 1; fi
done
mkdir -p "$last/bin" "$last/config" "$last/.workshop"
: > "$last/.workshop/autowp.yaml"
cat > "$last/bin/preflight.sh" <<'EOF'
#!/bin/sh
printf 'preflight (in %s)\n' "$PWD" >> "$CALLS"
exit "$(cat "$STATE/preflight-rc" 2>/dev/null || echo 0)"
EOF
chmod +x "$last/bin/preflight.sh"
"""


def tarball(path, files):
    """A .tar.gz of FILES ({name: (text, mode)}) under awp-VERSION/."""
    buf = io.BytesIO()
    with tarfile.open(fileobj=buf, mode="w:gz") as t:
        for name, (text, mode) in sorted(files.items()):
            data = text.encode()
            info = tarfile.TarInfo(f"awp-{VERSION}/{name}")
            info.size, info.mode, info.mtime = len(data), mode, 0
            t.addfile(info, io.BytesIO(data))
    path.write_bytes(buf.getvalue())


def sha256(path):
    import hashlib
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def render_install_sh(out, tarball_sha, commit=COMMIT, tag=TAG, version=VERSION, pkg_sha="c" * 64):
    r = run([RENDER, "render", INSTALL_SH, out, f"AWP_VERSION={version}", f"AWP_TAG={tag}",
             f"AWP_COMMIT={commit}", f"AWP_TARBALL_SHA256={tarball_sha}", f"MULTIPASS_PKG_SHA256={pkg_sha}"])
    if r.returncode:
        raise AssertionError(r.stderr)
    return out


class Bench:
    """A scratch machine for install.sh: HOME, stubs, a state, the assets."""

    def __init__(self, d, wsl=False, mac=False, identity=False, extra_files=None):
        self.d = Path(d)
        self.home, self.state, self.stubs, self.tools = (self.d / n for n in ("home", "state", "stubs", "tools"))
        self.assets, self.tmp = self.d / "assets", self.d / "tmp"
        for p in (self.home, self.state, self.stubs, self.tools, self.assets, self.tmp, self.d / "systemd"):
            p.mkdir()
        self.calls = self.d / "calls"
        self.calls.write_text("")
        if identity:
            hermetic.make_home(self.home)
        for name in TOOLS:
            path = shutil.which(name, path=hermetic.host_env("PATH", os.defpath))
            if path:
                (self.tools / name).symlink_to(path)
        self.snapbin, self.snapstubs = self.d / "snapbin", self.d / "snapstubs"
        self.snapbin.mkdir()
        self.snapstubs.mkdir()
        for name, body in STUBS.items():
            self.stub(name, body)
        # The commands a snap provides appear when it is installed (in /snap/bin).
        for name in SNAP_COMMANDS:
            (self.stubs / name).rename(self.snapstubs / name)
        (self.d / "os-release").write_text('ID=ubuntu\nVERSION_ID="26.04"\nPRETTY_NAME="Ubuntu 26.04 LTS"\n')
        version = "Linux version 6.18 microsoft-standard-WSL2" if wsl else "Linux version 6.17.0-8-generic"
        (self.d / "proc-version").write_text(version + "\n")
        files = {
            "auto-wp.py": (AUTOWP_STUB, 0o755),
            "bin/setup-linux.sh": ((REPO / "bin/setup-linux.sh").read_text(), 0o755),
            "bin/setup-wsl.sh": ((REPO / "bin/setup-wsl.sh").read_text(), 0o755),
            "README.md": ("new readme\n", 0o644),
            "docs/usage.md": ("usage\n", 0o644),
        }
        self.vmroot = self.d / "vm"
        self.vmhome = self.vmroot / "home/ubuntu"
        pkg_sha = "c" * 64
        if mac:
            self.mac_bench()
            files["bin/create-multipass-instance.sh"] = (CREATE_VM_STUB, 0o755)
            pkg = self.assets / MULTIPASS_PKG
            pkg.write_bytes(b"a signed package\n")
            pkg_sha = sha256(pkg)
        files.update(extra_files or {})
        self.tarball = self.assets / f"awp-{VERSION}.tar.gz"
        tarball(self.tarball, files)
        self.script = render_install_sh(self.d / "install.sh", sha256(self.tarball), pkg_sha=pkg_sha)
        self.dir = self.home / "awp"

    def mac_bench(self):
        """A Mac: Darwin, arm64, the Command Line Tools, Homebrew, no
        Multipass yet; the VM is a directory, vm/, in which multipass exec,
        ssh and scp run what they are given."""
        self.set("uname-s", "Darwin\n")
        self.set("uname-m", "arm64\n")
        self.set("clt")
        self.vmhome.mkdir(parents=True)
        (self.vmroot / "var/lib").mkdir(parents=True)
        (self.vmroot / "var/log").mkdir(parents=True)
        for name, body in MAC_STUBS.items():
            self.stub(name, body)
        (self.stubs / "multipass").rename(self.snapstubs / "multipass")
        # The workshop of the VM.
        shutil.copy(self.snapstubs / "workshop", self.snapbin / "workshop")

    def multipass_installed(self):
        shutil.copy(self.snapstubs / "multipass", self.snapbin / "multipass")

    def vm_exists(self, setup_done=True):
        self.set("vm-exists")
        if setup_done:
            (self.vmroot / "var/lib/autowp-setup-done").write_text("")

    def ssh_key(self):
        (self.home / ".ssh").mkdir(exist_ok=True)
        (self.home / ".ssh/id_ed25519.pub").write_text("ssh-ed25519 AAAA test\n")

    def stub(self, name, body):
        path = self.stubs / name
        path.write_text(body if body.startswith("#!") else "#!/bin/sh\n" + body)
        path.chmod(0o755)

    def env(self, **extra):
        env = {"PATH": f"{self.stubs}:{self.snapbin}:{self.tools}", "SNAPBIN": str(self.snapbin),
               "SNAPSTUBS": str(self.snapstubs), "HOME": str(self.home), "LANG": "C.UTF-8",
               "TMPDIR": str(self.tmp), "CALLS": str(self.calls), "STATE": str(self.state),
               "ASSETS": str(self.assets), "OS_RELEASE": str(self.d / "os-release"),
               "PROC_VERSION": str(self.d / "proc-version"), "SYSTEMD_DIR": str(self.d / "systemd"),
               "WSL_CONF": str(self.d / "wsl.conf"), "MEMINFO": str(self.d / "meminfo"),
               "GIT_CONFIG_NOSYSTEM": "1", "AWP_POLL_INTERVAL": "0", "VMROOT": str(self.vmroot)}
        env.update(extra)
        return env

    def run(self, *args, pipe=False, script=None, **extra):
        script = script or self.script
        if pipe:
            cmd, stdin = ["bash", "-s", "--", *args], Path(script).read_text()
        else:
            cmd, stdin = ["bash", str(script), *args], ""
        r = subprocess.run(cmd, input=stdin, capture_output=True, text=True, env=self.env(**extra),
                           cwd=self.home, timeout=120, start_new_session=True)
        # The installer sends its standard error to its log, through tee.
        r.out = r.stdout + r.stderr
        return r

    def log(self):
        return self.calls.read_text().splitlines()

    def set(self, name, value=""):
        (self.state / name).write_text(value)

    def changes(self):
        return (self.dir / ".awp-install/changes").read_text().splitlines()


INSTALLING = re.compile(r"^(sudo |snap (install|refresh)|lxd init|usermod|apt-get install|curl )")


class TestInstallScript(unittest.TestCase):
    """R1, R2, R4, D2, D3: the rendered script and the templates."""

    def test_R1_render(self):
        with tempfile.TemporaryDirectory() as d:
            out = render_install_sh(Path(d) / "install.sh", "a" * 64)
            text = out.read_text()
            self.assertIsNone(re.search(r"@[A-Z0-9_]+@", text))
            for needle in (f"AWP_VERSION='{VERSION}'", f"AWP_TAG='{TAG}'", f"AWP_COMMIT='{COMMIT}'",
                           f"AWP_TARBALL_SHA256='{'a' * 64}'",
                           f"https://github.com/canonical/awp/releases/download/{TAG}'"):
                self.assertIn(needle, text)
            # A placeholder left without a value, an unknown name, a bad value.
            r = run([RENDER, "render", INSTALL_SH, Path(d) / "x", f"AWP_VERSION={VERSION}"])
            self.assertEqual(r.returncode, 1)
            self.assertIn("placeholders left", r.stderr)
            bad = Path(d) / "bad.in"
            bad.write_text("x=@AWP_TAG@ y=@NOT_A_PLACEHOLDER@\n")
            r = run([RENDER, "render", bad, Path(d) / "y", f"AWP_TAG={TAG}"])
            self.assertEqual(r.returncode, 1)
            self.assertIn("@NOT_A_PLACEHOLDER@", r.stderr)
            r = run([RENDER, "render", bad, Path(d) / "y", "NOT_A_PLACEHOLDER=1"])
            self.assertIn("unknown placeholder", r.stderr)
            r = run([RENDER, "render", bad, Path(d) / "y", "AWP_TAG=main"])
            self.assertIn("not a tag", r.stderr)

    def test_R2_only_the_last_line_runs(self):
        with tempfile.TemporaryDirectory() as d:
            out = render_install_sh(Path(d) / "install.sh", "a" * 64)
            text = out.read_text()
            self.assertEqual(run(["bash", "-n", out]).returncode, 0)
            self.assertEqual(text.rstrip("\n").splitlines()[-1], LAST_LINE)
            body = Path(d) / "body.sh"
            body.write_text(text.rstrip("\n").rsplit("\n", 1)[0] + "\n")
            r = run(["bash", "-c", 'set -T; trap \'echo "CMD:$BASH_COMMAND" >&2\' DEBUG; source "$0"', body])
            cmds = [c for c in r.stderr.splitlines() if c.startswith("CMD:") and c != 'CMD:source "$0"']
            self.assertEqual(cmds, [], "commands at the top level of install.sh")

    def test_R4_a_cut_download_runs_nothing(self):
        with tempfile.TemporaryDirectory() as d:
            b = Bench(d)
            lines = b.script.read_text().splitlines(keepends=True)
            # Every stub and tool is a recorder now: anything run is seen.
            rec = b.d / "rec"
            rec.mkdir()
            for name in (*STUBS, *TOOLS, "multipass", "brew", "ssh", "scp", "pkgutil", "spctl", "installer"):
                p = rec / name
                p.write_text(f"#!/bin/sh\necho {name} >> '{b.calls}'\n")
                p.chmod(0o755)
            bash = shutil.which("bash", path=hermetic.host_env("PATH", os.defpath))
            before = sorted(p.relative_to(b.home) for p in b.home.rglob("*"))
            # Every line, then every character of the last line.
            text = "".join(lines)
            cuts = ["".join(lines[:n]) for n in range(len(lines))]
            start = text.rstrip("\n").rfind("\n") + 1
            cuts += [text[:i] for i in range(start, len(text.rstrip("\n")))]

            def cut_run(n):
                return n, subprocess.run([bash, "-s", "--", "--yes"], input=cuts[n], capture_output=True,
                                         text=True, env={"PATH": str(rec), "HOME": str(b.home), "TMPDIR": str(b.tmp)},
                                         cwd=b.home, timeout=60, start_new_session=True)
            with ThreadPoolExecutor(max_workers=8) as pool:
                results = list(pool.map(cut_run, range(len(cuts))))
            for n, r in results:
                with self.subTest(cut=n):
                    self.assertEqual(b.log(), [])
                    self.assertNotIn("command not found", r.stderr)
                    self.assertEqual(r.stdout, "")
            self.assertEqual(sorted(p.relative_to(b.home) for p in b.home.rglob("*")), before)
            self.assertEqual(list(b.tmp.iterdir()), [])

    def test_D2_D3_urls(self):
        docs = [REPO / "README.md", *sorted((REPO / "docs").glob("*.md")), *sorted((REPO / "install").glob("*"))]
        for f in docs:
            text = f.read_text()
            with self.subTest(file=f.name):
                self.assertNotIn("raw.githubusercontent.com/canonical/awp/", text)
        for f in sorted((REPO / "install").glob("*.in")):
            for url in re.findall(r"\bhttps?://[^\s'\"`)<>]+", f.read_text()):
                with self.subTest(file=f.name, url=url):
                    self.assertTrue(url.startswith("https://"), url)
                    if "github.com/canonical/awp" in url:
                        self.assertTrue(url.startswith("https://github.com/canonical/awp/releases/download/@AWP_TAG@"), url)


INSTALL_PS1 = REPO / "install/install.ps1.in"


@unittest.skipUnless(INSTALL_PS1.exists(), "no install/install.ps1.in")
class TestInstallPs1(unittest.TestCase):
    """P2 and P3 as far as they need no PowerShell: the text of install.ps1.
    The Pester tests (tests/install/install.Tests.ps1) run on Windows in CI."""

    def test_P3_text(self):
        data = INSTALL_PS1.read_bytes()
        self.assertFalse(data.startswith(b"\xef\xbb\xbf"), "a BOM")
        self.assertTrue(all(b < 128 for b in data), "not ASCII only")
        lines = data.decode().splitlines()
        code = [x for x in lines if x.strip() and not x.lstrip().startswith("#")]
        # Attributes of the param block, then param( first.
        first = next(x for x in code if not x.startswith("[Diagnostics.CodeAnalysis.SuppressMessageAttribute("))
        self.assertEqual(first, "param(")
        self.assertEqual([x for x in lines if re.match(r"(?i)\s*(#requires|using\s)", x)], [])
        self.assertRegex(lines[-1], r"^& \{ Invoke-AwpInstaller .*\}$")
        # Every parameter of the script reaches the entry point.
        block = re.split(r"(?m)^param\($", data.decode(), maxsplit=1)[1].split("\n)", 1)[0]
        for name in re.findall(r"\$(\w+)", block):
            with self.subTest(parameter=name):
                self.assertRegex(lines[-1], rf"-{name}(:\${name}| \${name})\b")

    def test_programs_by_full_path_and_no_distro_shell(self):
        """wsl.exe and powercfg.exe are started by their full path, never
        by a bare name a directory or PATH could answer; a Linux command is
        started with --exec, never after `--`, which hands it to the
        distro's shell; the download in the distro refuses a redirect off
        HTTPS."""
        code = "\n".join(x.split("#", 1)[0] for x in INSTALL_PS1.read_text().splitlines())
        for bad in (r"&\s*'?(wsl|powercfg)(\.exe)?'?\s", r"ProcessStartInfo\s+'wsl", r"-FilePath\s+'wsl",
                    r"(\$name|'~'),\s*'--'\s*[,)]"):
            with self.subTest(bad=bad):
                self.assertIsNone(re.search(bad, code))
        self.assertEqual(len(re.findall(r"Get-AwpSystemExe 'wsl\.exe'", code)), 3)
        self.assertEqual(len(re.findall(r"Get-AwpSystemExe 'powercfg\.exe'", code)), 2)
        self.assertIn("'--proto', '=https', '--proto-redir', '=https'", code)

    def test_P2_exit_only_when_started_as_a_file(self):
        for n, line in enumerate(INSTALL_PS1.read_text().splitlines(), 1):
            if re.search(r"(^|[;{]\s*)exit\b", line.split("#", 1)[0].strip()):
                with self.subTest(line=n):
                    self.assertRegex(line, r"if \(\$PSCommandPath\) \{ exit ")

    def test_rendered_with_the_digest_of_install_sh(self):
        with tempfile.TemporaryDirectory() as d:
            repo = make_repo(d)
            out = Path(d) / "dist"
            r = run([RENDER, "assets", out, "--multipass-pkg-sha256", "d" * 64], cwd=repo)
            self.assertEqual(r.returncode, 0, r.stderr)
            text = (out / "install.ps1").read_text()
            self.assertIn(f"InstallShSha256 = '{sha256(out / 'install.sh')}'", text)
            self.assertIn(f"TarballSha256   = '{sha256(out / 'awp-0.12.0.tar.gz')}'", text)
            self.assertIsNone(re.search(r"@[A-Z0-9_]+@", text))
            self.assertNotIn("MULTIPASS", text)


class TestWorkflows(unittest.TestCase):
    """The release workflow fails where it must (R1-B1, R1-N1 of the review
    of PR #125)."""

    def load(self, name):
        import yaml
        return yaml.safe_load((REPO / ".github/workflows" / name).read_text())

    def test_bash_with_pipefail(self):
        # `shell: bash` runs `bash --noprofile --norc -eo pipefail {0}`; the
        # default, `bash -e {0}`, lets `check-tag | tee` pass when check-tag fails.
        for name in ("release.yml", "installers.yml"):
            with self.subTest(workflow=name):
                self.assertEqual(self.load(name)["defaults"]["run"]["shell"], "bash")
        r = run(["bash", "--noprofile", "--norc", "-eo", "pipefail", "-c", "false | tee /dev/null"])
        self.assertNotEqual(r.returncode, 0)

    def test_publish_needs_a_version(self):
        steps = self.load("release.yml")["jobs"]["publish"]["steps"]
        first = steps[0]
        self.assertEqual(first["env"]["VERSION"], "${{ needs.build.outputs.version }}")
        for version, prerelease, rc in (("", "false", 1), ("0.12.0", "", 1), ("0.12.0", "true", 0), ("0.12.0", "false", 0)):
            with self.subTest(version=version, prerelease=prerelease):
                r = subprocess.run(["bash", "--noprofile", "--norc", "-eo", "pipefail", "-c", first["run"]],
                                   env={"PATH": os.defpath, "VERSION": version, "PRERELEASE": prerelease},
                                   capture_output=True, text=True)
                self.assertEqual(r.returncode, rc, r.stdout)

    def test_smoke_checks_out_the_tag(self):
        release = self.load("release.yml")
        self.assertEqual(release["jobs"]["smoke"]["with"]["ref"], "refs/tags/${{ inputs.tag || github.ref_name }}")
        installers = self.load("installers.yml")
        self.assertIn("ref", installers[True]["workflow_call"]["inputs"])
        checkouts = [s for job in installers["jobs"].values() for s in job["steps"]
                     if s.get("uses", "").startswith("actions/checkout@")]
        self.assertEqual(len(checkouts), 3)
        for s in checkouts:
            self.assertEqual(s["with"]["ref"], "${{ inputs.ref }}")


class TestInstallLinux(unittest.TestCase):
    """I1-I7, I10-I15: the Linux route, with stubs."""

    EXPECTED = [
        "sudo snap install lxd --channel=6/stable",
        "sudo lxd init --auto",
        "sudo usermod -aG lxd tester",
        "sudo snap install --classic --channel=latest/stable workshop",
        "sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y poppler-utils",
    ]

    def test_I1_fresh_and_I2_again(self):
        with tempfile.TemporaryDirectory() as d:
            b = Bench(d, identity=True)
            r = b.run()
            self.assertEqual(r.returncode, 0, r.stdout + r.out)
            log = b.log()
            self.assertIn(f"curl https://github.com/canonical/awp/releases/download/{TAG}/awp-{VERSION}.tar.gz", log)
            got = [line for line in log if line in self.EXPECTED]
            self.assertEqual(got, self.EXPECTED)
            self.assertEqual(b.changes(), ["snap lxd installed 6/stable", "lxd init", "group lxd +tester",
                                           "snap workshop installed latest/stable", "apt poppler-utils"])
            self.assertEqual((b.dir / "README.md").read_text(), "new readme\n")
            self.assertIn(f"version={VERSION}\n", (b.dir / ".awp-install/version").read_text())
            self.assertIn("auto-wp.py", (b.dir / ".awp-install/files").read_text().split())
            logs = list((b.home / ".local/state/awp-install").glob("install-*.log"))
            self.assertEqual(len(logs), 1)
            self.assertIn("summary", logs[0].read_text())
            self.assertIn("exit status: 0", r.stdout)
            self.assertIn("log out and in again", r.stdout)
            self.assertEqual(list(b.tmp.iterdir()), [])
            # I2: nothing is installed the second time.
            b.calls.write_text("")
            r = b.run()
            self.assertEqual(r.returncode, 0, r.stdout + r.out)
            self.assertEqual([x for x in b.log() if re.match(r"^(snap (install|refresh)|lxd init|usermod|apt-get install)", x)], [])
            self.assertIn(f"skip  {b.dir} holds awp {VERSION}", r.stdout)
            self.assertEqual(len(b.changes()), 5)

    def test_I3_wrong_digest(self):
        with tempfile.TemporaryDirectory() as d:
            b = Bench(d)
            bad = render_install_sh(b.d / "bad.sh", "b" * 64)
            r = b.run(script=bad)
            self.assertEqual(r.returncode, 4, r.stdout + r.out)
            self.assertIn("nothing was extracted", r.out)
            self.assertFalse(b.dir.exists())
            self.assertEqual(list(b.tmp.iterdir()), [])
            self.assertEqual([x for x in b.log() if x.startswith("sudo")], [])
            # I11: the same through AWP_INSTALL_ASSET_DIR.
            r = b.run(script=bad, AWP_INSTALL_ASSET_DIR=str(b.assets))
            self.assertEqual(r.returncode, 4)
            self.assertFalse(b.dir.exists())

    def test_I4_dry_run(self):
        with tempfile.TemporaryDirectory() as d:
            b = Bench(d)
            r = b.run("--dry-run", "--project", "p", "--", "--c", "--harness", "none")
            self.assertEqual(r.returncode, 0, r.stdout + r.out)
            self.assertEqual([x for x in b.log() if INSTALLING.match(x)], [])
            files = [p.relative_to(b.home).parts[:3] for p in b.home.rglob("*") if p.is_file()]
            self.assertEqual(files, [(".local", "state", "awp-install")])
            for needle in (f"would download https://github.com/canonical/awp/releases/download/{TAG}/awp-{VERSION}.tar.gz",
                           f"would extract awp-{VERSION}.tar.gz into {b.dir}",
                           "bin/setup-linux.sh", "would run: cd", "dry run: nothing was changed"):
                self.assertIn(needle, r.stdout)
            # With the release already there, setup-linux.sh prints its own plan.
            self.assertEqual(b.run("--yes").returncode, 0)
            b.calls.write_text("")
            (b.state / "snap-workshop").unlink()
            (b.snapbin / "workshop").unlink()
            r = b.run("--dry-run")
            self.assertIn("would run: sudo snap install --classic --channel=latest/stable workshop", r.stdout)
            self.assertEqual([x for x in b.log() if INSTALLING.match(x)], [])

    def old_install(self, b, version="0.11.0", files=("README.md", "old-only.txt")):
        (b.dir / ".awp-install").mkdir(parents=True)
        for f in files:
            (b.dir / f).write_text("old\n")
        (b.dir / ".awp-install/files").write_text("".join(f + "\n" for f in sorted(files)))
        (b.dir / ".awp-install/version").write_text(f"version={version}\ntag=v{version}\ncommit={'1' * 40}\nsha256={'2' * 64}\n")
        (b.dir / ".awp-install/changes").write_text("snap lxd installed 6/stable\n")

    def test_I5_no_terminal(self):
        with tempfile.TemporaryDirectory() as d:
            b = Bench(d)
            self.old_install(b)
            r = b.run()
            self.assertEqual(r.returncode, 2, r.stdout + r.out)
            self.assertIn("--yes", r.out)
            self.assertEqual((b.dir / "README.md").read_text(), "old\n")
            self.assertEqual([x for x in b.log() if x.startswith("sudo")], [])

    def test_I6_existing_installs(self):
        with tempfile.TemporaryDirectory() as d:
            # An older version: its files replaced, a project and a file of the person kept.
            b = Bench(d)
            self.old_install(b)
            (b.dir / "my-project").mkdir()
            (b.dir / "my-project/notes.txt").write_text("mine\n")
            r = b.run("--yes")
            self.assertEqual(r.returncode, 0, r.stdout + r.out)
            self.assertEqual((b.dir / "README.md").read_text(), "new readme\n")
            self.assertFalse((b.dir / "old-only.txt").exists())
            self.assertEqual((b.dir / "my-project/notes.txt").read_text(), "mine\n")
            self.assertIn("kept  " + str(b.dir / "my-project"), r.stdout)
            self.assertIn(f"version={VERSION}", (b.dir / ".awp-install/version").read_text())
            self.assertNotIn("my-project", (b.dir / ".awp-install/files").read_text())
            self.assertEqual(b.changes()[0], "snap lxd installed 6/stable")
        with tempfile.TemporaryDirectory() as d:
            b = Bench(d)
            self.old_install(b, version="0.13.0")
            r = b.run("--yes")
            self.assertEqual(r.returncode, 5, r.stdout + r.out)
            self.assertIn("never downgraded", r.out)
            self.assertEqual((b.dir / "README.md").read_text(), "old\n")
        with tempfile.TemporaryDirectory() as d:
            # A directory that is not an install, and an rc older than the release.
            b = Bench(d)
            b.dir.mkdir()
            (b.dir / "x").write_text("x\n")
            self.assertEqual(b.run("--yes").returncode, 5)
            shutil.rmtree(b.dir)
            self.old_install(b, version="0.12.0-rc1")
            self.assertEqual(b.run("--yes").returncode, 0)
        with tempfile.TemporaryDirectory() as d:
            # A clean git checkout at the release's commit is used as it is.
            b = Bench(d, identity=True)
            b.dir.mkdir()
            (b.dir / "README.md").write_text("clone\n")
            git(b.dir, "init", "-q")
            git(b.dir, "add", "-A")
            subprocess.run(["git", "-C", b.dir, "commit", "-q", "-m", "x"], env=b.env(), check=True)
            head = git(b.dir, "rev-parse", "HEAD")
            shutil.copytree(b.d / "assets", b.d / "assets2")
            # setup-linux.sh comes from the checkout in this case.
            (b.dir / "bin").mkdir()
            shutil.copy(REPO / "bin/setup-linux.sh", b.dir / "bin/setup-linux.sh")
            git(b.dir, "add", "-A")
            subprocess.run(["git", "-C", b.dir, "commit", "-q", "-m", "y"], env=b.env(), check=True)
            head = git(b.dir, "rev-parse", "HEAD")
            script = render_install_sh(b.d / "co.sh", sha256(b.tarball), commit=head)
            r = b.run(script=script)
            self.assertEqual(r.returncode, 0, r.stdout + r.out)
            self.assertIn("used as it is", r.stdout)
            self.assertFalse((b.dir / ".awp-install").exists())
            self.assertEqual(git(b.dir, "status", "--porcelain"), "")
            (b.dir / "README.md").write_text("changed\n")
            r = b.run(script=script)
            self.assertEqual(r.returncode, 5)
            self.assertIn(f"checkout {TAG}", r.out)

    def test_I6_lxd_rows_and_I14(self):
        with tempfile.TemporaryDirectory() as d:
            b = Bench(d)
            b.set("snap-lxd", "5.21/stable\n")
            r = b.run("--yes")
            self.assertEqual(r.returncode, 5, r.stdout + r.out)
            self.assertIn("--refresh-lxd", r.out)
            self.assertNotIn("sudo snap refresh lxd --channel=6/stable", b.log())
            r = b.run("--yes", "--refresh-lxd")
            self.assertEqual(r.returncode, 0, r.stdout + r.out)
            self.assertIn("sudo snap refresh lxd --channel=6/stable", b.log())
            self.assertIn("snap lxd refreshed 5.21/stable 6/stable", b.changes())
        with tempfile.TemporaryDirectory() as d:
            b = Bench(d)
            b.set("deb-lxd")
            r = b.run("--yes")
            self.assertEqual(r.returncode, 5)
            self.assertIn("deb package", r.out)
        with tempfile.TemporaryDirectory() as d:
            # I14: lxc is not called before the LXD snap is there; Docker: a
            # warning and no firewall change.
            b = Bench(d)
            b.stub("docker", "exit 0\n")
            r = b.run()
            self.assertEqual(r.returncode, 0, r.stdout + r.out)
            log = b.log()
            first_lxc = min(i for i, x in enumerate(log) if x.startswith("lxc "))
            self.assertLess(log.index("snap install lxd --channel=6/stable"), first_lxc)
            self.assertIn("sudo iptables -P FORWARD ACCEPT", r.stdout)
            self.assertEqual([x for x in log if x.startswith("iptables")], [])

    def test_I7_unsupported(self):
        cases = [("uname-m", "mips64\n", "unsupported architecture"), ("uid", "0\n", "not as root")]
        for name, value, needle in cases:
            with self.subTest(state=name), tempfile.TemporaryDirectory() as d:
                b = Bench(d)
                b.set(name, value)
                r = b.run("--yes")
                self.assertEqual(r.returncode, 3, r.stdout + r.out)
                self.assertIn(needle, r.out)
                self.assertFalse(b.dir.exists())
                self.assertEqual([x for x in b.log() if INSTALLING.match(x)], [])
        for release in ('ID=fedora\nVERSION_ID=43\nPRETTY_NAME="Fedora Linux 43"\n', 'ID=ubuntu\nVERSION_ID="22.04"\n', ""):
            with self.subTest(release=release), tempfile.TemporaryDirectory() as d:
                b = Bench(d)
                (b.d / "os-release").write_text(release)
                r = b.run("--yes")
                self.assertEqual(r.returncode, 3, r.stdout + r.out)
                self.assertIn("--allow-untested-os", r.out)
                self.assertFalse(b.dir.exists())
                r = b.run("--yes", "--allow-untested-os")
                self.assertEqual(r.returncode, 0, r.stdout + r.out)
        with tempfile.TemporaryDirectory() as d:
            b = Bench(d)
            (b.stubs / "snap").unlink()
            r = b.run("--yes")
            self.assertEqual(r.returncode, 3)
            self.assertIn("snapd is not installed", r.out)
            b.set("uname-s", "FreeBSD\n")
            self.assertEqual(b.run("--yes").returncode, 3)
        with tempfile.TemporaryDirectory() as d:
            b = Bench(d)
            shutil.rmtree(b.d / "systemd")
            self.assertEqual(b.run("--yes").returncode, 3)
            (b.d / "systemd").mkdir()
            b.set("df", "1000\n")
            r = b.run("--yes")
            self.assertEqual(r.returncode, 3)
            self.assertIn("GB needed", r.out)

    def test_I10_version_and_uninstall(self):
        with tempfile.TemporaryDirectory() as d:
            b = Bench(d)
            r = b.run("--version")
            self.assertEqual(r.returncode, 0)
            self.assertEqual(r.stdout, f"awp {VERSION} ({TAG}, commit {COMMIT})\n")
            self.assertFalse((b.home / ".local").exists())
            self.assertEqual(b.run("--no-such-option").returncode, 2)
            self.assertEqual(b.run("--uninstall").returncode, 1)
            self.assertEqual(b.run("--yes").returncode, 0)
            (b.dir / "my-project").mkdir()
            (b.dir / "my-project/f").write_text("mine\n")
            b.calls.write_text("")
            r = b.run("--uninstall")
            self.assertEqual(r.returncode, 0, r.stdout + r.out)
            out = r.stdout
            self.assertLess(out.index("apt poppler-utils"), out.index("snap lxd installed 6/stable"))
            for needle in ("sudo snap remove workshop", "sudo gpasswd -d tester lxd", "sudo snap remove --purge lxd", "Nothing was run"):
                self.assertIn(needle, out)
            self.assertEqual(b.log(), [])
            self.assertTrue((b.dir / "auto-wp.py").exists())
            b.set("instances", "my-container,RUNNING\n")
            r = b.run("--uninstall", "--yes")
            self.assertEqual(r.returncode, 0, r.stdout + r.out)
            self.assertIn("sudo snap remove workshop", b.log())
            self.assertIn("sudo gpasswd -d tester lxd", b.log())
            self.assertFalse((b.dir / "auto-wp.py").exists())
            self.assertFalse((b.dir / ".awp-install").exists())
            self.assertEqual((b.dir / "my-project/f").read_text(), "mine\n")
            # An LXD with instances is kept.
            self.assertIn("sudo lxc list --all-projects --format csv", b.log())
            self.assertNotIn("sudo snap remove --purge lxd", b.log())
            self.assertIn("kept LXD: it has instances", r.out)

    def test_I10_uninstall_keeps_an_lxd_it_cannot_list(self):
        """--uninstall --yes purges LXD only when `sudo lxc list
        --all-projects` answers, and answers nothing (design §6.8)."""
        cases = (
            # LXD does not answer, and has an instance: kept.
            ({"lxc-fails": "", "instances": "my-container,RUNNING\n"}, False, "kept LXD: 'sudo lxc list --all-projects' failed (exit 1)"),
            # An instance in another project only: kept.
            ({"instances-other-projects": "web,other,RUNNING\n"}, False, "kept LXD: it has instances"),
            # No instance anywhere: purged.
            ({}, True, None),
        )
        for state, purged, message in cases:
            with self.subTest(state=state), tempfile.TemporaryDirectory() as d:
                b = Bench(d)
                self.assertEqual(b.run("--yes").returncode, 0)
                for k, v in state.items():
                    b.set(k, v)
                b.calls.write_text("")
                r = b.run("--uninstall", "--yes")
                self.assertEqual(r.returncode, 0, r.stdout + r.out)
                self.assertIn("sudo lxc list --all-projects --format csv", b.log())
                self.assertEqual("sudo snap remove --purge lxd" in b.log(), purged, b.log())
                if message:
                    self.assertIn(message, r.out)
                self.assertFalse((b.dir / ".awp-install").exists())

    def test_I11_asset_dir(self):
        with tempfile.TemporaryDirectory() as d:
            b = Bench(d)
            r = b.run("--yes", AWP_INSTALL_ASSET_DIR=str(b.assets))
            self.assertEqual(r.returncode, 0, r.stdout + r.out)
            self.assertEqual([x for x in b.log() if x.startswith("curl")], [])
            self.assertIn(f"AWP_INSTALL_ASSET_DIR={b.assets}", r.stdout)
            self.assertTrue((b.dir / "auto-wp.py").exists())

    def test_I12_project(self):
        with tempfile.TemporaryDirectory() as d:
            b = Bench(d)
            for args in (["--project", "p", "--", "--c"], ["--project", "p", "--", "--harness", "none"],
                         ["--project", "p"], ["--", "--c", "--harness", "none"]):
                with self.subTest(args=args):
                    r = b.run(*args)
                    self.assertEqual(r.returncode, 2, r.stdout + r.out)
                    self.assertEqual(b.log(), [])
                    self.assertFalse(b.dir.exists())
            r = b.run("--yes", "--project", "p", "--", "--c", "--driver", "rmf", "--harness", "none")
            self.assertEqual(r.returncode, 0, r.stdout + r.out)
            log = b.log()
            self.assertIn(f"auto-wp.py --c --driver rmf --harness none p (in {b.dir})", log)
            # The new group is not in this session: preflight and launch run under sg.
            sg = [x for x in log if x.startswith("sg lxd -c")]
            self.assertEqual(len(sg), 2, log)
            self.assertIn(f"preflight (in {b.dir / 'p'})", log)
            self.assertIn(f"workshop launch (in {b.dir / 'p'})", log)
            self.assertIn(f"project {b.dir / 'p'} generated", b.changes())
            self.assertIn(f"cd {b.dir / 'p'} && workshop shell", r.stdout)
            # The same command again (README): the project is not generated
            # again (auto-wp.py would refuse it), and is launched.
            b.calls.write_text("")
            args = ("--yes", "--project", "p", "--", "--c", "--driver", "rmf", "--harness", "none")
            r = b.run("--dry-run", *args[1:])
            self.assertEqual(r.returncode, 0, r.stdout + r.out)
            self.assertIn(f"skip  project {b.dir / 'p'} (generated before", r.stdout)
            self.assertNotIn("would run: cd", r.stdout)
            # The dry run says the launch depends on the status.
            self.assertIn("only if its workshop is off: run", r.stdout)
            self.assertNotIn(f"would run: {b.dir / 'p'}/bin/preflight.sh", r.stdout)
            r = b.run(*args)
            self.assertEqual(r.returncode, 0, r.stdout + r.out)
            log = b.log()
            self.assertEqual([x for x in log if x.startswith("auto-wp.py")], [])
            # The workshop is launched already: read, not launched again
            # (the stub, as Workshop, fails a second launch).
            self.assertIn(f"workshop info (in {b.dir / 'p'})", log)
            self.assertNotIn(f"workshop launch (in {b.dir / 'p'})", log)
            self.assertIn(f"skip  workshop of {b.dir / 'p'} (status ready; not launched again)", r.stdout)
            # The options given again are said not to apply.
            self.assertIn("the auto-wp.py options given now, --c --driver rmf --harness none, are not applied", r.stdout)
            self.assertEqual(b.changes().count(f"project {b.dir / 'p'} generated"), 1)
            # A stopped workshop: not launched, and the next step says start.
            (b.dir / "p/.workshop/launched-status").write_text("Stopped\n")
            r = b.run(*args)
            self.assertEqual(r.returncode, 0, r.stdout + r.out)
            self.assertIn(f"cd {b.dir / 'p'} && workshop start", r.stdout)
            # Error, Pending, Waiting, an unknown or a missing status: not
            # usable as it is, exit 1 with the way out, nothing launched.
            for status, hint in (("Error", "workshop remove"), ("Pending", "wait for it to end"),
                                 ("Waiting", "workshop launch --continue"), ("Frozen", "does not handle"),
                                 ("NONE", "no status in the output")):
                with self.subTest(status=status):
                    (b.dir / "p/.workshop/launched-status").write_text(status + "\n")
                    b.calls.write_text("")
                    r = b.run(*args)
                    self.assertEqual(r.returncode, 1, r.stdout + r.out)
                    self.assertIn(hint, r.out)
                    self.assertIn("cannot be used as it is", r.out)
                    self.assertNotIn(f"workshop launch (in {b.dir / 'p'})", b.log())
                    self.assertNotIn(f"preflight (in {b.dir / 'p'})", b.log())
            (b.dir / "p/.workshop/launched-status").write_text("Stopped\n")
            # A first launch that failed leaves the workshop off: launched now.
            (b.dir / "p/.workshop/launched").unlink()
            b.calls.write_text("")
            r = b.run(*args)
            self.assertEqual(r.returncode, 0, r.stdout + r.out)
            self.assertIn(f"workshop launch (in {b.dir / 'p'})", b.log())
            # `workshop info` failing stops the run, before any launch.
            b.set("workshop-info-fails")
            b.calls.write_text("")
            r = b.run(*args)
            self.assertEqual(r.returncode, 1, r.stdout + r.out)
            self.assertIn("'workshop info' failed", r.out)
            self.assertNotIn(f"workshop launch (in {b.dir / 'p'})", b.log())
            (b.state / "workshop-info-fails").unlink()
            # A directory that holds a project auto-wp.py did not record is
            # still refused by auto-wp.py, as the real one refuses it.
            (b.dir / "other/config").mkdir(parents=True)
            r = b.run("--yes", "--project", "other", "--", "--c", "--harness", "none")
            self.assertEqual(r.returncode, 1, r.stdout + r.out)
            self.assertIn("auto-wp.py could not generate other", r.out)
        with tempfile.TemporaryDirectory() as d:
            b = Bench(d)
            b.set("session-lxd")
            b.set("preflight-rc", "1\n")
            r = b.run("--yes", "--project", "q", "--", "--rust", "--harness=claude")
            self.assertEqual(r.returncode, 1, r.stdout + r.out)
            log = b.log()
            self.assertIn(f"preflight (in {b.dir / 'q'})", log)
            self.assertEqual([x for x in log if x.startswith("workshop")], [])
            self.assertEqual([x for x in log if x.startswith("sg")], [])

    def test_I13_git_identity(self):
        with tempfile.TemporaryDirectory() as d:
            b = Bench(d)
            r = b.run("--yes")
            self.assertEqual(r.returncode, 0, r.stdout + r.out)
            self.assertIn('git config --global user.name "Your Name"', r.stdout)
            self.assertFalse((b.home / ".gitconfig").exists())
            r = b.run("--yes", "--git-name", "A Person", "--git-email", "a@example.invalid")
            self.assertEqual(r.returncode, 0, r.stdout + r.out)
            cfg = (b.home / ".gitconfig").read_text()
            self.assertIn("name = A Person", cfg)
            self.assertIn("email = a@example.invalid", cfg)
            self.assertIn("git config --global user.name", b.changes())
        with tempfile.TemporaryDirectory() as d:
            b = Bench(d, identity=True)
            before = (b.home / ".gitconfig").read_text()
            r = b.run("--yes", "--git-name", "Other", "--git-email", "o@example.invalid")
            self.assertEqual(r.returncode, 0, r.stdout + r.out)
            self.assertEqual((b.home / ".gitconfig").read_text(), before)

    def test_I15_piped(self):
        """Through a pipe, as `curl | bash -s --`: no child reads the script."""
        with tempfile.TemporaryDirectory() as d:
            b = Bench(d, identity=True)
            r = b.run("--yes", "--project", "p", "--", "--c", "--harness", "none", pipe=True)
            self.assertEqual(r.returncode, 0, r.stdout + r.out)
            self.assertEqual((b.state / "stdin").read_text(), "")
            self.assertIn("exit status: 0", r.stdout)
            self.assertTrue((b.dir / "p/bin/preflight.sh").exists())
            r = b.run("--version", pipe=True)
            self.assertEqual(r.stdout, f"awp {VERSION} ({TAG}, commit {COMMIT})\n")


class TestInstallWSL(unittest.TestCase):
    """I9: the WSL mode runs bin/setup-wsl.sh from the install directory."""

    def test_I9_wsl(self):
        with tempfile.TemporaryDirectory() as d:
            b = Bench(d, wsl=True, identity=True)
            (b.d / "meminfo").write_text("MemTotal:        7759462 kB\n")
            (b.d / "wsl.conf").write_text("[boot]\nsystemd=true\n")
            r = b.run("--wsl", "--keep-windows-access", WSL_DISTRO_NAME="autowp")
            self.assertEqual(r.returncode, 0, r.stdout + r.out)
            self.assertIn(f"+ {b.dir}/bin/setup-wsl.sh --keep-windows-access", r.stdout)
            log = b.log()
            for cmd in ("sudo snap install lxd --channel=6/stable", "sudo lxd init --auto",
                        "sudo usermod -aG lxd tester", "sudo snap install --classic workshop"):
                self.assertIn(cmd, log)
            self.assertEqual((b.d / "wsl.conf").read_text(), "[boot]\nsystemd=true\n")
            self.assertIn("wsl --terminate autowp", r.stdout)
            self.assertEqual((b.state / "stdin").read_text(), "")
            r = b.run("--wsl")
            self.assertEqual(r.returncode, 0, r.stdout + r.out)
            self.assertIn("automount", (b.d / "wsl.conf").read_text())
            self.assertIn("file /etc/wsl.conf (backup /etc/wsl.conf.autowp-orig)", b.changes())
        with tempfile.TemporaryDirectory() as d:
            # An LXD of the person's on another track is not moved silently.
            b = Bench(d, wsl=True)
            b.set("snap-lxd", "5.21/stable\n")
            r = b.run("--wsl")
            self.assertEqual(r.returncode, 5, r.stdout + r.out)
            self.assertNotIn("sudo snap refresh lxd --channel=6/stable", b.log())
        with tempfile.TemporaryDirectory() as d:
            # --wsl outside WSL is refused; a directory on a Windows drive too.
            self.assertEqual(Bench(d).run("--wsl").returncode, 3)
        with tempfile.TemporaryDirectory() as d:
            b = Bench(d, wsl=True)
            r = b.run("--dir", "/mnt/c/awp")
            self.assertEqual(r.returncode, 3)
            self.assertIn("Windows drive", r.out)


class TestInstallMac(unittest.TestCase):
    """I8: the macOS route, with a directory for the VM."""

    def test_I8_brew_and_new_vm(self):
        with tempfile.TemporaryDirectory() as d:
            b = Bench(d, mac=True, identity=True)
            b.ssh_key()
            r = b.run("--project", "p", "--", "--c", "--harness", "none")
            self.assertEqual(r.returncode, 0, r.out)
            log = b.log()
            self.assertIn("brew install --cask multipass", log)
            self.assertIn("create-multipass-instance.sh --name autowp --cpus 6 --memory 24G --disk 150G", log)
            self.assertLess(log.index("brew install --cask multipass"),
                            log.index("create-multipass-instance.sh --name autowp --cpus 6 --memory 24G --disk 150G"))
            self.assertTrue((b.vmhome / "awp/auto-wp.py").exists())
            self.assertIn(f"auto-wp.py --c --harness none p (in {b.vmhome / 'awp'})", log)
            self.assertIn(f"workshop launch (in {b.vmhome / 'awp/p'})", log)
            # The VM was reached with ssh; multipass exec was not needed.
            self.assertTrue(any(x.startswith("ssh ") for x in log))
            self.assertEqual([x for x in log if x.startswith("multipass exec")], [])
            self.assertEqual(b.changes(), ["multipass installed (brew)", "multipass instance autowp created",
                                           "project p generated in the VM"])
            for needle in ("ssh ubuntu@192.168.64.5", "caffeinate -s", "multipass delete autowp && multipass purge"):
                self.assertIn(needle, r.out)
            # Nothing in the VM read the installer, and no child of the Mac read it.
            self.assertNotIn("awp_release()", (b.state / "vm-stdin").read_text())
            # The same command again: the VM's project is launched, not
            # generated again.
            b.calls.write_text("")
            r = b.run("--project", "p", "--", "--c", "--harness", "none")
            self.assertEqual(r.returncode, 0, r.out)
            log = b.log()
            self.assertEqual([x for x in log if x.startswith("auto-wp.py")], [])
            self.assertNotIn(f"workshop launch (in {b.vmhome / 'awp/p'})", log)
            self.assertIn(f"workshop info (in {b.vmhome / 'awp/p'})", log)
            self.assertIn("not launched again", r.out)
            self.assertEqual(b.changes().count("project p generated in the VM"), 1)
            # In Error in the VM: exit 1 with the way out; `workshop info`
            # failing: exit 1 (rc 4); nothing launched either time.
            (b.vmhome / "awp/p/.workshop/launched-status").write_text("Error\n")
            b.calls.write_text("")
            r = b.run("--project", "p", "--", "--c", "--harness", "none")
            self.assertEqual(r.returncode, 1, r.out)
            self.assertIn("workshop remove", r.out)
            self.assertIn("cannot be used as it is", r.out)
            self.assertNotIn(f"workshop launch (in {b.vmhome / 'awp/p'})", b.log())
            (b.vmhome / "awp/p/.workshop/launched-status").write_text("Stopped\n")
            r = b.run("--project", "p", "--", "--c", "--harness", "none")
            self.assertEqual(r.returncode, 0, r.out)
            self.assertIn("stopped, already in the VM", r.out)
            (b.vmhome / "awp/p/.workshop/launched-status").unlink()
            b.set("workshop-info-fails")
            b.calls.write_text("")
            r = b.run("--project", "p", "--", "--c", "--harness", "none")
            self.assertEqual(r.returncode, 1, r.out)
            self.assertIn("'workshop info' failed for p in the VM", r.out)
            self.assertNotIn(f"workshop launch (in {b.vmhome / 'awp/p'})", b.log())
            (b.state / "workshop-info-fails").unlink()
            # Its workshop off (a failed first launch): launched now.
            (b.vmhome / "awp/p/.workshop/launched").unlink()
            b.calls.write_text("")
            r = b.run("--project", "p", "--", "--c", "--harness", "none")
            self.assertEqual(r.returncode, 0, r.out)
            self.assertIn(f"workshop launch (in {b.vmhome / 'awp/p'})", b.log())
            self.assertIn("project p (generated before) launched in the VM", r.out)
            self.assertIn("are not applied", r.out)
            # Again: nothing installed, the VM not recreated, its copy already current.
            b.calls.write_text("")
            r = b.run(pipe=True)
            self.assertEqual(r.returncode, 0, r.out)
            log = b.log()
            self.assertEqual([x for x in log if x.startswith(("brew", "create-multipass", "installer"))], [])
            self.assertIn(f"skip  {b.vmhome / 'awp'} holds awp {VERSION}", r.out)
            self.assertEqual((b.state / "stdin").read_text() if (b.state / "stdin").exists() else "", "")

    def test_I8_pkg_route(self):
        with tempfile.TemporaryDirectory() as d:
            b = Bench(d, mac=True, identity=True)
            (b.stubs / "brew").unlink()
            r = b.run()
            self.assertEqual(r.returncode, 2, r.out)
            self.assertIn("--yes", r.out)
            r = b.run("--yes")
            self.assertEqual(r.returncode, 0, r.out)
            log = b.log()
            self.assertIn("curl https://github.com/canonical/multipass/releases/download/v1.17.2/" + MULTIPASS_PKG, log)
            for prefix in ("pkgutil --check-signature", "spctl --assess --type install", "sudo installer -pkg"):
                self.assertTrue(any(x.startswith(prefix) for x in log), prefix)
            self.assertIn("multipass installed (pkg)", b.changes())
            # No SSH key on this Mac: the VM is reached with multipass exec only.
            self.assertEqual([x for x in log if x.startswith(("ssh ", "scp "))], [])
            self.assertTrue(any(x.startswith("multipass exec autowp -- test -e /var/lib/autowp-setup-done") for x in log))
        self.assertIn("signed by Developer ID Installer: Canonical Group Limited (X4QN7LTP59), notarized", r.out)
        # Unsigned, not notarized, or signed by any other leaf certificate,
        # even one whose name holds Canonical's.
        for state, value in (("pkg-unsigned", ""), ("spctl-reject", ""),
                             ("pkg-signer", "Developer ID Installer: Canonical Impostor Ltd (ABCDE12345)"),
                             ("pkg-signer", "Developer ID Installer: Canonical Group Limited (ABCDE12345)"),
                             ("pkg-signer", "Developer ID Installer: Canonical Group Limited (X4QN7LTP59) 2")):
            with self.subTest(state=state, value=value), tempfile.TemporaryDirectory() as d:
                b = Bench(d, mac=True)
                (b.stubs / "brew").unlink()
                b.set(state, value)
                r = b.run("--yes")
                self.assertEqual(r.returncode, 4, r.out)
                self.assertEqual([x for x in b.log() if x.startswith("sudo installer")], [])

    def test_I8_leaf_certificate(self):
        """multipass_leaf, which install.sh and the macOS smoke job both use,
        on the fixtures of installers.yml."""
        script = 'eval "$(sed \'$d\' "$1")"; awp_release; [ "$(multipass_leaf)" = "$MULTIPASS_SIGNER" ]'
        good = ("   Certificate Chain:\n    1. Developer ID Installer: Canonical Group Limited (X4QN7LTP59)\n"
                "       Expires: 2027-02-01\n    2. Developer ID Certification Authority\n",
                "\t1.  Developer ID Installer: Canonical Group Limited (X4QN7LTP59) \r\n")
        bad = ("    1. Developer ID Installer: Canonical Impostor (X4QN7LTP59)\n",
               "    1. Developer ID Installer: Canonical Group Limited (ABCDE12345)\n",
               "    2. Developer ID Installer: Canonical Group Limited (X4QN7LTP59)\n", "")
        for text, rc in [(t, 0) for t in good] + [(t, 1) for t in bad]:
            with self.subTest(text=text):
                r = run(["bash", "-c", script, "_", INSTALL_SH], input=text)
                self.assertEqual(r.returncode, rc, r.stderr)

    def test_I8_existing_vm_is_updated(self):
        with tempfile.TemporaryDirectory() as d:
            b = Bench(d, mac=True)
            b.ssh_key()
            b.multipass_installed()
            b.vm_exists()
            old = b.vmhome / "awp"
            (old / ".awp-install").mkdir(parents=True)
            (old / "README.md").write_text("old\n")
            (old / ".awp-install/files").write_text("README.md\n")
            (old / ".awp-install/version").write_text(f"version=0.11.0\ntag=v0.11.0\ncommit={'1' * 40}\nsha256={'2' * 64}\n")
            (old / "my-project").mkdir()
            (old / "my-project/x").write_text("mine\n")
            r = b.run()
            self.assertEqual(r.returncode, 2, r.out)
            self.assertEqual((old / "README.md").read_text(), "old\n")
            b.calls.write_text("")
            r = b.run("--yes")
            self.assertEqual(r.returncode, 0, r.out)
            log = b.log()
            self.assertEqual([x for x in log if x.startswith("create-multipass")], [])
            self.assertTrue(any(x.startswith("scp ubuntu@192.168.64.5:/home/ubuntu/.awp-install-") for x in log), log)
            self.assertEqual([x for x in log if x.startswith("curl")],
                             [f"curl https://github.com/canonical/awp/releases/download/{TAG}/awp-{VERSION}.tar.gz"])
            self.assertEqual((old / "README.md").read_text(), "new readme\n")
            self.assertEqual((old / "my-project/x").read_text(), "mine\n")
            self.assertIn(f"version={VERSION}", (old / ".awp-install/version").read_text())
            self.assertEqual(list(b.vmhome.glob(".awp-install-*")), [])

    def test_I8_wait_unreachable_and_git(self):
        with tempfile.TemporaryDirectory() as d:
            b = Bench(d, mac=True)
            b.multipass_installed()
            b.set("vm-setup-fails")
            (b.vmroot / "var/log/autowp-setup.log").write_text("E: Unable to fetch some archives\n")
            r = b.run("--wait-timeout", "1")
            self.assertEqual(r.returncode, 1, r.out)
            self.assertIn("E: Unable to fetch some archives", r.out)
            self.assertIn("did not finish in 1 minutes", r.out)
            # A re-run resumes the wait, and does not recreate the VM.
            (b.vmroot / "var/lib/autowp-setup-done").write_text("")
            b.calls.write_text("")
            r = b.run()
            self.assertEqual(r.returncode, 0, r.out)
            self.assertEqual([x for x in b.log() if x.startswith("create-multipass")], [])
        with tempfile.TemporaryDirectory() as d:
            b = Bench(d, mac=True)
            b.ssh_key()
            b.multipass_installed()
            b.vm_exists()
            b.set("ssh-fails")
            b.set("mp-exec-fails")
            r = b.run("--yes")
            self.assertEqual(r.returncode, 1, r.out)
            self.assertIn("Local Network", r.out)
        with tempfile.TemporaryDirectory() as d:
            # No Command Line Tools: git is not called on the Mac; the
            # identity is set in the VM from the options.
            b = Bench(d, mac=True)
            b.multipass_installed()
            (b.state / "clt").unlink()
            # git on the Mac would open the dialog; in the VM it is git.
            b.stub("git", 'case $HOME in "$VMROOT"*) exec "$TOOLS/git" "$@" ;; esac\n'
                          'printf "mac-git %s\\n" "$*" >> "$CALLS"; exit 1\n')
            r = b.run("--git-name", "A Person", "--git-email", "a@example.invalid", TOOLS=str(b.tools))
            self.assertEqual(r.returncode, 0, r.out)
            self.assertIn("create-multipass-instance.sh --name autowp --cpus 6 --memory 24G --disk 150G --no-git-info", b.log())
            self.assertEqual([x for x in b.log() if x.startswith("mac-git")], [])
            cfg = (b.vmhome / ".gitconfig").read_text()
            self.assertIn("name = A Person", cfg)
            self.assertIn("email = a@example.invalid", cfg)

    def test_I8_dry_run_and_refusals(self):
        with tempfile.TemporaryDirectory() as d:
            b = Bench(d, mac=True)
            r = b.run("--dry-run")
            self.assertEqual(r.returncode, 0, r.out)
            self.assertEqual([x for x in b.log() if x.startswith(("brew", "curl", "create", "sudo", "multipass exec"))], [])
            self.assertIn("would run: brew install --cask multipass", r.out)
            self.assertFalse(b.dir.exists())
            b.set("sw-vers", "12.7\n")
            self.assertEqual(b.run("--yes").returncode, 3)
            b.set("sw-vers", "15.2\n")
            b.multipass_installed()
            b.set("df", str(100 * 1048576) + "\n")
            r = b.run("--yes")
            self.assertEqual(r.returncode, 3, r.out)
            self.assertIn("disk for the VM", r.out)
            self.assertEqual(b.run("--yes", "--disk", "50G").returncode, 0)


if __name__ == "__main__":
    unittest.main()
