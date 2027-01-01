"""Depth format 3, the corpus (revision 2): seeds, fetch, locators, normal form.

The corpus of format 3 is the documentation of the target that the intent
author may be given beside the in-tree documents. No model is in this code,
and no campaign agent selects a URL: the seeds come from the pristine tree
(the `W:` lines of its maintainer file for the scope, and the URLs of its
in-tree documents that name the target) and from a declaration made at
generation (`auto-wp.py --corpus-seed`). Each document is fetched from an
immutable locator older than the campaign, so a third party can fetch the
same bytes again, and the text of each is put in one normal form.

Revision 2 builds the fetch and the record, and rules C-S0 to C-S2 of
`bin/cc-lint.sh --corpus`. It stages nothing: every fetched document is
`quarantined unfiltered` until the leak filter and the screener exist (later
revisions). It is run as `bin/cc-corpus.sh seeds|fetch|verify PREFIX`, which
goes through the loader of bin/cc-lint.sh, so this file is read at the skill
pin like the rest of format 3.

Environment:
- CC_CORPUS_AGE: days before the campaign's start (the date of the skill pin)
  that every locator must predate; default 14.
- CC_CORPUS_ARCHIVE: the web archive's base URL; default the public archive.
  Another base is recorded in corpus-fetch.json, and C-S2 fails every
  archive row fetched from it, so it serves the tests and nothing else.
- CC_CORPUS_SCOUT: the scout is not built; set, the script refuses
  (`scout-unavailable`).
"""

import datetime
import hashlib
import html.parser
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import unicodedata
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
# Forges by type (spec 3.2): a root of a project, a group or a user is
# refused as a seed.
GITLAB = ("gitlab.com", "salsa.debian.org", "gitlab.freedesktop.org", "gitlab.gnome.org", "invent.kde.org",
          "framagit.org")
TWO_SEGMENTS = ("github.com", "codeberg.org", "bitbucket.org")
EVERY_PATH = ("git.kernel.org", "git.sr.ht", "sr.ht", "cgit.freedesktop.org")
# The deny-list of spec 3.3: forge paths that are code, and the sites that
# hold code or patches.
DENY_PATH = re.compile(r"/-/(tree|blob|raw|commit|commits|merge_requests|issues|snippets|search|compare|blame)"
                       r"(/|$)|/(tree|blob|raw|commit|commits|pull|pulls|issues|compare|blame|search)/"
                       r"|/(doxygen|api|driver-api|core-api)/|/pipermail/")
DENY_HOST = re.compile(r"(^|\.)(lore\.kernel\.org|marc\.info|mail-archive\.com|pastebin\.com|paste\.\S+"
                       r"|gist\.github\.com|raw\.githubusercontent\.com|sourcegraph\.com|grep\.app"
                       r"|searchcode\.com|codesearch\.debian\.net)$|^(lists|patchwork)\.")
CHALLENGE = (b"_Incapsula_Resource", b"cf-chl", b"captcha")
WIKI = re.compile(r"https://(?P<host>[^/\s\"'<>]+)/(?P<path>[^\s\"'<>]+?)/-/wikis/[^\s\"'<>]*"
                  r"|https://github\.com/(?P<owner>[^/\s\"'<>]+)/(?P<proj>[^/\s\"'<>]+)/wiki(/[^\s\"'<>]*)?")
LICENSES = (("open", re.compile(r"GNU Free Documentation License|Creative Commons|\bCC[- ]BY\b|\bCC0\b|"
                                r"GNU General Public License|\bGPL(v?[23])?\b|MIT License|Apache License|"
                                r"BSD[- ](2|3)[- ]Clause|licensed under the terms of", re.I)),
            ("public-domain", re.compile(r"\bpublic domain\b", re.I)))
MAX_BYTES = 20 * 1024 * 1024
MAX_TEXT = 2 * 1024 * 1024
MIN_WORDS = 150
MAX_CRAWL = 200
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


# --- URLs -------------------------------------------------------------------

