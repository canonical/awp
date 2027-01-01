"""Depth format 3, the corpus (revision 2): seeds, fetch, locators, normal form.

The corpus of format 3 is the documentation of the target that the intent
author may be given beside the in-tree documents. No model is in this code,
and no campaign agent selects a URL: the seeds come from the pristine tree
(the `W:` lines of its maintainer file for the scope, when that file is the
baseline's, and the URLs of its in-tree documents that name the target) and
from a declaration made at generation (`auto-wp.py --corpus-seed`), read in
the manifest **at the skill pin**, with the gate `target_public`. Each
document is fetched from an immutable locator older than the campaign, so a
third party can fetch the same bytes again, and the text of each is put in
one normal form.

Revision 2 builds the fetch and the record, and rules C-S0 to C-S2 of
`bin/cc-lint.sh --corpus`. It stages nothing: every fetched document is
`quarantined unfiltered` until the leak filter and the screener exist (later
revisions). A PASS of `--corpus` is the campaign's own statement about files
it can write; the evidence of provenance is a `verify --refetch` run outside
the campaign (the plan's F3). It is run as `bin/cc-corpus.sh
seeds|fetch|verify PREFIX`, which goes through the loader of bin/cc-lint.sh,
so this file is read at the skill pin like the rest of format 3.

Environment:
- CC_CORPUS_AGE: days before the campaign's start (the date of the skill pin)
  that every locator must predate. It may only raise the age of the pinned
  manifest's `corpus_age` (default 14); a lower value is refused.
- CC_CORPUS_ARCHIVE, CC_CORPUS_FORGE: the web archive's base URL and the
  base that stands for every forge of a wiki, for the tests. Either is
  recorded in corpus-fetch.json, and C-S2 fails every row fetched through it.
- CC_CORPUS_SCOUT: the scout is not built; set, the script refuses
  (`scout-unavailable`).
"""

import datetime
import hashlib
import html.parser
import ipaddress
import json
import os
import posixpath
import re
import shutil
import subprocess
import sys
import tempfile
import time
import unicodedata
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

ARCHIVE = "https://web.archive.org"
HEADER = ("id", "class", "status", "locator", "retrieved", "bytes", "sha256", "extractor", "text-sha256",
          "staged-sha256", "redacted", "license", "seed", "round", "title")
SEED_HEADER = ("class", "url", "source")
CLASSES = ("K1", "K2", "K3", "K4", "K5", "K6", "K7", "-")
STATUS = re.compile(r"staged|deferred|quarantined \S.*|blocked \S.*")
LOCATOR = re.compile(r"git:(?P<url>\S+\.wiki\.git)@(?P<commit>[0-9a-f]{40}):(?P<path>[^\t]+)"
                     r"|archive:(?P<ts>\d{14}):(?P<aurl>https?://\S+)"
                     r"|tree:(?P<tree>[^\t]+)|supplied:(?P<supplied>[^\t]+)")
DEFAULT_AGE = 14
# Forges by type (spec 3.2): a root of a project, a group or a user is
# refused as a seed. A wiki is resolved on these hosts only.
GITLAB = ("gitlab.com", "salsa.debian.org", "gitlab.freedesktop.org", "gitlab.gnome.org", "invent.kde.org",
          "framagit.org")
TWO_SEGMENTS = ("github.com", "codeberg.org", "bitbucket.org")
EVERY_PATH = ("git.kernel.org", "git.sr.ht", "sr.ht", "cgit.freedesktop.org")
# The deny-list of spec 3.3, matched on the canonical URL (canonical): forge
# paths that are code, and the sites that hold code, patches or mail.
DENY_PATH = re.compile(r"/-/(tree|blob|raw|commit|commits|merge_requests|issues|snippets|search|compare|blame)"
                       r"(/|$)|/(tree|blob|raw|commit|commits|pull|pulls|issues|compare|blame|search|archive"
                       r"|src|plain|source|xref|snapshot|patch)/|/(doxygen|api|driver-api|core-api)/|/pipermail/")
DENY_QUERY = re.compile(r"(^|[;&])a=(blob|tree|blob_plain|commit|commitdiff|snapshot|patch)($|[;&])")
DENY_HOST = re.compile(r"(^|\.)(lore\.kernel\.org|marc\.info|mail-archive\.com|pastebin\.com|gist\.github\.com"
                       r"|raw\.githubusercontent\.com|raw\.github\.com|api\.github\.com|sourcegraph\.com"
                       r"|grep\.app|searchcode\.com|codesearch\.debian\.net|elixir\.bootlin\.com|lkml\.org"
                       r"|groups\.google\.com|spinics\.net|lwn\.net)$|^(lists|patchwork|paste|mail)\.")
CHALLENGE = (b"_Incapsula_Resource", b"cf-chl", b"captcha")
DECLARES_GITLAB = re.compile(rb"<meta[^>]+content=[\"']GitLab[\"']", re.I)
WIKI = re.compile(r"https://(?P<host>[^/\s\"'<>]+)/(?P<path>[^\s\"'<>]+?)/-/wikis(/[^\s\"'<>]*)?"
                  r"|https://github\.com/(?P<owner>[^/\s\"'<>]+)/(?P<proj>[^/\s\"'<>]+)/wiki(/[^\s\"'<>]*)?")
LICENSES = (("open", re.compile(r"GNU Free Documentation License|Creative Commons|\bCC[- ]BY\b|\bCC0\b|"
                                r"GNU General Public License|\bGPL(v?[23])?\b|MIT License|Apache License|"
                                r"BSD[- ](2|3)[- ]Clause|licensed under the terms of", re.I)),
            ("public-domain", re.compile(r"\bpublic domain\b", re.I)))
