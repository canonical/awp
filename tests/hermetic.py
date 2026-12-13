"""The environment of the level-1 tests: nothing of the host but PATH.

The scripts under test read HOME (the user's ~/.claude, ~/.config/opencode,
git's ~/.gitconfig), TMPDIR, the provider variables (ANTHROPIC_*, ...),
CLAUDE_CODE_OAUTH_TOKEN, the CC_* knobs of the cc driver and git's GIT_*
variables. A test that inherits them passes or fails with the account of
whoever runs it. So each test module runs in a scrubbed environment:

    import hermetic
    setUpModule, tearDownModule = hermetic.scrub, hermetic.restore

`scrub` replaces os.environ, for the whole module, with `minimal_env()`:
the host's PATH, LANG=C.UTF-8, a scratch HOME (with a .gitconfig that
holds a test identity, as CI's runner has one) and a scratch TMPDIR, and
git without its system configuration. `restore` puts the host's back and
removes the scratch directory. A test that wants a variable sets it.

What the host can genuinely provide (a Lean toolchain, a working bwrap)
is asked for by name: `host_env(name)` reads the environment the tests
were started with, and a test skips with a reason when the host lacks it.
"""
import os
import shutil
import tempfile
from pathlib import Path

# The environment the tests were started with, read only by host_env().
HOST = dict(os.environ)

IDENTITY = {"name": "auto-wp tests", "email": "tests@auto-wp.invalid"}

_scrub = None   # (the host environment, the scratch root) while scrubbed


def host_env(name, default=None):
    """A variable of the environment the tests were started with: only for
    an opt-in to a host capability (CC_TEST_LAKE), never for a default."""
    return HOST.get(name, default)


def make_home(home):
    """A HOME with nothing of a user's account but a git identity."""
    home = Path(home)
    home.mkdir(parents=True, exist_ok=True)
    (home / ".gitconfig").write_text(
        f"[user]\n\tname = {IDENTITY['name']}\n\temail = {IDENTITY['email']}\n")
    return home


def minimal_env(home, tmpdir, **extra):
    """PATH from the host, the rest fixed: what a test hands a script."""
    env = {"PATH": HOST.get("PATH") or "/usr/bin:/bin", "LANG": "C.UTF-8",
           "HOME": str(home), "TMPDIR": str(tmpdir), "GIT_CONFIG_NOSYSTEM": "1"}
    env.update({k: str(v) for k, v in extra.items()})
    return env


def scrub():
    """setUpModule: os.environ becomes minimal_env() over a scratch root."""
    global _scrub
    if _scrub is not None:
        return
    root = Path(tempfile.mkdtemp(prefix="autowp-tests-")).resolve()
    home, tmp = make_home(root / "home"), root / "tmp"
    tmp.mkdir()
    saved = dict(os.environ)
    os.environ.clear()
    os.environ.update(minimal_env(home, tmp))
    tempfile.tempdir = None          # gettempdir() caches the host's TMPDIR
    _scrub = (saved, root)


def restore():
    """tearDownModule: the host's environment back, the scratch root gone."""
    global _scrub
    if _scrub is None:
        return
    saved, root = _scrub
    os.environ.clear()
    os.environ.update(saved)
    tempfile.tempdir = None
    shutil.rmtree(root, ignore_errors=True)
    _scrub = None