def normal_url(u):
    """A URL with a scheme (https:// when it had none), no fragment, and no
    trailing slash on its path."""
    u = u.strip().strip("<>").rstrip(".,;:)")
    if not re.match(r"[A-Za-z][A-Za-z0-9+.-]*:", u):
        u = "https://" + u
    p = urllib.parse.urlsplit(u)
    return urllib.parse.urlunsplit((p.scheme.lower(), p.netloc.lower(), p.path.rstrip("/") or "", p.query, ""))


def seed_refusal(u):
    """Why a URL can never be a seed (spec 3.2), or None."""
    p = urllib.parse.urlsplit(u)
    path = p.path.rstrip("/")
    segs = [s for s in path.split("/") if s]
    host = p.hostname or ""
    if p.scheme in ("git", "ssh", "git+ssh") or path.endswith(".git"):
        return "seed-is-repository"
    if host in GITLAB and "/-/" not in path + "/":
        return "seed-is-repository"
    if host in TWO_SEGMENTS and 1 <= len(segs) <= 2:
        return "seed-is-repository"
    if host in EVERY_PATH or host.endswith(".sr.ht"):
        return "seed-is-repository"
    if p.scheme not in ("http", "https"):
        return "seed-is-repository"
    return deny(u)


def deny(u):
    """Why the deny-list of spec 3.3 drops a URL, or None."""
    p = urllib.parse.urlsplit(u)
    host = p.hostname or ""
    if DENY_HOST.search(host):
        return "denied host"
    if DENY_PATH.search(p.path + "/"):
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


def seeds(api, prefix):
    """The seed rows: declared, then tree (W: lines, then the URLs of the
    relevant documents), each with its refusal checked."""
    if os.environ.get("CC_CORPUS_SCOUT"):
        die("scout-unavailable: the scout of the corpus is not built in this revision; unset CC_CORPUS_SCOUT", 1)
    c, src, scope, name = tree_of(api, prefix)
    rows, seen = [], set()

    def add(cls, url, source):
        u = normal_url(url)
        if u not in seen:
            seen.add(u)
            rows.append((cls, u, source))
    try:
        manifest = json.loads(Path("config/auto-wp.json").read_text())
    except (OSError, ValueError):
        manifest = {}
    for s in manifest.get("corpus_seeds") or []:
        if isinstance(s, dict) and s.get("class") in CLASSES and isinstance(s.get("url"), str):
            add(s["class"], s["url"], "declared")
    mf = Path(src) / "MAINTAINERS"
    if mf.is_file():
        for e in maintainer_entries(mf.read_text(encoding="utf-8", errors="replace")):
            if any(pattern_matches(f, scope) for f in e.get("F", [])):
                for w in e.get("W", []):
                    add("K1", w, "tree")
    for p, _ in relevant_docs(api, c, src, scope, name):
        for u in urls_in(Path(p).read_text(encoding="utf-8", errors="replace")):
            add("-", u, "tree")
    return rows


# --- the fetch ------------------------------------------------------------------

def cutoff(api):
    """The campaign's start (the date of the skill pin) minus CC_CORPUS_AGE days."""
    age = os.environ.get("CC_CORPUS_AGE", "14")
    if not re.fullmatch(r"[0-9]{1,4}", age):
        die(f"CC_CORPUS_AGE={age!r}: a number of days")
    r = subprocess.run(["git", "show", "-s", "--format=%ct", api.pin], capture_output=True, text=True)
    if r.returncode != 0:
        die("the skill pin has no date")
    start = datetime.datetime.fromtimestamp(int(r.stdout.strip()), datetime.timezone.utc)
    return start - datetime.timedelta(days=int(age))


def http_get(url):
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with urllib.request.urlopen(req, timeout=60) as r:
        data = r.read(MAX_BYTES + 1)
    return data


def archive_base():
    return (os.environ.get("CC_CORPUS_ARCHIVE") or ARCHIVE).rstrip("/")


def snapshot(url, before):
    """The timestamp of the newest archive snapshot of url with status 200
    older than before, or None."""
    q = urllib.parse.urlencode({"url": url, "to": before.strftime("%Y%m%d%H%M%S"), "output": "json",
                                "filter": "statuscode:200", "limit": "-1"})
    try:
        rows = json.loads(http_get(f"{archive_base()}/cdx/search/cdx?{q}") or b"[]")
    except (OSError, ValueError):
        return None
    stamps = [r[1] for r in rows[1:] if len(r) > 1 and re.fullmatch(r"\d{14}", r[1])]
    stamps = [t for t in stamps if t <= before.strftime("%Y%m%d%H%M%S")]
    return max(stamps) if stamps else None