MAX_BYTES = 20 * 1024 * 1024
MAX_TEXT = 2 * 1024 * 1024
MIN_WORDS = 150
MAX_CRAWL = 200
BLOCKED_KEPT = 4096
# The budget of one fetch (spec 3.3 gives the per-document bounds; these
# bound the whole): requests, bytes, and wall time.
BUDGET = {"requests": 3000, "bytes": 512 * 1024 * 1024, "seconds": 3 * 3600}
DOC_SECONDS = 120
USER_AGENT = "awp-cc-corpus/1"


def die(msg, code=2):
    sys.stderr.write(f"cc-corpus: {msg}\n")
    sys.exit(code)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def paths(prefix):
    d = Path(f"{prefix}-intent")
    return {"dir": d, "seeds": d / "corpus-seeds.tsv", "corpus": d / "CORPUS.tsv", "store": d / "corpus",
            "meta": d / "corpus-fetch.json", "refetch": d / "corpus-refetch.tsv"}


def pinned_manifest(api):
    """config/auto-wp.json as the skill pin holds it: the declaration of the
    person at generation, which no campaign agent can edit."""
    try:
        m = json.loads(api.pin_text("config/auto-wp.json") or "{}")
    except ValueError:
        m = {}
    return m if isinstance(m, dict) else {}


# --- URLs -------------------------------------------------------------------

def normal_url(u):
    """A URL with a scheme (https:// when it had none), no fragment, and no
    trailing slash on its path."""
    u = u.strip().strip("<>").rstrip(",;:)")
    # A full stop that ends a sentence is not part of the URL; a dot segment
    # (`/.`, `/..`) is, and resolves later (canonical).
    while u.endswith(".") and not re.search(r"/\.{1,2}$", u):
        u = u[:-1]
    if not re.match(r"[A-Za-z][A-Za-z0-9+.-]*:", u):
        u = "https://" + u
    p = urllib.parse.urlsplit(u)
    return urllib.parse.urlunsplit((p.scheme.lower(), p.netloc.lower(), p.path.rstrip("/") or "", p.query, ""))


def canonical(u):
    """(scheme, host, path, query) as the refusals match them: the host
    lower-cased, without a trailing dot or a leading `www.`; the path
    percent-decoded, with its dot segments resolved, lower-cased."""
    p = urllib.parse.urlsplit(u)
    host = (p.hostname or "").rstrip(".")
    if host.startswith("www."):
        host = host[4:]
    path = urllib.parse.unquote(p.path)
    path = posixpath.normpath("/" + path) if path else ""
    path = "" if path == "/" else path
    return p.scheme.lower(), host, path.lower(), urllib.parse.unquote(p.query).lower()


def address_host(host):
    try:
        ipaddress.ip_address(host.strip("[]"))
        return True
    except ValueError:
        return False


def seed_refusal(u):
    """Why a URL can never be a seed (spec 3.2), or None."""
    p = urllib.parse.urlsplit(u)
    scheme, host, path, _ = canonical(u)
    if scheme in ("git", "ssh", "git+ssh") or path.rstrip("/").endswith(".git"):
        return "seed-is-repository"
    if scheme not in ("http", "https"):
        return "seed-scheme"
    if p.username or p.password or p.port or address_host(host) or not host:
        return "seed-host"
    segs = [s for s in path.split("/") if s]
    if host in GITLAB and "/-/" not in path + "/":
        return "seed-is-repository"
    if host in TWO_SEGMENTS and 1 <= len(segs) <= 2:
        return "seed-is-repository"
    if host in EVERY_PATH or host.endswith(".sr.ht"):
        return "seed-is-repository"
    return deny(u)


def deny(u):
    """Why the deny-list of spec 3.3 drops a URL, or None."""
    _, host, path, query = canonical(u)
    if DENY_HOST.search(host):
        return "denied host"
    if DENY_PATH.search(path + "/") or DENY_QUERY.search(query):
        return "denied path"
    return None


URL_IN_TEXT = re.compile(r"(?<![\w/])(?:https?://|www\.)[^\s<>()\"'`\]\[]+")


def urls_in(text):
    return [normal_url(m.group(0)) for m in URL_IN_TEXT.finditer(text)]


# --- the tree -----------------------------------------------------------------

def maintainer_entries(text):
    """The entries of a MAINTAINERS file: [{letter: [values]}]."""
    out, cur = [], {}
    for line in text.split("\n"):
        m = re.match(r"([A-Z]):\s*(.*\S)\s*$", line)
        if m:
            cur.setdefault(m.group(1), []).append(m.group(2))
        elif not line.strip():
            if cur:
                out.append(cur)
            cur = {}
    if cur:
        out.append(cur)
    return out


def pattern_matches(pattern, scope):
    """Whether an `F:` pattern of a MAINTAINERS entry matches the scope path."""
    import fnmatch
    pat = pattern.rstrip("/")
    scope = scope.strip("/")
    if not scope or scope == ".":
        return False
    if pattern.endswith("/"):
        return scope == pat or scope.startswith(pat + "/")
    return fnmatch.fnmatch(scope, pat) or scope == pat or scope.startswith(pat + "/")


def tree_of(api, prefix):
    c = api.Campaign(prefix)
    toe = c.toe()
    src, scope = toe.get("source_dir"), toe.get("scope_dir") or "."
    if not isinstance(src, str) or not os.path.isdir(src):
        die(f"{c.cc7}/toe.json: source_dir is not a directory of this project")
    name = os.path.basename(os.path.normpath(os.path.join(src, scope)))
    return c, src, scope, name


