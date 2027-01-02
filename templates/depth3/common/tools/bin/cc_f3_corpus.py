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
`bin/cc-lint.sh --corpus`. Revision 3 adds the leak filter (`names`,
`filter`), the candidate sentences and the budget (`candidates`), and rules
C-S3, C-S4 and C-S7. Nothing is staged before the screener exists (a later
revision): a fetched text is `quarantined unfiltered`, then, filtered,
`quarantined unscreened` (or `quarantined redacted` past 20%), or `deferred`
past the caps. A PASS of `--corpus` is the campaign's own statement about files
it can write; the evidence of provenance is a `verify --refetch` run outside
the campaign (the plan's F3). It is run as `bin/cc-corpus.sh
seeds|fetch|names|filter|candidates|verify PREFIX`, which goes through the loader of bin/cc-lint.sh,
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
import html
import html.parser
import http.client
import ipaddress
import json
import os
import posixpath
import re
import resource
import shutil
import signal
import subprocess
import sys
import tempfile
import threading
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
# The extractors the fetch writes. The HTML one is the html.parser of the
# Python that runs, whose tokenizer changes between minor versions: the
# version is part of its name.
HTML_EXTRACTOR = f"strip-html-1-py{sys.version_info[0]}.{sys.version_info[1]}"
EXTRACTOR = re.compile(r"strip-html-1-py[0-9]+\.[0-9]+|markdown-as-is|gs-[0-9][0-9.]*-txtwrite")
HEX64 = re.compile(r"[0-9a-f]{64}")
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
                       r"|raw\.githubusercontent\.com|raw\.github\.com|api\.github\.com|cs\.github\.com|sourcegraph\.com"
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
MAX_WIKI_PAGES = 200
# The bound of a wiki's top-level listing (`ls-tree -z`): thousands of pages.
LISTING_BYTES = 4 * 1024 * 1024
# The size limit of a file git writes: a packfile of one page of the bound.
FSIZE_SLACK = 1024 * 1024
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
    host = unicodedata.normalize("NFKC", urllib.parse.unquote(p.hostname or "")).rstrip(".")
    try:
        host = host.encode("idna").decode("ascii").lower() if host else host
    except UnicodeError:
        host = "invalid-host"
    if host.startswith("www."):
        host = host[4:]
    path = urllib.parse.unquote(p.path)
    path = posixpath.normpath("/" + path) if path else ""
    path = "" if path == "/" else "/" + path.lstrip("/")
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
    if p.username or p.password or p.port or address_host(host) or not host or host == "invalid-host":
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
        # A declared URL that ends with `/` is a directory: its crawl stays
        # under it (normal_url removes the slash; it is put back).
        if source == "declared" and url.rstrip().endswith("/") and urllib.parse.urlsplit(u).path:
            u += "/"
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

def pinned_age(api):
    """The pinned manifest's corpus_age (default 14), refused under 14."""
    base = pinned_manifest(api).get("corpus_age", DEFAULT_AGE)
    if not isinstance(base, int) or isinstance(base, bool) or base < DEFAULT_AGE:
        die(f"corpus_age of the pinned manifest is {base!r}, not a number of days of at least {DEFAULT_AGE}")
    return base


def age_of(api):
    """The age of the corpus in days: the pinned manifest's corpus_age
    (default 14), which CC_CORPUS_AGE may raise and never lower."""
    base = pinned_age(api)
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
    target as `redirect <url>`. A URL that http.client refuses (a control
    character in it) raises Blocked as `malformed-link`, never ends the
    fetch."""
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
    except (http.client.InvalidURL, ValueError):
        # A URL http.client refuses (InvalidURL is not a ValueError), and any
        # URL the request cannot be built from.
        raise Blocked("malformed-link") from None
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
        return "".join(p.out), HTML_EXTRACTOR, p.title.strip(), p.links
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
ABBREVIATION = re.compile(r"(?<![\w.])(e\.g|i\.e|etc|cf|vs|viz|al|approx|no|fig|sec|ch|vol|v\d+)\.$", re.I)
LIST_ITEM = re.compile(r"\s*([-*+]|[0-9]+[.)])\s+")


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
    _, bhost, bpath, _ = canonical(base)
    last = bpath.rsplit("/", 1)[-1]
    # A seed whose last segment has no extension is a directory: normal_url
    # has removed its trailing slash (review 1 of #163, finding 4).
    prefix = (bpath if base.endswith("/") or (last and "." not in last) else bpath.rsplit("/", 1)[0]).rstrip("/") + "/"
    out = []
    for h in links:
        u = normal_url(urllib.parse.urljoin(base, h))
        p = urllib.parse.urlsplit(u)
        _, host, path, _ = canonical(u)
        if p.scheme in ("http", "https") and p.netloc == b.netloc and host == bhost \
                and (path + "/").startswith(prefix) and u != normal_url(base) and u not in out:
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


def git_env(cwd, lazy=True):
    """The environment of the corpus's git: nothing of the user's, the
    system's or an enclosing repository's configuration (the discovery of a
    repository stops at the parent of cwd), no GIT_* variable inherited."""
    env = {k: v for k, v in os.environ.items() if not k.startswith("GIT_")}
    env.update(GIT_CONFIG_GLOBAL="/dev/null", GIT_CONFIG_NOSYSTEM="1", GIT_TERMINAL_PROMPT="0",
               GIT_ASKPASS="/bin/false", SSH_ASKPASS="/bin/false", HOME=cwd,
               GIT_CEILING_DIRECTORIES=os.path.dirname(os.path.abspath(cwd)), LC_ALL="C", LANG="C")
    if not lazy:
        env["GIT_NO_LAZY_FETCH"] = "1"
    return env


def git_options():
    proto = ["-c", "protocol.allow=never", "-c", "protocol.https.allow=always"]
    if forge_base():
        proto += ["-c", "protocol.file.allow=always"]
    return proto + ["-c", "http.followRedirects=false", "-c", "credential.helper="]


def git_limits():
    """In the child: no file it writes may pass the size bound by much (a
    packfile of one page included), and it leads its own process group."""
    resource.setrlimit(resource.RLIMIT_FSIZE, (MAX_BYTES + FSIZE_SLACK, MAX_BYTES + FSIZE_SLACK))


def git_run(args, cwd, lazy=True, seconds=300):
    """git in its own process group, with the size limit, killed with its
    whole group at the deadline. (returncode, stdout, stderr); returncode
    None at the deadline."""
    p = subprocess.Popen(["git", *git_options(), *args], stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                         stdin=subprocess.DEVNULL, cwd=cwd, env=git_env(cwd, lazy), start_new_session=True,
                         preexec_fn=git_limits)
    try:
        out, err = p.communicate(timeout=seconds)
        return p.returncode, out, err
    except subprocess.TimeoutExpired:
        try:
            os.killpg(p.pid, signal.SIGKILL)
        except OSError:
            # The group ended between the deadline and the kill.
            pass
        p.communicate()
        return None, b"", b"timeout"


class GitResult:
    def __init__(self, rc, out, err):
        self.returncode, self.stdout, self.stderr = (rc if rc is not None else -9), out, err


def git_neutral(*args, cwd, lazy=True):
    """git with no configuration of the user, the system or an enclosing
    repository, no GIT_CONFIG_* variable, HTTPS only (file: too for the
    tests' forge), no redirect, no credential, from a directory of its own,
    in C messages; with lazy=False a partial clone fetches nothing it lacks.
    Each call is bounded in time (its whole process group) and in the size
    of a file it writes."""
    return GitResult(*git_run(list(args), cwd, lazy))


def dir_bytes(d):
    total = 0
    for root, _, files in os.walk(d):
        for f in files:
            try:
                total += os.lstat(os.path.join(root, f)).st_size
            except OSError:
                pass
    return total


# The bytes read from the pipe of the last blob (for the tests: what is
# read, not what is kept).
def clean_cell(text):
    """text with every control character replaced by `?`: a cell of the record."""
    return "".join("?" if unicodedata.category(ch) == "Cc" else ch for ch in text)


def kill_group(p):
    try:
        os.killpg(p.pid, signal.SIGKILL)
    except OSError:
        # The group ended between the decision and the kill.
        pass


def git_stream(args, cwd, limit, seconds, lazy=True):
    """(complete, bytes, read) of git's standard output, read in chunks and
    never more than limit + 1 bytes (read is how many were read): at the
    bound, or at the deadline (a timer kills the group, so a blocked read
    returns), the whole process group is killed. complete is True when git
    ended on its own with status 0. The size limit and the process group are
    those of git_run."""
    p = subprocess.Popen(["git", *git_options(), *args], stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                         stdin=subprocess.DEVNULL, cwd=cwd, env=git_env(cwd, lazy), start_new_session=True,
                         preexec_fn=git_limits)
    timer = threading.Timer(seconds, kill_group, (p,))
    timer.start()
    chunks, n, stopped = [], 0, False
    try:
        while n <= limit:
            b = p.stdout.read(min(65536, limit + 1 - n))
            if not b:
                break
            chunks.append(b)
            n += len(b)
        stopped = n > limit
        if stopped:
            kill_group(p)
    finally:
        # The timer's thread is done before the child is reaped: its pid is
        # not free while a kill may still be sent to it.
        timer.cancel()
        timer.join()
        p.stdout.close()
        p.wait()
    return (not stopped and p.returncode == 0), b"".join(chunks), n


def git_blob(sha1, cwd, budget=None):
    """(bytes or None, why): the bytes of one blob, at most MAX_BYTES + 1; or
    None with "fetch" when git did not end well (a failed or stopped fetch,
    a deadline), never a partial page. The fetch of a missing blob runs under
    the size limit on the files git writes, and the page is read from the
    pipe in chunks that stop at the bound: a page of any size costs at most
    the bound in memory. What the fetch adds to the clone counts in the
    budget."""
    before = dir_bytes(cwd)
    complete, out, _ = git_stream(["cat-file", "blob", sha1], cwd, MAX_BYTES, DOC_SECONDS)
    if budget is not None:
        budget.bytes += max(0, dir_bytes(cwd) - before)
    if len(out) > MAX_BYTES:
        return out, None
    if not complete:
        return None, "fetch"
    return out, None


def clone_url(url):
    """The URL git is given: the repository's, or its stand-in under the
    tests' forge (CC_CORPUS_FORGE, recorded and failed by C-S2)."""
    if not forge_base():
        return url
    p = urllib.parse.urlsplit(url)
    return f"{forge_base().rstrip('/')}/{p.hostname}{p.path}"


def clone_watched(args, cwd, watch):
    """git_neutral of a clone, with the largest size the clone directory
    reached while it ran: a clone the size limit stops is removed by git,
    and what arrived still counts."""
    peak, done = [0], threading.Event()

    def poll():
        while not done.wait(0.1):
            peak[0] = max(peak[0], dir_bytes(watch))
    t = threading.Thread(target=poll, daemon=True)
    t.start()
    try:
        r = git_neutral(*args, cwd=cwd)
    finally:
        done.set()
        t.join()
    return r, max(peak[0], dir_bytes(watch))


def wiki_documents(url, before, budget=None):
    """[(commit, path, bytes or None, why)] of the top-level Markdown files of
    a wiki repository at its last commit before the cut-off; or a reason.
    A partial clone without blobs (a server that ignores the filter is
    refused; what a clone brought counts in the budget, also when it is
    refused); the top level is listed without its sizes, without a lazy
    fetch and through a pipe bounded by LISTING_BYTES (a larger top level is
    refused as "size"); at most MAX_WIKI_PAGES names; each blob read through
    a pipe that stops at the size bound (git_blob). A page that git does not
    give has why "fetch"; the pages left when the budget ends, "budget"."""
    if not url.endswith(".wiki.git") or wiki_repository_of(url) != url:
        return "repository"
    with tempfile.TemporaryDirectory() as d:
        src = clone_url(url)
        complete, refs, _ = git_stream(["ls-remote", src], d, LISTING_BYTES, DOC_SECONDS)
        if len(refs) > LISTING_BYTES:
            return "size"
        if not complete:
            return "no-resolution"
        c, size = clone_watched(("clone", "-q", "--bare", "--filter=blob:none", src, f"{d}/w"), d, f"{d}/w")
        if budget is not None:
            # A clone the size limit stopped is removed by git; the limit is then
            # the honest count of what may have arrived.
            budget.bytes += max(size, MAX_BYTES + FSIZE_SLACK) if c.returncode != 0 else size
        if c.returncode != 0 or b"filtering not recognized" in c.stderr:
            return "no-resolution"
        r = git_neutral("rev-list", "-1", f"--before={before.isoformat()}", "HEAD", cwd=f"{d}/w", lazy=False)
        commit = r.stdout.decode().strip()
        if r.returncode != 0 or not re.fullmatch(r"[0-9a-f]{40}", commit):
            return "no-snapshot"
        complete, listing, _ = git_stream(["ls-tree", "-z", commit], f"{d}/w", LISTING_BYTES, DOC_SECONDS,
                                          lazy=False)
        if len(listing) > LISTING_BYTES:
            return "size"
        if not complete:
            return "no-resolution"
        names, refused = [], []
        for entry in listing.split(b"\0"):
            m = re.fullmatch(rb"\d+ blob ([0-9a-f]{40})\t([^/]+)", entry, re.S)
            if m:
                name = m.group(2).decode("utf-8", "replace")
                if not name.lower().endswith(".md"):
                    continue
                if any(unicodedata.category(ch) == "Cc" for ch in name):
                    # A control character in a page's name (a tab, a line end)
                    # would write cells and rows into the record: the page is
                    # refused, and its name is recorded with them replaced.
                    refused.append((commit, clean_cell(name), None, "name"))
                else:
                    names.append((name, m.group(1).decode()))
        out = []
        for name, blob in sorted(names)[:MAX_WIKI_PAGES]:
            if budget is not None and budget.spent():
                out.append((commit, name, None, "budget"))
                continue
            data, why = git_blob(blob, f"{d}/w", budget)
            out.append((commit, name, data, why))
        return refused[:MAX_WIKI_PAGES] + out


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
        if status.startswith("blocked"):
            # A blocked row records what was refused, which a fetched page
            # chose: its cells are cleaned, never the end of the fetch.
            locator, seed = clean_cell(locator), clean_cell(seed)
        for cell in (cls, status, locator, extractor, license_, seed):
            if any(unicodedata.category(ch) == "Cc" for ch in str(cell)):
                raise ValueError(f"a cell of the record holds a control character: {cell!r}")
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
        write_corpus(str(self.p["dir"])[:-len("-intent")], self.rows)
        # Only documents of an open licence, or in the public domain, are
        # committed; the others stay local.
        write_gitignore(str(self.p["dir"])[:-len("-intent")], self.rows)


def write_gitignore(prefix, rows):
    """Only documents of an open licence, or in the public domain, are
    committed (spec 3.2): the bytes, the text and the staged text of the
    others stay local."""
    store = paths(prefix)["store"]
    keep = [f"{r['id']}.{x}" for r in rows if r["license"] not in ("open", "public-domain")
            for x in ("bytes", "txt", "staged.txt")]
    if store.is_dir():
        (store / ".gitignore").write_text("".join(f"/{k}\n" for k in keep))


def bytes_refusal(locator, data, kind):
    """Why the fetch blocks these bytes at this locator, or None: checked(),
    and an archived page that declares GitLab at a root. The fetch decides it
    and the lint and the approval decide it again."""
    why = checked(data, kind)
    if not why and kind == "html" and DECLARES_GITLAB.search(data[:65536]):
        # A page that declares GitLab is a forge: with no /-/ in its path it
        # is a project, group or user root (spec 3.2).
        m = LOCATOR.fullmatch(locator)
        url = m.group("aurl") if m and m.group("ts") else ""
        if url and "/-/" not in canonical(url)[2] + "/":
            why = "seed-is-repository"
    return why


def text_refusal(text):
    """`size` when an extracted text is under MIN_WORDS words or over
    MAX_TEXT bytes, else None."""
    return "size" if len(text.split()) < MIN_WORDS or len(text.encode()) > MAX_TEXT else None


def document(rec, cls, locator, data, seed):
    """Record one fetched document: blocked, or quarantined until the leak
    filter exists (revision 2 stages nothing)."""
    kind = kind_of(data)
    why = bytes_refusal(locator, data, kind)
    if why:
        return rec.add(cls, f"blocked {why}", locator, data, seed=seed)
    text, extractor, title, links = extract(data, kind)
    if text is None:
        return rec.add(cls, f"blocked {extractor}", locator, data, extractor=extractor, seed=seed)
    if text_refusal(text):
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


def usable_links(rec, cls, base, links, seed):
    """The links of a fetched page that resolve against it; a malformed one
    (`http://[server]/x`) is a row, not the end of the fetch."""
    out = []
    for h in links:
        try:
            u = urllib.parse.urljoin(base, h)
            urllib.parse.urlsplit(u).port
            canonical(u)
            if any(unicodedata.category(ch) == "Cc" for ch in u):
                raise ValueError("a control character")
        except ValueError:
            rec.add(cls, "blocked malformed-link", "link:" + re.sub(r"[\t\n\r]", " ", h)[:200], seed=seed)
            continue
        out.append(h)
    return out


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
        links = usable_links(rec, cls, url, row.pop("_links", []), seed)
        wikis = [w for w in (wiki_repository(urllib.parse.urljoin(url, h)) for h in links) if w]
        for u in crawl_links(url, links):
            if seed_refusal(u) or u in fetched:
                continue
            fetched.add(u)
            r2 = fetch_archived(rec, budget, cls, u, before, seed)
            if r2 is not None:
                wikis += [w for w in (wiki_repository(urllib.parse.urljoin(u, h))
                                      for h in usable_links(rec, cls, u, r2.pop("_links", []), seed)) if w]
        for w in wikis:
            if w in seen_wiki:
                continue
            seen_wiki.add(w)
            if budget.spent():
                rec.add(cls, "blocked budget", f"seed:{w}", seed=seed)
                continue
            docs = wiki_documents(w, before, budget)
            if isinstance(docs, str):
                rec.add(cls, f"blocked {docs}", f"seed:{w}", seed=seed)
                continue
            for commit, path, data, why in docs:
                loc = f"git:{w}@{commit}:{path}"
                if why:
                    rec.add("K1", f"blocked {why}", loc, seed=seed)
                else:
                    document(rec, "K1", loc, data, seed).pop("_links", None)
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

def manifest_digest(rows):
    """What a re-fetch is a re-fetch of: the ids, locators and digests of the
    rows, and nothing the filter or the budget write later."""
    return sha("".join(f"{r.get('id')}\t{r.get('locator')}\t{r.get('sha256')}\t"
                       f"{'blocked' if str(r.get('status', '')).startswith('blocked') else 'held'}\n"
                       for r in rows).encode())


def write_corpus(prefix, rows):
    for r in rows:
        for k in HEADER:
            if any(ch in str(r[k]) for ch in "\t\n\r"):
                raise ValueError(f"{r.get('id')}: the cell {k} holds a tab or a line end")
    body = "\t".join(HEADER) + "\n" + "".join("\t".join(r[k] for k in HEADER) + "\n" for r in rows)
    paths(prefix)["corpus"].write_text(body, encoding="utf-8")


def reextract_problem(r, data, recorded):
    """Why the recorded text of a row is not the one its bytes give, or None.
    HTML and plain text are extracted again exactly; a PDF only with the same
    Ghostscript version as recorded, and otherwise the text cannot be
    checked, which is a failure."""
    kind = kind_of(data)
    # The refusals of the fetch, decided again: a blocked row whose bytes were
    # kept is not made a kept row by rewriting its cells.
    why = bytes_refusal(r.get("locator", ""), data, kind)
    if why:
        return f"the fetch refuses these bytes (blocked {why})"
    if kind == "pdf":
        gs = shutil.which("gs")
        v = subprocess.run([gs, "--version"], capture_output=True, text=True).stdout.strip() if gs else None
        if r["extractor"] != f"gs-{v}-txtwrite":
            return f"the text cannot be made again (extractor {r['extractor']}, gs here {v or 'absent'})"
    if kind == "html" and r["extractor"].startswith("strip-html-1-py") and r["extractor"] != HTML_EXTRACTOR:
        # Another minor version of Python parses HTML in another way: the
        # text is not checked by a parser that may differ, it fails.
        return (f"the text cannot be made again (extractor {r['extractor']}, Python here "
                f"{sys.version_info[0]}.{sys.version_info[1]})")
    text, extractor, _, _ = extract(data, kind)
    if text is None or extractor != r["extractor"]:
        return f"the bytes do not give a text with the extractor {r['extractor']}"
    if text_refusal(text):
        return (f"the fetch refuses this text (blocked size: {len(text.split())} words, "
                f"{len(text.encode())} bytes)")
    if normal_form(text) != recorded:
        return "the recorded text is not the one its bytes give"
    if license_of(text) != r["license"]:
        # The licence decides what is committed: it is made again too.
        return f"the licence {r['license']} is not the one its text gives ({license_of(text)})"
    return None


def read_corpus(prefix):
    f = paths(prefix)["corpus"]
    if not f.is_file():
        return None, []
    lines = f.read_text(encoding="utf-8").split("\n")
    rows = []
    for l in lines[1:]:
        if l:
            cells = l.split("\t")
            row = dict(zip(HEADER, cells))
            if len(cells) != len(HEADER):
                # C-S0 fails it: a line of more or fewer cells than the header.
                row["_cells"] = str(len(cells))
            rows.append(row)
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


def baseline_documents(api, prefix):
    """The paths of the admissible in-tree documents of the baseline: the
    documents compute_sources gives under the source directory, each present
    in the baseline with its content unchanged."""
    c = api.Campaign(prefix)
    src = c.toe().get("source_dir")
    if not isinstance(src, str):
        return set()
    return {p for _, p in api.compute_sources(c) if os.path.normpath(p).startswith(os.path.normpath(src) + os.sep)}


def verify(api, prefix, again):
    header, rows = read_corpus(prefix)
    if header is None:
        die(f"{paths(prefix)['corpus']}: no corpus (bin/cc-corpus.sh fetch {prefix})", 1)
    bad = []
    tree_docs = baseline_documents(api, prefix)
    for r in rows:
        if r["status"].startswith("blocked") or (r["sha256"] == "-" and not kept(r)):
            continue
        if r["locator"].startswith("tree:") and r["locator"][5:] not in tree_docs:
            # A tree row that names a file the baseline does not hold is not
            # re-fetched: no third party could fetch it again.
            bad.append(r["id"])
            continue
        data = refetch(r) if again else local_bytes(prefix, r)
        if data is None or sha(data) != r["sha256"]:
            bad.append(r["id"])
    manifest = manifest_digest(rows)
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


def kept(r):
    """A row a later rule reads: held, or deferred (a deferred row is held
    again when the budget changes)."""
    return held(r) or r["status"] == "deferred"


def kept_form_problem(prefix, r):
    """What a kept row lacks, or None. Every kept row has the digests of its
    bytes, its text and its staged text, its size, an extractor the fetch
    writes and its files: the rules after C-S0 have no row to skip."""
    for k in ("sha256", "text-sha256", "staged-sha256"):
        if not HEX64.fullmatch(r[k]):
            return f"no {k} ({r[k]})"
    if not re.fullmatch(r"[0-9]+", r["bytes"]) or not re.fullmatch(r"[0-9]+", r["redacted"]):
        return f"bytes or redacted not a number ({r['bytes']}, {r['redacted']})"
    if not EXTRACTOR.fullmatch(r["extractor"]):
        return f"not an extractor of the fetch ({r['extractor']})"
    if r["license"] not in [w for w, _ in LICENSES] + ["unknown"]:
        return f"not a licence of the fetch ({r['license']})"
    store = paths(prefix)["store"]
    need = [store / f"{r['id']}.txt"]
    if not r["locator"].startswith("tree:"):
        need.append(store / f"{r['id']}.bytes")
    if r["status"] != "quarantined unfiltered":
        need.append(store / f"{r['id']}.staged.txt")
    missing = [p.name for p in need if not p.is_file()]
    if missing:
        return f"a file is missing ({', '.join(missing)})"
    return None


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
        if "_cells" in r or len(r) != len(HEADER):
            out.append(f"FAIL C-S0 {rid or '?'}: a line of {r.get('_cells', len(r))} cells, not {len(HEADER)}")
            continue
        if not re.fullmatch(r"D[1-9][0-9]*", rid) or ids.count(rid) != 1:
            out.append(f"FAIL C-S0 {rid or '?'}: not a row of the record (cells, id)")
            continue
        if not STATUS.fullmatch(r["status"]) or r["class"] not in CLASSES:
            out.append(f"FAIL C-S0 {rid}: status or class {r['status']!r} {r['class']!r}")
        if kept(r) and not LOCATOR.fullmatch(r["locator"]):
            out.append(f"FAIL C-S0 {rid}: no immutable locator ({r['locator']})")
        if kept(r):
            why = kept_form_problem(prefix, r)
            if why:
                out.append(f"FAIL C-S0 {rid}: {why}")
    try:
        meta = json.loads(paths(prefix)["meta"].read_text())
    except (OSError, ValueError):
        meta = {}
    rows = [r for r in rows if "_cells" not in r and len(r) == len(HEADER)]
    # C-S1: each kept row (held or deferred) against its bytes and text, and
    # the re-fetch. C-S0 has failed a kept row without its digests or files.
    for r in rows:
        if not kept(r):
            continue
        data = local_bytes(prefix, r)
        if data is None or sha(data) != r["sha256"] or str(len(data)) != r["bytes"]:
            out.append(f"FAIL C-S1 {r['id']}: sha256 mismatch")
            continue
        t = paths(prefix)["store"] / f"{r['id']}.txt"
        if not t.is_file() or sha(t.read_bytes()) != r["text-sha256"]:
            out.append(f"FAIL C-S1 {r['id']}: sha256 mismatch (text)")
            continue
        # The recorded text is made again from the recorded bytes, with the
        # recorded extractor: a text written by hand, digest and all, fails.
        why = reextract_problem(r, data, t.read_text(encoding="utf-8"))
        if why:
            out.append(f"FAIL C-S1 {r['id']}: {why}")
    manifest = manifest_digest(rows)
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
    # C-S1: the approval of this record, made outside the campaign.
    out += approval_lint(api, prefix, rows)
    # C-S5: no document is staged before the corpus screener exists.
    for r in rows:
        if r["status"] == "staged":
            out.append(f"FAIL C-S5 {r['id']}: not screened (no corpus screener in this revision: nothing is staged)")
    # R-WIKI-DATE: the cut-off of a wiki rests on its commit dates.
    for r in rows:
        if kept(r) and r["locator"].startswith("git:"):
            out.append(f"INFO R-WIKI-DATE {r['id']}: the cut-off of a wiki rests on commit dates, which its "
                       "authors set")
    # C-S2: a tree document is one the pristine tree gives: an admissible
    # document of the baseline, unchanged, under the source directory.
    tree_docs = baseline_documents(api, prefix)
    for r in rows:
        if kept(r) and r["locator"].startswith("tree:") and r["locator"][5:] not in tree_docs:
            out.append(f"FAIL C-S2 {r['id']}: tree document {r['locator'][5:]} is not one of the baseline")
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
        if not kept(r):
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
        docs = [r for r in rows if r["seed"] == f"{cells[2]}:{i}" and kept(r)]
        if why and docs:
            out.append(f"FAIL C-S2 seed {i}: {why} ({cells[1]}) has documents")
    out += lint_filtered(api, prefix, rows)
    return out + corpus_six(api, prefix, rows)


# --- the leak filter, the candidates (revision 3) -------------------------------

CODE_SHAPE = re.compile(r"#\s*include\b|^\s*(\+\+\+|---|@@) |(^|\s)(\+\+\+|---) [ab]/|->|\bstruct \w+ \*", re.M)
ROFF_FONT = re.compile(r"\\f(\[[^\]]*\]|\(..|[A-Z1-9])")
# A percent-encoding that gives a printable ASCII character; other bytes stay
# as written (a `%aa` before `aa_profile` is not a byte of UTF-8).
PERCENT = re.compile(r"%(2[0-9A-Fa-f]|[3-6][0-9A-Fa-f]|7[0-9A-Ea-e])")
# The shape of a tag, removed in the fold without tags: not a `<` of a comparison.
TAG = re.compile(r"</?[A-Za-z][^<>\n]*>")
# Code points that render as nothing beyond category Cf: Unicode's
# Default_Ignorable_Code_Point outside Cf, and the braille blank.
IGNORABLE = set(range(0xFE00, 0xFE10)) | set(range(0xE0100, 0xE01F0)) | set(range(0x180B, 0x1810)) | {
    0x034F, 0x115F, 0x1160, 0x17B4, 0x17B5, 0x3164, 0xFFA0, 0x2800}
CANDIDATE = re.compile(r"\b(must|shall|never|always|only|cannot|may not|unless|at most|at least)\b"
                       r"|\b(den(y|i)|refus|reject|permit|allow|requir|restrict|confin|enforc|mediat|guarant"
                       r"|ensur|prevent|privileg|fail)\w*", re.I)
DEFAULTS = {"corpus_min": 100, "corpus_candidates": 800, "corpus_words": 150000}


def names_path(prefix):
    return Path(f"{prefix}-cc7/repro/names.txt")


def read_names(prefix):
    f = names_path(prefix)
    if not f.is_file():
        return None
    return sorted({l.strip() for l in f.read_text(encoding="utf-8", errors="replace").split("\n") if l.strip()})


def make_names(api, prefix):
    """PREFIX-cc7/repro/names.txt (spec 3.4): the functions, types, fields,
    macros and enumerators Universal Ctags lists in the scope, and the base
    names of its files, as functions.txt is made."""
    text, n, root = names_text(api, prefix)
    names_path(prefix).parent.mkdir(parents=True, exist_ok=True)
    names_path(prefix).write_text(text, encoding="utf-8")
    print(f"names: {n} names of {root} (scope only)")
    return 0


def universal_ctags():
    """The first ctags along PATH that is Universal Ctags (a BSD ctags, as in
    macOS's /usr/bin, is passed over), or None."""
    for d in os.environ.get("PATH", "").split(os.pathsep):
        c = os.path.join(d, "ctags")
        if d and os.path.isfile(c) and os.access(c, os.X_OK):
            v = subprocess.run([c, "--version"], capture_output=True, text=True)
            if "Universal Ctags" in v.stdout:
                return c
    return None


def names_text(api, prefix):
    """(the text of names.txt, its count, the scope's root), made with the
    ctags of PATH; every problem ends the run."""
    c, src, scope, name = tree_of(api, prefix)
    ctags = universal_ctags()
    if ctags is None:
        die("names: Universal Ctags is not installed (ctags --version names it); the filter needs the list", 1)
    root = os.path.join(src, scope)
    # --options=NONE: no .ctags.d of the project or of the user shapes the list.
    r = subprocess.run([ctags, "--options=NONE", "-x", "--languages=C", "--map-C=+.h",
                        "--kinds-C=+defgmpstuvx", "-R", root], capture_output=True, text=True)
    if r.returncode != 0:
        die(f"names: ctags exited {r.returncode}: {r.stderr.strip()[:200]}", 1)
    tags = {l.split()[0] for l in r.stdout.split("\n") if l.split()}
    out = set(tags)
    c_files = 0
    for dirpath, _, files in os.walk(root):
        for f in files:
            out.add(f)
            out.add(os.path.splitext(f)[0])
            c_files += f.endswith((".c", ".h"))
    if c_files and not tags:
        die(f"names: {c_files} C files under {root} and no tag from ctags: the list would hold file names only", 1)
    if not out:
        die(f"names: no name found under {root}", 1)
    return "".join(f"{x}\n" for x in sorted(out)), len(out), root


def fold(text, tags=True):
    """The copy of a text the names are matched on: the ways Markdown, roff and
    HTML write an identifier, undone. The text and its digests stay as they
    are. With tags=True inline tags are removed too (`aa_<b>change</b>_hat`);
    name_in() searches both copies, because a name can also stand between
    `<` and `>` (`tool <aa_profile>`, an autolink). Look-alikes of another
    script (a Cyrillic `а`) are not folded: they are for the screener."""
    t = html.unescape(text)
    t = PERCENT.sub(lambda m: chr(int(m.group(1), 16)), t)
    t = unicodedata.normalize("NFKC", t)
    t = "".join(ch for ch in t if unicodedata.category(ch) not in ("Cf", "Mn", "Me") and ord(ch) not in IGNORABLE)
    t = ROFF_FONT.sub("", t)
    # A Markdown link: its text in its place (so `[aa_change](u)_hat` and
    # `[kmalloc](u)(9)` join), its URL after the text.
    urls = []
    t = re.sub(r"\[([^\]\n]*)\]\(([^)\s]*)\)", lambda m: (urls.append(m.group(2)), m.group(1))[1], t)
    if urls:
        t = t + " " + " ".join(urls)
    if tags:
        t = TAG.sub("", t)
    t = re.sub(r"\\([!-/:-@\[-`{-~])", r"\1", t)
    return t.replace("*", "").replace("`", "")


def name_patterns(names):
    """(a regex of the names with an underscore and a letter or a digit, as
    words or as the start of a longer word, with any underscores before
    them; a regex of any name followed by `(`, with Markdown's underscores
    of emphasis around it allowed), or None for an empty list. A name of
    underscores alone (the macro `_`) is only in the second: as a word it
    would be every underscore of Markdown's emphasis."""
    # The names are folded as the text is (a name stored decomposed, full-width
    # or with a combining mark is matched in its folded text).
    names = sorted({fold(n, tags=False) for n in names if fold(n, tags=False)})
    under = sorted((n for n in names if "_" in n and re.search(r"[^\W_]", n)), key=len, reverse=True)
    allnames = sorted(names, key=len, reverse=True)
    u = re.compile(r"(?<![^\W_])_*(" + "|".join(map(re.escape, under)) + r")", re.I) if under else None
    call = re.compile(r"(?<!\w)_*(" + "|".join(map(re.escape, allnames)) + r")_*\s*\(") if allnames \
        else None
    return u, call


def name_hit(text, pats):
    """"name", "call" or None, searched on both folds of text."""
    u, call = pats
    for t in (fold(text), fold(text, tags=False)):
        if u and u.search(t):
            return "name"
        if call and call.search(t):
            return "call"
    return None


def name_in(text, pats):
    """Whether a listed name is in text, in any spelling the folds undo."""
    return name_hit(text, pats) is not None


def locator_words(locator):
    """What of a locator names something: for an archived URL its path and
    its query, for a wiki page its whole path in the repository, for a tree
    document its path; each once percent-decoded (fold() does it)."""
    m = LOCATOR.fullmatch(locator)
    if m and m.group("ts"):
        p = urllib.parse.urlsplit(m.group("aurl"))
        return f"{p.path} {p.query}"
    if m and m.group("commit"):
        return m.group("path")
    # A document of the tree is not read: a file of the scope is in names.txt
    # by construction, so its own path would always match.
    return locator


def leaks(paragraph, pats):
    """Why a paragraph is redacted (spec 3.4), or None."""
    hit = name_hit(paragraph, pats)
    if hit:
        return hit
    # The code shapes on the text as written (the fold removes `*`) and folded.
    if CODE_SHAPE.search(paragraph) or CODE_SHAPE.search(fold(paragraph)):
        return "shape"
    words = len(paragraph.split())
    marks = paragraph.count("{") + paragraph.count("}") + paragraph.count(";")
    if words and marks * 100 > 15 * words:
        return "shape"
    return None


def filter_text(text, pats):
    """(staged text, words redacted, words) of a text in the normal form: each
    paragraph that leaks is replaced by `[redacted: <n> words]`."""
    out, red, total = [], 0, 0
    for para in text.split("\n\n"):
        w = len(para.split()) if not ANCHOR.fullmatch(para.strip()) else 0
        total += w
        if w and leaks(para, pats):
            red += w
            # A redacted paragraph keeps its anchor line, not its words.
            anchors = [l for l in para.split("\n") if ANCHOR.fullmatch(l)]
            out.append("\n".join(anchors + [f"[redacted: {w} words]"]))
        else:
            out.append(para)
    staged = "\n\n".join(out)
    if text.endswith("\n") and not staged.endswith("\n"):
        staged += "\n"
    return staged, red, total


def filtered(api, prefix):
    """`bin/cc-corpus.sh filter PREFIX`: the leak filter on every fetched text.
    A document with more than 20% of its words redacted is quarantined; the
    others wait for the screener (`quarantined unscreened`): nothing is staged
    before the screener exists."""
    names = read_names(prefix)
    if not names:
        die(f"filter: no {names_path(prefix)} (bin/cc-corpus.sh names {prefix}); the filter is not run without it", 1)
    pats = name_patterns(names)
    header, rows = read_corpus(prefix)
    if header is None:
        die(f"{paths(prefix)['corpus']}: no corpus (bin/cc-corpus.sh fetch {prefix})", 1)
    store = paths(prefix)["store"]
    counts = {}
    for r in rows:
        if not (r["status"].startswith("quarantined") or r["status"] == "deferred") or r["text-sha256"] == "-":
            continue
        t = store / f"{r['id']}.txt"
        if not t.is_file():
            continue
        # A name of the scope in the locator: the locator is immutable, so the
        # document is never staged (quarantined name-in-locator).
        staged, red, word = expected_filter(r, t.read_text(encoding="utf-8"), pats)
        (store / f"{r['id']}.staged.txt").write_text(staged, encoding="utf-8")
        r["staged-sha256"] = sha(staged.encode())
        r["redacted"] = str(red)
        if name_in(r["title"], pats):
            r["title"] = "[redacted]"
        r["status"] = word or "quarantined unscreened"
        counts[r["status"]] = counts.get(r["status"], 0) + 1
    write_corpus(prefix, rows)
    write_gitignore(prefix, rows)
    print(f"filter: {', '.join(f'{k} {v}' for k, v in sorted(counts.items())) or 'no text'}; names: scope only "
          f"({len(names)} names; look-alikes of another script are for the screener)")
    return 0


def limits(api):
    """The budget of the staged text and the relevance floor: the pinned
    manifest's values, else the provisional defaults. CC_CORPUS_MIN may raise
    the floor and never lower it; the caps are not set from the environment."""
    m = pinned_manifest(api)
    out = {}
    for k, d in DEFAULTS.items():
        v = m.get(k, d)
        if not isinstance(v, int) or isinstance(v, bool) or v < 1:
            die(f"{k} of the pinned manifest is {v!r}, not a positive integer")
        out[k] = v
    env = os.environ.get("CC_CORPUS_MIN")
    if env is not None:
        if not re.fullmatch(r"[0-9]{1,6}", env) or int(env) < out["corpus_min"]:
            die(f"CC_CORPUS_MIN={env!r}: a number of at least {out['corpus_min']} (it may only raise the floor)")
        out["corpus_min"] = int(env)
    return out


def sentences(staged):
    """[(§, sentence)] of a staged text: anchors give the section, headings
    and redaction lines are no sentence."""
    out, sec = [], 0
    for para in staged.split("\n\n"):
        # Each item of a list is a sentence of its own.
        items = [[]]
        for l in para.split("\n"):
            if ANCHOR.fullmatch(l):
                sec = int(l[1:])
            elif l.startswith("#") or l.startswith("[redacted:"):
                continue
            elif LIST_ITEM.match(l):
                items.append([LIST_ITEM.sub("", l, count=1)])
            else:
                items[-1].append(l)
        for item in items:
            text = re.sub(r"\s+", " ", " ".join(item)).strip()
            # A sentence ends at ., ! or ?, whatever the case of the next word,
            # but not after an abbreviation (`e.g.`, `etc.`) or a version (`v1.`).
            pieces = []
            for piece in re.split(r"(?<=[.!?])\s+(?=\S)", text):
                if pieces and ABBREVIATION.search(pieces[-1]) and re.match(r"[a-z0-9(]", piece):
                    pieces[-1] = f"{pieces[-1]} {piece}"
                else:
                    pieces.append(piece)
            for snt in pieces:
                if snt.strip():
                    out.append((sec, snt.strip()))
    return out


def candidate_plan(api, prefix, rows):
    """({id: "quarantined unscreened" or "deferred"}, the text of
    candidates.tsv, words kept) that the filtered texts of rows give: the
    sentences that hold a word of the pinned list, and the budget (documents
    ranked by candidates per word, those past the caps deferred). The lint
    recomputes it, so the file is never taken on trust."""
    lim = limits(api)
    store = paths(prefix)["store"]
    names = read_names(prefix)
    pats = name_patterns(names) if names else None
    per = {}
    for r in rows:
        if r["status"] not in ("quarantined unscreened", "deferred") or not has_text(prefix, r):
            continue
        f = store / f"{r['id']}.staged.txt"
        if not f.is_file():
            continue
        if pats is not None and expected_filter(r, (store / f"{r['id']}.txt").read_text(encoding="utf-8"),
                                                pats)[0] != f.read_text(encoding="utf-8"):
            # Only a filtered text C-S3 would make again counts.
            continue
        staged = f.read_text(encoding="utf-8")
        kept = [(sec, snt) for sec, snt in sentences(staged) if CANDIDATE.search(snt)]
        per[r["id"]] = (kept, max(1, len(staged.split())))
    order = sorted(per, key=lambda i: (-len(per[i][0]) / per[i][1], int(i[1:])))
    words = cands = 0
    keep = set()
    for i in order:
        k, w = per[i]
        if words + w <= lim["corpus_words"] and cands + len(k) <= lim["corpus_candidates"]:
            keep.add(i)
            words, cands = words + w, cands + len(k)
    lines, n = [], 0
    for i in sorted(keep, key=lambda x: int(x[1:])):
        for sec, snt in per[i][0]:
            n += 1
            lines.append(f"C{n}\t{i}\t§{sec}\t{snt.replace(chr(9), ' ')}\n")
    status = {i: ("quarantined unscreened" if i in keep else "deferred") for i in per}
    return status, "id\tcorpus-id\t§\tsentence\n" + "".join(lines), words


def candidates(api, prefix):
    """`bin/cc-corpus.sh candidates PREFIX` (spec 4.2, step A): the sentences
    of the filtered texts that hold a word of the pinned list, in
    PREFIX-intent/candidates.tsv; then the budget (spec 3.2): documents ranked
    by candidates per word, the ones past the caps deferred."""
    header, rows = read_corpus(prefix)
    if header is None:
        die(f"{paths(prefix)['corpus']}: no corpus (bin/cc-corpus.sh fetch {prefix})", 1)
    status, text, words = candidate_plan(api, prefix, rows)
    for r in rows:
        if r["id"] in status:
            r["status"] = status[r["id"]]
    write_corpus(prefix, rows)
    (paths(prefix)["dir"] / "candidates.tsv").write_text(text, encoding="utf-8")
    kept = sum(1 for v in status.values() if v != "deferred")
    print(f"candidates: {text.count(chr(10)) - 1} sentences of {kept} documents ({len(status) - kept} deferred; "
          f"{words} words)")
    return 0


def has_text(prefix, r):
    """Whether a row has a recorded text: its digest, and its file."""
    return r["text-sha256"] != "-" and (paths(prefix)["store"] / f"{r['id']}.txt").is_file()


def expected_filter(r, text, pats):
    """(staged text, redacted words, status word) the filter gives a row."""
    staged, red, total = filter_text(text, pats)
    if not r["locator"].startswith("tree:") and name_in(locator_words(r["locator"]), pats):
        return staged, red, "quarantined name-in-locator"
    if total and red * 100 > 20 * total:
        return staged, red, "quarantined redacted"
    return staged, red, None


def lint_filtered(api, prefix, rows):
    """C-S3, C-S4 and C-S7 (spec 3.5)."""
    out = []
    names = read_names(prefix)
    store = paths(prefix)["store"]
    if names is None or not names:
        out.append(f"FAIL C-S3 corpus: no names list ({names_path(prefix)}; bin/cc-corpus.sh names {prefix})")
    pats = name_patterns(names or [])
    for r in rows:
        if not kept(r):
            continue
        if not has_text(prefix, r):
            # A kept row with no recorded text (no digest, or no file) is read
            # by no other rule: it fails here, and C-S7 does not count it.
            out.append(f"FAIL C-S3 {r['id']}: no recorded text")
            continue
        f = store / f"{r['id']}.staged.txt"
        if r["status"] == "quarantined unfiltered" or not f.is_file():
            out.append(f"FAIL C-S3 {r['id']}: not filtered (bin/cc-corpus.sh filter {prefix})")
            continue
        text = f.read_text(encoding="utf-8")
        if sha(text.encode()) != r["staged-sha256"]:
            out.append(f"FAIL C-S3 {r['id']}: the staged text is not the one recorded")
        elif name_in(text, pats):
            out.append(f"FAIL C-S3 {r['id']}: name in staged text")
        if r["status"] != "quarantined name-in-locator" and (
                name_in(r["title"], pats) or (not r["locator"].startswith("tree:")
                                              and name_in(locator_words(r["locator"]), pats))):
            out.append(f"FAIL C-S3 {r['id']}: name in the title or the locator")
    # C-S4: the seeds are those the pin and the tree give, and every held row has one.
    sf = paths(prefix)["seeds"]
    have = [l.split("\t") for l in (sf.read_text().split("\n")[1:] if sf.is_file() else []) if l]
    try:
        want = set(seeds(api, prefix))
    except SystemExit:
        want = set()
    for i, cells in enumerate(have, 1):
        if len(cells) != 3:
            continue
        if cells[2] == "scout":
            out.append(f"FAIL C-S4 seed {i}: seed scout (no SCOUT-HELD log: the scout is not built)")
        elif tuple(cells) not in want:
            out.append(f"FAIL C-S4 seed {i}: seed {cells[2]} ({cells[1]}) is not one the pin and the tree give")
    for r in rows:
        if kept(r) and not (r["class"] == "K7" and r["seed"] == "tree"):
            m = re.fullmatch(r"(declared|tree):([1-9][0-9]*)", r["seed"])
            if not m or int(m.group(2)) > len(have) or have[int(m.group(2)) - 1][2:3] != [m.group(1)]:
                out.append(f"FAIL C-S4 {r['id']}: seed {r['seed']} (no seed row)")
    # C-S3: each filtered text made again from the recorded text, with its
    # count and its status: nothing the filter wrote is taken on trust.
    if names:
        for r in rows:
            if not has_text(prefix, r) or not kept(r) or \
                    r["status"] == "quarantined unfiltered":
                continue
            t, f = store / f"{r['id']}.txt", store / f"{r['id']}.staged.txt"
            if not t.is_file() or not f.is_file():
                continue
            staged, red, word = expected_filter(r, t.read_text(encoding="utf-8"), pats)
            if staged != f.read_text(encoding="utf-8") or str(red) != r["redacted"]:
                out.append(f"FAIL C-S3 {r['id']}: the filtered text is not the one the filter gives")
            elif (word or "waiting") != ("waiting" if r["status"] in ("quarantined unscreened", "deferred")
                                         else r["status"]):
                out.append(f"FAIL C-S3 {r['id']}: status {r['status']!r}, the filter gives {word or 'unscreened'!r}")
    # C-S7: relevance, on the candidates made again from the filtered texts.
    # An invalid or lower CC_CORPUS_MIN ends the lint (exit 2): it never
    # falls back to a lower floor.
    lim = limits(api)
    c, src, scope, name = tree_of(api, prefix)
    words = {w for w in (name, os.path.basename(scope.strip("/"))) if w and w != "."}
    cf = paths(prefix)["dir"] / "candidates.tsv"
    if not cf.is_file():
        out.append(f"FAIL C-S7 corpus: no candidates (bin/cc-corpus.sh candidates {prefix}); hold corpus-thin")
    else:
        status, text, _ = candidate_plan(api, prefix, rows)
        if text != cf.read_text(encoding="utf-8") or any(
                r["status"] != status[r["id"]] for r in rows if r["id"] in status):
            out.append(f"FAIL C-S7 corpus: candidates.tsv or a budget status is not what the filtered texts give "
                       f"(bin/cc-corpus.sh candidates {prefix})")
        live = {r["id"] for r in rows if r["status"] == "quarantined unscreened"}
        n = 0
        for l in text.split("\n")[1:]:
            cells = l.split("\t")
            if len(cells) == 4 and cells[1] in live and any(
                    re.search(rf"(?<![\w-]){re.escape(w)}(?![\w-])", cells[3], re.I) for w in words):
                n += 1
        if n < lim["corpus_min"]:
            out.append(f"FAIL C-S7 corpus: {n} candidate sentences (under {lim['corpus_min']}); hold corpus-thin")
    return out


# --- the approval (revision 5) ----------------------------------------------------

# What an approval binds is written beside the record, in
# PREFIX-intent/corpus-approval/<sha256>.tsv, and the `corpus` row of
# PREFIX-barrier.tsv names that digest in its sources cell. Every line whose
# key is one of BINDING_KEYS is made again from the files by the lint.
BINDING_KEYS = ("corpus-approval", "corpus", "seeds", "names", "pin", "cutoff", "baseline", "toe", "row")
# The keys of toe.json that say what the pristine tree is: the baseline and
# the scope. The approval binds them, and takes them as the pristine tree's
# only when they are those of the commit that added toe.json.
TOE_KEYS = ("baseline", "source_dir", "scope_dir")
KEPT_CELLS = ("id", "status", "locator", "sha256", "text-sha256", "staged-sha256", "extractor", "license")
SIMULATED = "human:agent-simulated"
ORIGIN_COMPONENTS = ["ADV_SPM.1", "ASE_OBJ.2", "ASE_REQ.2"]
# The variables the approval's environment never holds: the seams of the
# tests, git's, Python's, the proxies and the trust stores of a caller.
UNCLEAN = ("CC_CORPUS_", "GIT_", "PYTHON")
TRUST = ("SSL_CERT_FILE", "SSL_CERT_DIR", "REQUESTS_CA_BUNDLE", "CURL_CA_BUNDLE")


def approval_dir(prefix):
    return paths(prefix)["dir"] / "corpus-approval"


def file_sha(p):
    p = Path(p)
    return sha(p.read_bytes()) if p.is_file() else "-"


def baseline_identity(api, prefix):
    """(kind, anchor, digest) of the campaign's baseline: the digest of the
    anchor file for the kind sha256, the anchor commit for the kind git."""
    b = api.Campaign(prefix).toe().get("baseline")
    kind = b.get("kind") if isinstance(b, dict) else None
    anchor = b.get("anchor") if isinstance(b, dict) else None
    if not isinstance(kind, str) or not isinstance(anchor, str) or clean_cell(kind + anchor) != kind + anchor \
            or "\t" in kind + anchor or not kind or not anchor:
        return "-", "-", "-"
    if kind == "sha256":
        return kind, anchor, file_sha(anchor)
    return kind, anchor, anchor if kind == "git" else "-"


def toe_path(prefix):
    return Path(f"{prefix}-cc7/toe.json")


def toe_keys(text):
    """{key: value} of TOE_KEYS in a text of toe.json, or None."""
    try:
        d = json.loads(text)
    except ValueError:
        return None
    return {k: d.get(k) for k in TOE_KEYS} if isinstance(d, dict) else None


def toe_line(prefix):
    """The line of the record that binds the baseline's keys of toe.json:
    the source directory, the scope, and the digest of the three keys."""
    t = toe_path(prefix)
    keys = toe_keys(t.read_text(encoding="utf-8", errors="replace")) if t.is_file() else None
    if keys is None:
        return "toe\t-\t-\t-"
    return "\t".join(["toe", clean_cell(str(keys["source_dir"])).replace("\t", " "),
                      clean_cell(str(keys["scope_dir"])).replace("\t", " "),
                      sha(json.dumps(keys, sort_keys=True).encode())])


def binding_lines(api, prefix, rows):
    """The lines an approval binds, each made again from the files: the whole
    record, the seeds, the names, the pin, the cut-off of the pinned age,
    the baseline, and the cells of every kept row."""
    p = paths(prefix)
    out = ["corpus-approval\t1", f"corpus\t{file_sha(p['corpus'])}", f"seeds\t{file_sha(p['seeds'])}",
           f"names\t{file_sha(names_path(prefix))}", f"pin\t{api.pin}",
           f"cutoff\t{cutoff(api, pinned_age(api)).strftime('%Y%m%d%H%M%S')}",
           "baseline\t" + "\t".join(baseline_identity(api, prefix)), toe_line(prefix)]
    return out + ["row\t" + "\t".join(r[k] for k in KEPT_CELLS) for r in rows if kept(r)]


def barrier_corpus_rows(prefix):
    """The `corpus` rows of PREFIX-barrier.tsv, in order."""
    f = Path(f"{prefix}-barrier.tsv")
    out = []
    for l in (f.read_text(encoding="utf-8", errors="replace").split("\n")[1:] if f.is_file() else []):
        c = l.split("\t")
        if len(c) == 7 and c[0] == "corpus":
            out.append({"sha256": c[1], "origin": c[2], "sources": c[3], "approved_by": c[5], "date": c[6]})
    return out


def approvals(prefix, digest):
    """The human: corpus rows for this digest of CORPUS.tsv."""
    return [a for a in barrier_corpus_rows(prefix) if a["sha256"] == digest and a["approved_by"].startswith("human:")]


def binding_of(prefix, a):
    """The binding lines of the record an approval row names, or None when
    the record is missing or is not the one the row names."""
    if not HEX64.fullmatch(a["sources"]):
        return None
    f = approval_dir(prefix) / f"{a['sources']}.tsv"
    if not f.is_file() or sha(f.read_bytes()) != a["sources"]:
        return None
    return [l for l in f.read_text(encoding="utf-8").split("\n") if l.split("\t")[0] in BINDING_KEYS]


def approval_problem(api, prefix, rows, a):
    """Why an approval row does not bind the files as they are, or None."""
    have = binding_of(prefix, a)
    if have is None:
        return f"its record corpus-approval/{a['sources'][:12]}….tsv is missing or is not the one it names"
    want = binding_lines(api, prefix, rows)
    for h, w in zip(have + [None] * len(want), want + [None] * len(have)):
        if h != w:
            return f"it binds another {(w or h).split(chr(9))[0]} ({(h or '-')[:80]!r}, now {(w or '-')[:80]!r})"
    return None


def approval_lint(api, prefix, rows):
    """C-S1 of the approval: a human: corpus row for the digest of CORPUS.tsv
    whose record binds the files as they are; otherwise the hold
    corpus-unreviewed."""
    digest = file_sha(paths(prefix)["corpus"])
    cur = approvals(prefix, digest)
    if not cur:
        return [f"FAIL C-S1 corpus: not approved (no human: corpus row for {digest[:12]}; "
                f"bin/cc-approve.sh {prefix} corpus-unreviewed); hold corpus-unreviewed"]
    probs = [approval_problem(api, prefix, rows, a) for a in cur]
    if all(probs):
        return [f"FAIL C-S1 corpus: the approval of {digest[:12]} does not bind this corpus: {probs[-1]}"]
    # The approvals that bind, for the approval's own reading: a person's
    # row that no longer binds approves nothing.
    return [f"INFO C-S1 corpus: approved by {a['approved_by']} (record {a['sources'][:12]})"
            for a, why in zip(cur, probs) if why is None]


def origin_caps(api, prefix, caps):
    """R-CORPUS-ORIGIN: the corpus is approved for its digest, and only by
    the simulated AO. A person's human: row on that digest lifts it."""
    f = paths(prefix)["corpus"]
    if not f.is_file():
        return caps
    _, rows = read_corpus(prefix)
    rows = [r for r in rows if "_cells" not in r and len(r) == len(HEADER)]
    good = [a for a in approvals(prefix, file_sha(f)) if approval_problem(api, prefix, rows, a) is None]
    if good and all(a["approved_by"] == SIMULATED for a in good):
        return dict(caps, **{"R-CORPUS-ORIGIN": ORIGIN_COMPONENTS})
    return caps


def git_here(*args):
    return subprocess.run(["git", "--no-optional-locks", *args], capture_output=True, text=True,
                          stdin=subprocess.DEVNULL)


def anchor_problem(api, prefix):
    """Why the baseline cannot be taken as the pristine tree's, or None. A
    sha256 anchor is a file the campaign can write: it must be committed,
    unchanged since the commit that added it. A git anchor must be a commit
    of the source repository. Either is named by toe.json, whose baseline,
    source_dir and scope_dir must be those of the commit that added it."""
    t = toe_path(prefix)
    first = git_here("log", "--diff-filter=A", "--format=%H", "--", str(t)).stdout.split()
    if not first:
        return f"{t} is not committed"
    old = git_here("show", f"{first[-1]}:./{t}")
    if old.returncode != 0 or toe_keys(old.stdout) is None or \
            toe_keys(old.stdout) != toe_keys(t.read_text(encoding="utf-8", errors="replace")):
        return (f"{t}: its baseline, source_dir or scope_dir is not the one of the commit that added it "
                f"({first[-1][:12]})")
    kind, anchor, _ = baseline_identity(api, prefix)
    if kind == "sha256":
        if git_here("ls-files", "--error-unmatch", "--", anchor).returncode != 0:
            return f"the anchor {anchor} is not committed"
        if git_here("diff", "--quiet", "HEAD", "--", anchor).returncode != 0:
            return f"the anchor {anchor} differs from its committed text"
        commits = git_here("log", "--format=%H", "--", anchor).stdout.split()
        if len(commits) != 1:
            return f"the anchor {anchor} was changed after the commit that added it ({len(commits)} commits)"
        return None
    if kind == "git":
        src = api.Campaign(prefix).toe().get("source_dir")
        r = subprocess.run(["git", "--no-optional-locks", "cat-file", "-e", f"{anchor}^{{commit}}"],
                           capture_output=True, cwd=src if isinstance(src, str) and os.path.isdir(src) else ".")
        return None if r.returncode == 0 else f"the anchor {anchor} is not a commit of the source repository"
    return f"no baseline the approval can check (kind {kind})"


def scope_problems(api, prefix):
    """What makes the scope of the working tree other than the baseline's:
    a file under the scope that the baseline does not list with its
    content, or a file the baseline lists under the scope that is missing.
    The names list is made from the baseline's scope only."""
    c = api.Campaign(prefix)
    toe = c.toe()
    src, scope = toe.get("source_dir"), toe.get("scope_dir") or "."
    b = api.Baseline(toe)
    if not isinstance(src, str) or not isinstance(scope, str) or not b.ok:
        return ["scope: no baseline to read the scope from"]
    listed = set(b.manifest) if b.kind == "sha256" else set(b.blobs)
    pre = os.path.normpath(scope)
    under = {k for k in listed if pre == "." or k == pre or k.startswith(pre + "/")}
    out, seen = [], set()
    for dirpath, _, files in os.walk(os.path.join(src, scope)):
        for f in files:
            p = os.path.join(dirpath, f)
            rel = os.path.relpath(p, src)
            seen.add(rel)
            if not b.unchanged(rel, p):
                out.append(f"scope: {rel} is not the baseline's")
    out += [f"scope: {k}, listed by the baseline, is missing" for k in sorted(under - seen)]
    return out


def fetch_again(row):
    """(bytes, None) of a locator fetched again as the fetch does, or (None,
    why): `unavailable` for a network that does not answer, any other reason
    for a difference (a redirect, a commit or a page the wiki does not hold)."""
    m = LOCATOR.fullmatch(row["locator"])
    if not m:
        return None, "no immutable locator"
    if m.group("ts"):
        try:
            return http_get(f"{archive_base()}/web/{m.group('ts')}id_/{m.group('aurl')}"), None
        except Blocked as e:
            return None, f"the archive answers {e}"
        except OSError:
            return None, "unavailable"
    if m.group("commit"):
        if wiki_repository_of(m.group("url")) != m.group("url"):
            return None, "repository"
        with tempfile.TemporaryDirectory() as d:
            src = clone_url(m.group("url"))
            if git_neutral("clone", "-q", "--bare", "--filter=blob:none", src, f"{d}/w", cwd=d).returncode != 0:
                return None, "unavailable"
            r = git_neutral("show", f"{m.group('commit')}:{m.group('path')}", cwd=f"{d}/w")
            return (r.stdout, None) if r.returncode == 0 else (None, "the wiki does not hold this commit and page")
    path = Path(m.group("tree") or m.group("supplied"))
    return (path.read_bytes(), None) if path.is_file() else (None, "the file is missing")


def tool_lines():
    """The tools the check ran with: the Python that extracts HTML, gs, ctags."""
    gs = shutil.which("gs")
    gv = subprocess.run([gs, "--version"], capture_output=True, text=True).stdout.strip() if gs else "absent"
    ct = universal_ctags()
    cv = subprocess.run([ct, "--version"], capture_output=True, text=True).stdout.split("\n")[0] if ct else "absent"
    v = sys.version_info
    return [f"tool\tpython\t{v[0]}.{v[1]}.{v[2]}\t{sys.executable}", f"tool\tgs\t{gv}\t{gs or '-'}",
            f"tool\tctags\t{clean_cell(cv)}\t{ct or '-'}"]


def approve_check(api, prefix):
    """`bin/cc-lint.sh --f3-corpus approve-check PREFIX`, run by the approval
    in the environment it builds: every kept row fetched again from its
    locator, its text made again from those bytes (and the fetch's refusals
    decided again), every tree row a document of the baseline whose anchor
    is the committed one, and the names list made again. It writes nothing:
    on stdout the tools, an ANCHOR line when the baseline's anchor is not
    the committed one (the approval decides: only a person may accept it),
    and the lines to bind, or DIFF and UNAVAILABLE lines. Exit 0, 1 on a
    difference, 3 when the network does not answer."""
    env = sorted(k for k in os.environ if k.startswith(UNCLEAN) or k in TRUST or k.lower().endswith("_proxy"))
    if env:
        die(f"approve-check: {env[0]} is set: this is not the approval's environment "
            f"(bin/cc-approve.sh {prefix} corpus-unreviewed builds it)", 1)
    header, rows = read_corpus(prefix)
    if header is None:
        die(f"{paths(prefix)['corpus']}: no corpus (bin/cc-corpus.sh fetch {prefix})", 1)
    diff, gone = [], []
    anchor = anchor_problem(api, prefix)
    diff += scope_problems(api, prefix)
    tree_docs = baseline_documents(api, prefix)
    for r in rows:
        if not kept(r):
            continue
        if r["locator"].startswith("tree:") and r["locator"][5:] not in tree_docs:
            diff.append(f"{r['id']}: tree document {r['locator'][5:]} is not one of the baseline")
            continue
        data, why = fetch_again(r)
        if data is None:
            (gone if why == "unavailable" else diff).append(f"{r['id']}: {why} ({r['locator']})")
            continue
        if sha(data) != r["sha256"] or str(len(data)) != r["bytes"]:
            diff.append(f"{r['id']}: the bytes fetched again are not the recorded ones")
            continue
        t = paths(prefix)["store"] / f"{r['id']}.txt"
        if not t.is_file() or sha(t.read_bytes()) != r["text-sha256"]:
            diff.append(f"{r['id']}: the recorded text is missing or not its digest")
            continue
        why = reextract_problem(r, data, t.read_text(encoding="utf-8"))
        if why:
            diff.append(f"{r['id']}: {why}")
    text, _, _ = names_text(api, prefix)
    f = names_path(prefix)
    if not f.is_file() or f.read_text(encoding="utf-8", errors="replace") != text:
        diff.append(f"names: {f} is not the list ctags --options=NONE gives here")
    for l in tool_lines():
        print(l)
    if anchor:
        print(f"ANCHOR {anchor}")
    if diff:
        for l in diff:
            print(f"DIFF {l}")
        return 1
    if gone:
        for l in gone:
            print(f"UNAVAILABLE {l}")
        return 3
    for l in binding_lines(api, prefix, rows):
        print(l)
    return 0


def corpus_six(api, prefix, rows):
    """C-S6 (WARN): an X<n> line of the intent whose reference is not
    supplied, with the last round in which a K5 seed was tried."""
    arch = Path(f"{prefix}-architecture.md")
    if not arch.is_file():
        return []
    fmt, _ = api.depth_format(prefix)
    it = api.Intent(arch.read_text(encoding="utf-8", errors="replace"), fmt)
    rounds = [int(r["round"]) for r in rows if r["class"] == "K5" and re.fullmatch(r"[1-9][0-9]*", r["round"])]
    last = str(max(rounds)) if rounds else "none"
    return [f"WARN C-S6 X{n} ({name}): no reference (round {last})"
            for n, (_cm, name, _use, ref) in sorted(it.refs.items()) if ref.strip() == "not supplied"]


def main(api, argv):
    """`bin/cc-lint.sh --corpus PREFIX` and the commands of bin/cc-corpus.sh."""
    if argv[:1] == ["--corpus"]:
        if len(argv) != 2:
            die("usage: bin/cc-lint.sh --corpus PREFIX")
        lines = lint(api, argv[1])
        for l in lines:
            print(l)
        fails = [l for l in lines if l.startswith("FAIL ")]
        print(f"corpus: {'FAIL' if fails else 'PASS'} (C-S0 to C-S7; the approval made outside the campaign; "
              "nothing is staged before the screener; names: scope only)")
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
        if cmd == "names" and len(rest) == 1:
            sys.exit(make_names(api, rest[0]))
        if cmd == "filter" and len(rest) == 1:
            sys.exit(filtered(api, rest[0]))
        if cmd == "candidates" and len(rest) == 1:
            sys.exit(candidates(api, rest[0]))
        if cmd == "approve-check" and len(rest) == 1:
            sys.exit(approve_check(api, rest[0]))
        if cmd == "verify" and len(rest) in (1, 2) and (len(rest) == 1 or rest[1] == "--refetch"):
            sys.exit(verify(api, rest[0], len(rest) == 2))
        die("usage: bin/cc-corpus.sh seeds|fetch|names|filter|candidates PREFIX | verify PREFIX [--refetch]")