def snapshot_bytes(ts, url):
    return http_get(f"{archive_base()}/web/{ts}id_/{url}")


def kind_of(data, url):
    head = data[:2048].lower()
    if data.startswith(b"%PDF"):
        return "pdf"
    if b"<html" in head or b"<!doctype html" in head:
        return "html"
    if url.lower().endswith((".md", ".markdown", ".txt", ".rst")):
        return "text"
    return None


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
        return data.decode("utf-8", "replace"), "markdown-as-is", "", []
    if kind == "pdf":
        gs = shutil.which("gs")
        if not gs:
            return None, "no-extractor", "", []
        v = subprocess.run([gs, "--version"], capture_output=True, text=True).stdout.strip()
        with tempfile.TemporaryDirectory() as d:
            src, dst = Path(d) / "in.pdf", Path(d) / "out.txt"
            src.write_bytes(data)
            r = subprocess.run([gs, "-q", "-dNOPAUSE", "-dBATCH", "-dSAFER", "-sDEVICE=txtwrite",
                                f"-sOutputFile={dst}", str(src)], capture_output=True)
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
    """The one cross-site resolution (spec 3.3): a wiki link of a GitLab or
    GitHub project to its `.wiki.git`, or None."""
    m = WIKI.fullmatch(link.split("#")[0])
    if not m:
        return None
    if m.group("owner"):
        return f"https://github.com/{m.group('owner')}/{m.group('proj')}.wiki.git"
    return f"https://{m.group('host')}/{m.group('path')}.wiki.git"


def git_quiet(*args, cwd=None):
    env = dict(os.environ, GIT_TERMINAL_PROMPT="0", GIT_ASKPASS="/bin/false", SSH_ASKPASS="/bin/false")
    return subprocess.run(["git", "-c", "credential.helper=", *args], capture_output=True, cwd=cwd, env=env,
                          stdin=subprocess.DEVNULL, timeout=600)


def wiki_documents(url, before):
    """[(commit, path, bytes)] of the top-level Markdown files of a wiki
    repository at its last commit before the cut-off; or a reason."""
    if not url.endswith(".wiki.git"):
        return "repository"
    if git_quiet("ls-remote", url).returncode != 0:
        return "no-resolution"
    with tempfile.TemporaryDirectory() as d:
        if git_quiet("clone", "-q", "--no-checkout", url, f"{d}/w").returncode != 0:
            return "no-resolution"
        r = git_quiet("rev-list", "-1", f"--before={before.isoformat()}", "HEAD", cwd=f"{d}/w")
        commit = r.stdout.decode().strip()
        if r.returncode != 0 or not re.fullmatch(r"[0-9a-f]{40}", commit):
            return "no-snapshot"
        names = git_quiet("ls-tree", "--name-only", commit, cwd=f"{d}/w").stdout.decode().split("\n")
        out = []
        for n in sorted(x for x in names if x.lower().endswith(".md")):
            b = git_quiet("show", f"{commit}:{n}", cwd=f"{d}/w")
            if b.returncode == 0:
                out.append((commit, n, b.stdout))
        return out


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
                (store / f"{rid}.bytes").write_bytes(data)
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


def document(rec, cls, locator, data, kind, seed):
    """Record one fetched document: blocked, or quarantined until the leak
    filter exists (revision 2 stages nothing)."""
    why = checked(data, kind)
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