def relevant_docs(api, c, src, scope, name):
    """The admissible in-tree documents that name the target, and those one
    such document names by path or links to, ranked (spec 3.2, K7):
    [(path, occurrences)]."""
    words = {w for w in (name, os.path.basename(scope.strip("/"))) if w and w != "."}
    docs = {p: dg for dg, p in api.compute_sources(c) if os.path.normpath(p).startswith(os.path.normpath(src))}
    texts = {}
    for p in docs:
        try:
            texts[p] = Path(p).read_text(encoding="utf-8", errors="replace")
        except OSError:
            continue
    score = {p: sum(len(re.findall(rf"(?<![\w-]){re.escape(w)}(?![\w-])", t, re.I)) for w in words)
             for p, t in texts.items()}
    matched = {p for p, n in score.items() if n}
    linked = set()
    for p in matched:
        for q in texts:
            if q in matched:
                continue
            rel = os.path.relpath(q, src)
            if rel in texts[p] or os.path.basename(q) in re.findall(r"[\w./-]+", texts[p]):
                linked.add(q)
    return sorted(((p, score[p]) for p in matched | linked), key=lambda x: (-x[1], x[0]))


def seeds(api, prefix, notes=None):
    """The seed rows: declared (the pinned manifest), then tree (the W: lines
    of the baseline's MAINTAINERS, then the URLs of the relevant documents)."""
    if os.environ.get("CC_CORPUS_SCOUT"):
        die("scout-unavailable: the scout of the corpus is not built in this revision; unset CC_CORPUS_SCOUT", 1)
    notes = notes if notes is not None else []
    c, src, scope, name = tree_of(api, prefix)
    rows, seen = [], set()

    def add(cls, url, source):
        u = normal_url(url)
        if u not in seen:
            seen.add(u)
            rows.append((cls, u, source))
    for s in pinned_manifest(api).get("corpus_seeds") or []:
        if isinstance(s, dict) and s.get("class") in CLASSES and isinstance(s.get("url"), str):
            add(s["class"], s["url"], "declared")
    mf = Path(src) / "MAINTAINERS"
    if mf.is_file():
        if api.Baseline(c.toe()).unchanged("MAINTAINERS", str(mf)):
            for e in maintainer_entries(mf.read_text(encoding="utf-8", errors="replace")):
                if any(pattern_matches(f, scope) for f in e.get("F", [])):
                    for w in e.get("W", []):
                        add("K1", w, "tree")
        else:
            notes.append(f"{mf}: not the baseline's file (no row, or another digest): no W: seed is read")
    for p, _ in relevant_docs(api, c, src, scope, name):
        for u in urls_in(Path(p).read_text(encoding="utf-8", errors="replace")):
            add("-", u, "tree")
    return rows


# --- the fetch ------------------------------------------------------------------

def age_of(api):
    """The age of the corpus in days: the pinned manifest's corpus_age
    (default 14), which CC_CORPUS_AGE may raise and never lower."""
    base = pinned_manifest(api).get("corpus_age", DEFAULT_AGE)
    if not isinstance(base, int) or isinstance(base, bool) or base < 0:
        die(f"corpus_age of the pinned manifest is {base!r}, not a number of days")
    env = os.environ.get("CC_CORPUS_AGE")
    if env is None:
        return base
    if not re.fullmatch(r"[0-9]{1,4}", env):
        die(f"CC_CORPUS_AGE={env!r}: a number of days")
    if int(env) < base:
        die(f"CC_CORPUS_AGE={env} is below the age of this campaign ({base} days): it may only raise it")
    return int(env)


def pin_date(api):
    r = subprocess.run(["git", "show", "-s", "--format=%ct", api.pin], capture_output=True, text=True)
    if r.returncode != 0:
        die("the skill pin has no date")
    return datetime.datetime.fromtimestamp(int(r.stdout.strip()), datetime.timezone.utc)


def cutoff(api, age=None):
    """The campaign's start (the date of the skill pin) minus the age."""
    return pin_date(api) - datetime.timedelta(days=age_of(api) if age is None else age)


class Budget:
    def __init__(self):
        self.start, self.requests, self.bytes = time.monotonic(), 0, 0

    def spent(self):
        return self.requests >= BUDGET["requests"] or self.bytes >= BUDGET["bytes"] or \
            time.monotonic() - self.start >= BUDGET["seconds"]


class NoRedirect(urllib.request.HTTPRedirectHandler):
    """No redirect is followed: each hop is a decision of fetch()."""

    def redirect_request(self, req, fp, code, msg, headers, newurl):
        return None


OPENER = urllib.request.build_opener(NoRedirect)


class Blocked(Exception):
    pass


def http_get(url, budget=None):
    """The bytes of one request (no redirect followed, a deadline per
    document, at most MAX_BYTES + 1 read). A redirect raises Blocked with its
    target as `redirect <url>`."""
    if budget is not None:
        if budget.spent():
            raise Blocked("budget")
        budget.requests += 1
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    end = time.monotonic() + DOC_SECONDS
    try:
        with OPENER.open(req, timeout=30) as r:
            chunks, n = [], 0
            while n <= MAX_BYTES:
                if time.monotonic() > end:
                    raise Blocked("timeout")
                b = r.read(65536)
                if not b:
                    break
                chunks.append(b)
                n += len(b)
    except urllib.error.HTTPError as e:
        if 300 <= e.code < 400 and e.headers.get("Location"):
            raise Blocked("redirect " + urllib.parse.urljoin(url, e.headers["Location"])) from None
        raise
    data = b"".join(chunks)
    if budget is not None:
        budget.bytes += len(data)
    return data