def fetch(api, prefix):
    p = paths(prefix)
    rows = seeds(api, prefix)
    p["dir"].mkdir(parents=True, exist_ok=True)
    p["seeds"].write_text("\t".join(SEED_HEADER) + "\n" + "".join("\t".join(r) + "\n" for r in rows))
    c, src, scope, name = tree_of(api, prefix)
    before = cutoff(api)
    try:
        public = json.loads(Path("config/auto-wp.json").read_text()).get("target_public") is True
    except (OSError, ValueError):
        public = False
    if p["store"].is_dir():
        shutil.rmtree(p["store"])
    rec = Record(prefix)
    # K7: the relevant in-tree documents, by their path in the pristine tree.
    for path, _ in relevant_docs(api, c, src, scope, name):
        data = Path(path).read_bytes()
        kind = kind_of(data, path) or "text"
        document(rec, "K7", f"tree:{path}", data, kind, "tree")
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
        ts = snapshot(url, before)
        if ts is None:
            rec.add(cls, "blocked no-snapshot", f"seed:{url}", seed=seed)
            continue
        try:
            data = snapshot_bytes(ts, url)
        except OSError:
            rec.add(cls, "blocked no-snapshot", f"seed:{url}", seed=seed)
            continue
        row = document(rec, cls, f"archive:{ts}:{url}", data, kind_of(data, url), seed)
        links = row.pop("_links", [])
        wikis = [w for w in (wiki_repository(urllib.parse.urljoin(url, h)) for h in links) if w]
        for u in crawl_links(url, links):
            if seed_refusal(u) or u in fetched:
                continue
            fetched.add(u)
            t2 = snapshot(u, before)
            if t2 is None:
                continue
            try:
                d2 = snapshot_bytes(t2, u)
            except OSError:
                continue
            r2 = document(rec, cls, f"archive:{t2}:{u}", d2, kind_of(d2, u), seed)
            wikis += [w for w in (wiki_repository(urllib.parse.urljoin(u, h)) for h in r2.pop("_links", []))
                      if w]
        for w in wikis:
            if w in seen_wiki:
                continue
            seen_wiki.add(w)
            docs = wiki_documents(w, before)
            if isinstance(docs, str):
                rec.add(cls, f"blocked {docs}", f"seed:{w}", seed=seed)
                continue
            for commit, path, data in docs:
                r3 = document(rec, "K1", f"git:{w}@{commit}:{path}", data, "text", seed)
                r3.pop("_links", None)
    for r in rec.rows:
        r.pop("_links", None)
    rec.write()
    p["meta"].write_text(json.dumps({"archive": archive_base(), "cutoff": before.strftime("%Y%m%d%H%M%S"),
                                     "pin": api.pin, "public": public}, indent=1, sort_keys=True) + "\n")
    counts = {}
    for r in rec.rows:
        counts[r["status"].split()[0]] = counts.get(r["status"].split()[0], 0) + 1
    print(f"corpus: {len(rec.rows)} rows ({', '.join(f'{k} {v}' for k, v in sorted(counts.items()))}); "
          f"seeds: {len(rows)}; cut-off {before.strftime('%Y-%m-%d')}")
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


def refetch(row, archive):
    m = LOCATOR.fullmatch(row["locator"])
    if not m:
        return None
    if m.group("ts"):
        try:
            return http_get(f"{archive}/web/{m.group('ts')}id_/{m.group('aurl')}")
        except OSError:
            return None
    if m.group("commit"):
        with tempfile.TemporaryDirectory() as d:
            if git_quiet("clone", "-q", "--no-checkout", m.group("url"), f"{d}/w").returncode != 0:
                return None
            r = git_quiet("show", f"{m.group('commit')}:{m.group('path')}", cwd=f"{d}/w")
            return r.stdout if r.returncode == 0 else None
    path = m.group("tree") or m.group("supplied")
    return Path(path).read_bytes() if Path(path).is_file() else None


def verify(api, prefix, again):
    header, rows = read_corpus(prefix)
    if header is None:
        die(f"{paths(prefix)['corpus']}: no corpus (bin/cc-corpus.sh fetch {prefix})", 1)
    try:
        meta = json.loads(paths(prefix)["meta"].read_text())
    except (OSError, ValueError):
        meta = {}
    bad = []
    for r in rows:
        if r["sha256"] == "-":
            continue
        data = refetch(r, meta.get("archive", ARCHIVE)) if again else local_bytes(prefix, r)
        if data is None or sha(data) != r["sha256"]:
            bad.append(r["id"])
    manifest = sha(paths(prefix)["corpus"].read_bytes())
    if again:
        f = paths(prefix)["refetch"]
        old = f.read_text() if f.is_file() else ""
        stamp = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
        f.write_text(old + f"{manifest}\t{stamp}\t{'ok' if not bad else 'diff ' + ','.join(bad)}\n")
    print(f"verify{' --refetch' if again else ''}: {len(rows)} rows, "
          f"{'all digests match' if not bad else 'differ: ' + ' '.join(bad)}")
    return 1 if bad else 0


# --- rules C-S0 to C-S2 -----------------------------------------------------------

def lint(api, prefix):
    """The FAIL lines of C-S0 to C-S2 (spec 3.5) for PREFIX-intent/CORPUS.tsv."""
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
        held = r["status"] == "staged" or r["status"].startswith("quarantined")
        if held and not LOCATOR.fullmatch(r["locator"]):
            out.append(f"FAIL C-S0 {rid}: no immutable locator ({r['locator']})")
    try:
        meta = json.loads(paths(prefix)["meta"].read_text())
    except (OSError, ValueError):
        meta = {}
    # C-S1: each held row against its bytes and text, and the re-fetch.
    for r in rows:
        if r.get("sha256", "-") == "-" or not (r["status"] == "staged" or r["status"].startswith("quarantined")):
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
        out.append(f"FAIL C-S1 corpus: not re-fetched (bin/cc-corpus.sh verify --refetch {prefix})")
    elif mine[-1][2] != "ok":
        out.append(f"FAIL C-S1 corpus: the re-fetch found a difference ({mine[-1][2]})")
    # C-S2: each locator and each seed.
    cut = meta.get("cutoff")
    if meta.get("archive", ARCHIVE) != ARCHIVE and any(r["locator"].startswith("archive:") for r in rows):
        out.append(f"FAIL C-S2 corpus: fetched from {meta.get('archive')}, not the public archive {ARCHIVE}")
    for r in rows:
        if not (r["status"] == "staged" or r["status"].startswith("quarantined")):
            continue
        m = LOCATOR.fullmatch(r["locator"])
        if r["locator"].startswith("git:") and not m:
            out.append(f"FAIL C-S2 {r['id']}: repository")
        if m and m.group("ts") and (not cut or m.group("ts") > cut):
            out.append(f"FAIL C-S2 {r['id']}: after cut-off")
        url = (m.group("aurl") if m and m.group("ts") else None) or (m.group("url") if m and m.group("commit")
                                                                      else None)
        if url and m.group("ts") and seed_refusal(url):
            out.append(f"FAIL C-S2 {r['id']}: {'denied path' if deny(url) else 'repository'}")
    sf = paths(prefix)["seeds"]
    for i, l in enumerate((sf.read_text().split("\n")[1:] if sf.is_file() else []), 1):
        if not l:
            continue
        cells = l.split("\t")
        if len(cells) != 3 or cells[2] not in ("declared", "tree"):
            out.append(f"FAIL C-S2 seed {i}: not a seed row (source {cells[-1]!r})")
            continue
        why = seed_refusal(cells[1])
        held = [r for r in rows if r["seed"] == f"{cells[2]}:{i}" and
                (r["status"] == "staged" or r["status"].startswith("quarantined"))]
        if why and held:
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
        print(f"corpus: {'FAIL' if fails else 'PASS'} (C-S0 to C-S2; revision 2 stages nothing)")
        sys.exit(1 if fails else 0)
    if argv[:1] == ["--f3-corpus"]:
        cmd, rest = (argv[1], argv[2:]) if len(argv) > 1 else ("", [])
        if cmd == "seeds" and len(rest) == 1:
            for r in seeds(api, rest[0]):
                print("\t".join(r))
            sys.exit(0)
        if cmd == "fetch" and len(rest) == 1:
            sys.exit(fetch(api, rest[0]))
        if cmd == "verify" and len(rest) in (1, 2) and (len(rest) == 1 or rest[1] == "--refetch"):
            sys.exit(verify(api, rest[0], len(rest) == 2))
        die("usage: bin/cc-corpus.sh seeds|fetch PREFIX | verify PREFIX [--refetch]")