def archive_base():
    return (os.environ.get("CC_CORPUS_ARCHIVE") or ARCHIVE).rstrip("/")


def snapshot(url, before, budget=None):
    """The timestamp of the newest archive snapshot of url with status 200
    older than before, or None."""
    q = urllib.parse.urlencode({"url": url, "to": before.strftime("%Y%m%d%H%M%S"), "output": "json",
                                "filter": "statuscode:200", "limit": "-1"})
    try:
        rows = json.loads(http_get(f"{archive_base()}/cdx/search/cdx?{q}", budget) or b"[]")
    except (OSError, ValueError, Blocked):
        return None
    stamps = [r[1] for r in rows[1:] if isinstance(r, list) and len(r) > 1 and isinstance(r[1], str)
              and re.fullmatch(r"\d{14}", r[1])]
    stamps = [t for t in stamps if t <= before.strftime("%Y%m%d%H%M%S")]
    return max(stamps) if stamps else None


def snapshot_bytes(ts, url, before, budget=None):
    """(timestamp served, bytes) of the raw snapshot. The archive may answer
    with a redirect to another capture: it is followed once, only to the same
    archive, only for the same URL, and only when that capture is before the
    cut-off."""
    base = archive_base()
    try:
        return ts, http_get(f"{base}/web/{ts}id_/{url}", budget)
    except Blocked as e:
        m = re.fullmatch(re.escape(base) + r"/web/(\d{14})id_/(.*)", str(e)[len("redirect "):]) \
            if str(e).startswith("redirect ") else None
        if not m or normal_url(m.group(2)) != normal_url(url):
            raise Blocked("redirect") from None
        if m.group(1) > before.strftime("%Y%m%d%H%M%S"):
            raise Blocked("after-cut-off") from None
        return m.group(1), http_get(f"{base}/web/{m.group(1)}id_/{url}", budget)


def kind_of(data):
    """The type of a document by its bytes (spec 3.3): pdf, html, or text
    (UTF-8 with no NUL byte); otherwise None."""
    if data.startswith(b"%PDF-"):
        return "pdf"
    head = data[:2048].lower().lstrip()
    if head.startswith((b"<!doctype html", b"<html")) or b"<html" in head[:512]:
        return "html"
    if b"\0" in data:
        return None
    try:
        data.decode("utf-8")
    except UnicodeDecodeError:
        return None
    return "text"


class _Text(html.parser.HTMLParser):
    """The text of an HTML page: headings as Markdown heading lines, one
    paragraph per block element, no script, style or navigation."""

    SKIP = {"script", "style", "nav", "noscript", "template", "svg"}
    BLOCK = {"p", "div", "li", "tr", "br", "pre", "section", "article", "dd", "dt", "blockquote", "table"}

    def reset(self):
        # HTMLParser calls reset() from its constructor (charrefs are converted
        # by default): the state of the text starts here.
        super().reset()
        self.out, self.skip, self.links, self.title = [], 0, [], ""
        self._t = False

    def handle_starttag(self, tag, attrs):
        if tag in self.SKIP:
            self.skip += 1
        elif tag == "a":
            href = dict(attrs).get("href")
            if href:
                self.links.append(href)
        elif re.fullmatch(r"h[1-6]", tag):
            self.out.append("\n\n" + "#" * int(tag[1]) + " ")
        elif tag in self.BLOCK:
            self.out.append("\n\n")
        elif tag == "title":
            self._t = True

    def handle_endtag(self, tag):
        if tag in self.SKIP and self.skip:
            self.skip -= 1
        elif re.fullmatch(r"h[1-6]", tag) or tag in self.BLOCK:
            self.out.append("\n\n")
        elif tag == "title":
            self._t = False

    def handle_data(self, data):
        if self._t:
            self.title += data
        if not self.skip and not self._t:
            self.out.append(re.sub(r"\s+", " ", data))


def extract(data, kind):
    """(text, extractor, title, links) of a document's bytes."""
    if kind == "html":
        p = _Text()
        p.feed(data.decode("utf-8", "replace"))
        return "".join(p.out), "strip-html-1", p.title.strip(), p.links
    if kind == "text":
        return data.decode("utf-8"), "markdown-as-is", "", []
    if kind == "pdf":
        gs = shutil.which("gs")
        if not gs:
            return None, "no-extractor", "", []
        v = subprocess.run([gs, "--version"], capture_output=True, text=True).stdout.strip()
        with tempfile.TemporaryDirectory() as d:
            src, dst = Path(d) / "in.pdf", Path(d) / "out.txt"
            src.write_bytes(data)
            r = subprocess.run([gs, "-q", "-dNOPAUSE", "-dBATCH", "-dSAFER", "-sDEVICE=txtwrite",
                                f"-sOutputFile={dst}", str(src)], capture_output=True, timeout=DOC_SECONDS)
            if r.returncode != 0 or not dst.is_file():
                return None, f"gs-{v}-txtwrite", "", []
            return dst.read_text(encoding="utf-8", errors="replace"), f"gs-{v}-txtwrite", "", []
    return None, "none", "", []


ANCHOR = re.compile(r"§[1-9][0-9]*")


def normal_form(text):
    """The one form of an extracted text: NFC, LF line ends, no trailing
    blanks, at most one empty line in a row, and a numbered anchor line
    `§<n>` before each heading (a line that starts with `#`). Idempotent:
    the anchors of a text already in the form are made again."""
    t = unicodedata.normalize("NFC", text).replace("\r\n", "\n").replace("\r", "\n")
    lines = [l.rstrip() for l in t.split("\n")]
    lines = [l for l in lines if not ANCHOR.fullmatch(l)]
    out, blank, n = [], True, 0
    for l in lines:
        if not l:
            if not blank:
                out.append("")
            blank = True
            continue
        if re.match(r"#{1,6} \S", l):
            n += 1
            if not blank:
                out.append("")
            out.append(f"§{n}")
        out.append(l)
        blank = False
    while out and not out[-1]:
        out.pop()
    return "\n".join(out) + "\n" if out else ""


def license_of(text):
    for word, pat in LICENSES:
        if pat.search(text):
            return word
    return "unknown"


def crawl_links(base, links):
    """The links of a seed page under the seed's path prefix, one level."""
    b = urllib.parse.urlsplit(base)
    prefix = b.path if b.path.endswith("/") else (b.path.rsplit("/", 1)[0] + "/")
    out = []
    for h in links:
        u = normal_url(urllib.parse.urljoin(base, h))
        p = urllib.parse.urlsplit(u)
        if p.scheme in ("http", "https") and p.netloc == b.netloc and (p.path + "/").startswith(prefix) \
                and u != normal_url(base) and u not in out:
            out.append(u)
    return out[:MAX_CRAWL]


def wiki_repository(link):
    """The one cross-site resolution (spec 3.3): a wiki link of a project on
    github.com or on a host of GITLAB to its `.wiki.git`, over HTTPS with no
    user information, no port and a host name, or None."""
    m = WIKI.fullmatch(link.split("#")[0].split("?")[0])
    if not m:
        return None
    p = urllib.parse.urlsplit(link)
    if p.username or p.password or p.port:
        return None
    if m.group("owner"):
        return f"https://github.com/{m.group('owner')}/{m.group('proj')}.wiki.git"
    if m.group("host") not in GITLAB or ".." in m.group("path").split("/"):
        return None
    return f"https://{m.group('host')}/{m.group('path')}.wiki.git"


def forge_base():
    return os.environ.get("CC_CORPUS_FORGE")


def git_neutral(*args, cwd):
    """git with no configuration of the user or the system, no GIT_CONFIG_*
    variable, HTTPS only (file: too for the tests' forge), no redirect, no
    credential, from a directory of its own."""
    env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
    env.update(GIT_CONFIG_GLOBAL="/dev/null", GIT_CONFIG_NOSYSTEM="1", GIT_TERMINAL_PROMPT="0",
               GIT_ASKPASS="/bin/false", SSH_ASKPASS="/bin/false", HOME=cwd)
    proto = ["-c", "protocol.allow=never", "-c", "protocol.https.allow=always"]
    if forge_base():
        proto += ["-c", "protocol.file.allow=always"]
    return subprocess.run(["git", *proto, "-c", "http.followRedirects=false", "-c", "credential.helper=",
                           *args], capture_output=True, cwd=cwd, env=env, stdin=subprocess.DEVNULL, timeout=300)


def clone_url(url):
    """The URL git is given: the repository's, or its stand-in under the
    tests' forge (CC_CORPUS_FORGE, recorded and failed by C-S2)."""
    if not forge_base():
        return url
    p = urllib.parse.urlsplit(url)
    return f"{forge_base().rstrip('/')}/{p.hostname}{p.path}"


def wiki_documents(url, before):
    """[(commit, path, bytes)] of the top-level Markdown files of a wiki
    repository at its last commit before the cut-off; or a reason. A partial
    clone without blobs; only the Markdown blobs of the top level under the
    size bound are read."""
    if not url.endswith(".wiki.git") or wiki_repository_of(url) != url:
        return "repository"
    with tempfile.TemporaryDirectory() as d:
        src = clone_url(url)
        try:
            if git_neutral("ls-remote", src, cwd=d).returncode != 0:
                return "no-resolution"
            if git_neutral("clone", "-q", "--bare", "--filter=blob:none", src, f"{d}/w", cwd=d).returncode != 0:
                return "no-resolution"
            r = git_neutral("rev-list", "-1", f"--before={before.isoformat()}", "HEAD", cwd=f"{d}/w")
            commit = r.stdout.decode().strip()
            if r.returncode != 0 or not re.fullmatch(r"[0-9a-f]{40}", commit):
                return "no-snapshot"
            tree = git_neutral("ls-tree", "-l", commit, cwd=f"{d}/w").stdout.decode().split("\n")
            out, total = [], 0
            for line in tree:
                m = re.fullmatch(r"\d+ blob ([0-9a-f]{40}) +(\d+)\t(.+)", line)
                if not m or not m.group(3).lower().endswith(".md") or "/" in m.group(3):
                    continue
                size = int(m.group(2))
                total += size
                if size > MAX_BYTES or total > BUDGET["bytes"]:
                    continue
                b = git_neutral("cat-file", "blob", m.group(1), cwd=f"{d}/w")
                if b.returncode == 0:
                    out.append((commit, m.group(3), b.stdout))
            return out
        except subprocess.TimeoutExpired:
            return "timeout"


def wiki_repository_of(url):
    """The .wiki.git URL back through wiki_repository: a URL this adapter did
    not make is refused."""
    m = re.fullmatch(r"https://([^/]+)/(.+)\.wiki\.git", url)
    if not m:
        return None
    link = (f"https://github.com/{m.group(2)}/wiki" if m.group(1) == "github.com"
            else f"https://{m.group(1)}/{m.group(2)}/-/wikis/home")
    return wiki_repository(link)


def checked(data, kind):
    """The reason a fetched document is blocked, or None (spec 3.3)."""
    if len(data) > MAX_BYTES:
        return "size"
    if kind is None:
        return "type"
    if kind == "html" and (len(data) < 2048 or any(m in data for m in CHALLENGE)):
        return "challenge"
    return None


class Record:
    """CORPUS.tsv as it is built."""

    def __init__(self, prefix):
        self.p = paths(prefix)
        self.rows, self.n = [], 0

    def add(self, cls, status, locator, data=None, text=None, extractor="-", license_="-", seed="-", title="-"):
        self.n += 1
        rid = f"D{self.n}"
        store = self.p["store"]
        row = {k: "-" for k in HEADER}
        row.update({"id": rid, "class": cls, "status": status, "locator": locator, "seed": seed, "round": "1",
                    "title": re.sub(r"\s+", " ", title or "-")[:120] or "-", "extractor": extractor,
                    "license": license_, "redacted": "0"})
        if data is not None:
            row.update({"retrieved": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
                        "bytes": str(len(data)), "sha256": sha(data)})
            if not locator.startswith("tree:"):
                store.mkdir(parents=True, exist_ok=True)
                # A blocked body is kept only in its first kilobytes.
                kept = data if not status.startswith("blocked") else data[:BLOCKED_KEPT]
                (store / f"{rid}.bytes").write_bytes(kept)
        if text is not None:
            nf = normal_form(text)
            store.mkdir(parents=True, exist_ok=True)
            (store / f"{rid}.txt").write_text(nf, encoding="utf-8")
            row["text-sha256"] = sha(nf.encode())
            row["staged-sha256"] = row["text-sha256"]
        self.rows.append(row)
        return row

    def write(self):
        body = "\t".join(HEADER) + "\n" + "".join("\t".join(r[k] for k in HEADER) + "\n" for r in self.rows)
        self.p["corpus"].write_text(body, encoding="utf-8")
        # Only documents of an open licence, or in the public domain, are
        # committed; the others stay local.
        keep = [f"{r['id']}.{x}" for r in self.rows if r["license"] not in ("open", "public-domain")
                for x in ("bytes", "txt")]
        if self.p["store"].is_dir():
            (self.p["store"] / ".gitignore").write_text("".join(f"/{k}\n" for k in keep))


def document(rec, cls, locator, data, seed):
    """Record one fetched document: blocked, or quarantined until the leak
    filter exists (revision 2 stages nothing)."""
    kind = kind_of(data)
    why = checked(data, kind)
    if not why and kind == "html" and DECLARES_GITLAB.search(data[:65536]):
        # A page that declares GitLab is a forge: with no /-/ in its path it
        # is a project, group or user root (spec 3.2).
        m = LOCATOR.fullmatch(locator)
        url = m.group("aurl") if m and m.group("ts") else ""
        if url and "/-/" not in canonical(url)[2] + "/":
            why = "seed-is-repository"
    if why:
        return rec.add(cls, f"blocked {why}", locator, data, seed=seed)
    text, extractor, title, links = extract(data, kind)
    if text is None:
        return rec.add(cls, f"blocked {extractor}", locator, data, extractor=extractor, seed=seed)
    words = len(text.split())
    if words < MIN_WORDS or len(text.encode()) > MAX_TEXT:
        return rec.add(cls, "blocked size", locator, data, extractor=extractor, seed=seed, title=title)
    row = rec.add(cls, "quarantined unfiltered", locator, data, text, extractor, license_of(text), seed, title)
    row["_links"] = links
    return row


def fetch_archived(rec, budget, cls, url, before, seed):
    """One page of the archive as a row; None when nothing was fetched."""
    if budget.spent():
        rec.add(cls, "blocked budget", f"seed:{url}", seed=seed)
        return None
    ts = snapshot(url, before, budget)
    if ts is None:
        rec.add(cls, "blocked no-snapshot", f"seed:{url}", seed=seed)
        return None
    try:
        served, data = snapshot_bytes(ts, url, before, budget)
    except Blocked as e:
        rec.add(cls, f"blocked {e}", f"seed:{url}", seed=seed)
        return None
    except OSError:
        rec.add(cls, "blocked no-snapshot", f"seed:{url}", seed=seed)
        return None
    return document(rec, cls, f"archive:{served}:{url}", data, seed)


def fetch(api, prefix):
    p = paths(prefix)
    notes = []
    rows = seeds(api, prefix, notes)
    for n in notes:
        sys.stderr.write(f"cc-corpus: {n}\n")
    p["dir"].mkdir(parents=True, exist_ok=True)
    p["seeds"].write_text("\t".join(SEED_HEADER) + "\n" + "".join("\t".join(r) + "\n" for r in rows))
    c, src, scope, name = tree_of(api, prefix)
    age = age_of(api)
    before = cutoff(api, age)
    public = pinned_manifest(api).get("target_public") is True
    if p["store"].is_dir():
        shutil.rmtree(p["store"])
    rec, budget = Record(prefix), Budget()
    # K7: the relevant in-tree documents, by their path in the pristine tree.
    for path, _ in relevant_docs(api, c, src, scope, name):
        document(rec, "K7", f"tree:{path}", Path(path).read_bytes(), "tree").pop("_links", None)
    seen_wiki, fetched = set(), set()
    for i, (cls, url, source) in enumerate(rows, 1):
        seed = f"{source}:{i}"
        why = seed_refusal(url)
        if why:
            rec.add(cls, f"blocked {why}", f"seed:{url}", seed=seed)
            continue
        if not public:
            rec.add(cls, "blocked not-public", f"seed:{url}", seed=seed)
            continue
        if url in fetched:
            continue
        fetched.add(url)
        row = fetch_archived(rec, budget, cls, url, before, seed)
        if row is None:
            continue
        links = row.pop("_links", [])
        wikis = [w for w in (wiki_repository(urllib.parse.urljoin(url, h)) for h in links) if w]
        for u in crawl_links(url, links):
            if seed_refusal(u) or u in fetched:
                continue
            fetched.add(u)
            r2 = fetch_archived(rec, budget, cls, u, before, seed)
            if r2 is not None:
                wikis += [w for w in (wiki_repository(urllib.parse.urljoin(u, h)) for h in r2.pop("_links", []))
                          if w]
        for w in wikis:
            if w in seen_wiki:
                continue
            seen_wiki.add(w)
            if budget.spent():
                rec.add(cls, "blocked budget", f"seed:{w}", seed=seed)
                continue
            docs = wiki_documents(w, before)
            if isinstance(docs, str):
                rec.add(cls, f"blocked {docs}", f"seed:{w}", seed=seed)
                continue
            for commit, path, data in docs:
                document(rec, "K1", f"git:{w}@{commit}:{path}", data, seed).pop("_links", None)
    for r in rec.rows:
        r.pop("_links", None)
    rec.write()
    p["meta"].write_text(json.dumps({"archive": archive_base(), "forge": forge_base(), "age": age,
                                     "cutoff": before.strftime("%Y%m%d%H%M%S"), "pin": api.pin,
                                     "public": public}, indent=1, sort_keys=True) + "\n")
    counts = {}
    for r in rec.rows:
        counts[r["status"].split()[0]] = counts.get(r["status"].split()[0], 0) + 1
    print(f"corpus: {len(rec.rows)} rows ({', '.join(f'{k} {v}' for k, v in sorted(counts.items()))}); "
          f"seeds: {len(rows)}; cut-off {before.strftime('%Y-%m-%d')} ({age} days)")
    return 0


# --- verify and the record of the re-fetch --------------------------------------

def read_corpus(prefix):
    f = paths(prefix)["corpus"]
    if not f.is_file():
        return None, []
    lines = f.read_text(encoding="utf-8").split("\n")
    rows = [dict(zip(HEADER, l.split("\t"))) for l in lines[1:] if l]
    return lines[0], rows


def local_bytes(prefix, row):
    loc = row["locator"]
    if loc.startswith("tree:"):
        p = Path(loc[5:])
    else:
        p = paths(prefix)["store"] / f"{row['id']}.bytes"
    return p.read_bytes() if p.is_file() else None


def refetch(row):
    """The bytes of a locator, fetched again as fetch() would (the archive of
    the environment, no redirect, the neutral git), or None."""
    m = LOCATOR.fullmatch(row["locator"])
    if not m:
        return None
    if m.group("ts"):
        try:
            return http_get(f"{archive_base()}/web/{m.group('ts')}id_/{m.group('aurl')}")
        except (OSError, Blocked):
            return None
    if m.group("commit"):
        if wiki_repository_of(m.group("url")) != m.group("url"):
            return None
        with tempfile.TemporaryDirectory() as d:
            src = clone_url(m.group("url"))
            if git_neutral("clone", "-q", "--bare", "--filter=blob:none", src, f"{d}/w", cwd=d).returncode != 0:
                return None
            r = git_neutral("show", f"{m.group('commit')}:{m.group('path')}", cwd=f"{d}/w")
            return r.stdout if r.returncode == 0 else None
    path = m.group("tree") or m.group("supplied")
    return Path(path).read_bytes() if Path(path).is_file() else None


def verify(api, prefix, again):
    header, rows = read_corpus(prefix)
    if header is None:
        die(f"{paths(prefix)['corpus']}: no corpus (bin/cc-corpus.sh fetch {prefix})", 1)
    bad = []
    for r in rows:
        if r["sha256"] == "-" or r["status"].startswith("blocked"):
            continue
        data = refetch(r) if again else local_bytes(prefix, r)
        if data is None or sha(data) != r["sha256"]:
            bad.append(r["id"])
    manifest = sha(paths(prefix)["corpus"].read_bytes())
    if again:
        f = paths(prefix)["refetch"]
        old = f.read_text() if f.is_file() else ""
        stamp = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
        seams = ",".join(k for k, v in (("archive", os.environ.get("CC_CORPUS_ARCHIVE")),
                                         ("forge", forge_base())) if v) or "-"
        f.write_text(old + f"{manifest}\t{stamp}\t{'ok' if not bad else 'diff ' + ','.join(bad)}\t{seams}\n")
    print(f"verify{' --refetch' if again else ''}: {len(rows)} rows, "
          f"{'all digests match' if not bad else 'differ: ' + ' '.join(bad)}")
    return 1 if bad else 0


# --- rules C-S0 to C-S2 -----------------------------------------------------------

def held(r):
    return r["status"] == "staged" or r["status"].startswith("quarantined")


def lint(api, prefix):
    """The FAIL lines of C-S0 to C-S2 (spec 3.5) for PREFIX-intent/CORPUS.tsv.
    The cut-off is computed here, from the skill pin and the pinned age, not
    read from a file the campaign writes."""
    out = []
    header, rows = read_corpus(prefix)
    if header is None:
        return [f"FAIL C-S0 corpus: no {paths(prefix)['corpus']} (bin/cc-corpus.sh fetch {prefix})"]
    if header != "\t".join(HEADER):
        out.append("FAIL C-S0 corpus: the header is not the one of the record")
    ids = [r.get("id", "") for r in rows]
    for r in rows:
        rid = r.get("id", "")
        if len(r) != len(HEADER) or not re.fullmatch(r"D[1-9][0-9]*", rid) or ids.count(rid) != 1:
            out.append(f"FAIL C-S0 {rid or '?'}: not a row of the record (cells, id)")
            continue
        if not STATUS.fullmatch(r["status"]) or r["class"] not in CLASSES:
            out.append(f"FAIL C-S0 {rid}: status or class {r['status']!r} {r['class']!r}")
        if held(r) and not LOCATOR.fullmatch(r["locator"]):
            out.append(f"FAIL C-S0 {rid}: no immutable locator ({r['locator']})")
    try:
        meta = json.loads(paths(prefix)["meta"].read_text())
    except (OSError, ValueError):
        meta = {}
    rows = [r for r in rows if len(r) == len(HEADER)]
    # C-S1: each held row against its bytes and text, and the re-fetch.
    for r in rows:
        if r["sha256"] == "-" or not held(r):
            continue
        data = local_bytes(prefix, r)
        if data is None or sha(data) != r["sha256"]:
            out.append(f"FAIL C-S1 {r['id']}: sha256 mismatch")
            continue
        t = paths(prefix)["store"] / f"{r['id']}.txt"
        if r["text-sha256"] != "-" and (not t.is_file() or sha(t.read_bytes()) != r["text-sha256"]):
            out.append(f"FAIL C-S1 {r['id']}: sha256 mismatch (text)")
    manifest = sha(paths(prefix)["corpus"].read_bytes())
    f = paths(prefix)["refetch"]
    rec = [l.split("\t") for l in (f.read_text().split("\n") if f.is_file() else []) if l]
    mine = [x for x in rec if x[0] == manifest]
    if not mine:
        out.append(f"FAIL C-S1 corpus: not re-fetched (bin/cc-corpus.sh verify {prefix} --refetch)")
    elif len(mine[-1]) < 3 or mine[-1][2] != "ok":
        out.append(f"FAIL C-S1 corpus: the re-fetch found a difference ({mine[-1][2:3]})")
    elif len(mine[-1]) < 4 or mine[-1][3] != "-":
        out.append("FAIL C-S1 corpus: re-fetched through a seam of the tests "
                   f"({mine[-1][3] if len(mine[-1]) > 3 else 'unrecorded'})")
    # C-S2: the cut-off from the pin; each locator and each seed.
    cut = cutoff(api).strftime("%Y%m%d%H%M%S")
    if meta.get("pin") != api.pin:
        out.append(f"FAIL C-S2 corpus: fetched for the pin {str(meta.get('pin'))[:12]}, not {api.pin[:12]}")
    if str(meta.get("cutoff", "")) > cut:
        out.append(f"FAIL C-S2 corpus: fetched with the cut-off {meta.get('cutoff')}, after {cut}")
    if meta.get("archive", ARCHIVE) != ARCHIVE and any(r["locator"].startswith("archive:") for r in rows):
        out.append(f"FAIL C-S2 corpus: fetched from {meta.get('archive')}, not the public archive {ARCHIVE}")
    if meta.get("forge") and any(r["locator"].startswith("git:") for r in rows):
        out.append(f"FAIL C-S2 corpus: cloned from {meta.get('forge')}, a stand-in for the forges")
    for r in rows:
        if not held(r):
            continue
        m = LOCATOR.fullmatch(r["locator"])
        if r["locator"].startswith("git:") and (not m or wiki_repository_of(m.group("url")) != m.group("url")):
            out.append(f"FAIL C-S2 {r['id']}: repository")
        if m and m.group("ts"):
            if m.group("ts") > cut:
                out.append(f"FAIL C-S2 {r['id']}: after cut-off")
            why = seed_refusal(m.group("aurl"))
            if why:
                out.append(f"FAIL C-S2 {r['id']}: {'denied path' if why.startswith('denied') else 'repository'}")
    sf = paths(prefix)["seeds"]
    for i, l in enumerate((sf.read_text().split("\n")[1:] if sf.is_file() else []), 1):
        if not l:
            continue
        cells = l.split("\t")
        if len(cells) != 3 or cells[2] not in ("declared", "tree"):
            out.append(f"FAIL C-S2 seed {i}: not a seed row (source {cells[-1]!r})")
            continue
        why = seed_refusal(cells[1])
        docs = [r for r in rows if r["seed"] == f"{cells[2]}:{i}" and held(r)]
        if why and docs:
            out.append(f"FAIL C-S2 seed {i}: {why} ({cells[1]}) has documents")
    return out


def main(api, argv):
    """`bin/cc-lint.sh --corpus PREFIX` and the commands of bin/cc-corpus.sh."""
    if argv[:1] == ["--corpus"]:
        if len(argv) != 2:
            die("usage: bin/cc-lint.sh --corpus PREFIX")
        fails = lint(api, argv[1])
        for l in fails:
            print(l)
        print(f"corpus: {'FAIL' if fails else 'PASS'} (C-S0 to C-S2, the campaign's own statement; revision 2 "
              "stages nothing)")
        sys.exit(1 if fails else 0)
    if argv[:1] == ["--f3-corpus"]:
        cmd, rest = (argv[1], argv[2:]) if len(argv) > 1 else ("", [])
        if cmd == "seeds" and len(rest) == 1:
            notes = []
            for r in seeds(api, rest[0], notes):
                print("\t".join(r))
            for n in notes:
                sys.stderr.write(f"cc-corpus: {n}\n")
            sys.exit(0)
        if cmd == "fetch" and len(rest) == 1:
            sys.exit(fetch(api, rest[0]))
        if cmd == "verify" and len(rest) in (1, 2) and (len(rest) == 1 or rest[1] == "--refetch"):
            sys.exit(verify(api, rest[0], len(rest) == 2))
        die("usage: bin/cc-corpus.sh seeds|fetch PREFIX | verify PREFIX [--refetch]")
