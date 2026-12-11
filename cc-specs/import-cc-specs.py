#!/usr/bin/env python3
"""Populate cc-specs/ with the CC:2022 corpus listed in MANIFEST.tsv.

Usage: cc-specs/import-cc-specs.py SRC_DIR [SRC_DIR ...]
       cc-specs/import-cc-specs.py --download [--yes]
       cc-specs/import-cc-specs.py --status

Each PDF found under SRC_DIR whose sha256 is a MANIFEST.tsv row has its text
extracted to cc-specs/text/<id>.txt with `pdftotext -enc UTF-8`, without
-layout (.kb/cc-corpus.md), and the digest of that PDF recorded next to it in
cc-specs/text/<id>.source (`<sha256>  <file name>`). The PDF is not copied:
the skills read only the text, and the original stays where it is. The text
is not post-processed: the skills search it case-insensitively. A file with a
manifest source_name but another digest is a different edition (for example
the ISO/IEC 15408 or 18045 one): it is reported and not imported.

--download fetches the PDFs of the missing documents from the Common Criteria
portal (PORTAL below, + the manifest's source_name), after asking on the
terminal (`--yes` answers for a script; without a terminal and without
`--yes` nothing is downloaded). Each download must have the manifest's
sha256, or it is refused. The PDFs go to a temporary directory that is
removed afterwards: only the text is kept, as for an import from SRC_DIR.

--status prints one line per manifest row, present or MISSING; a row counts
as present when its text exists, since the skills read only the text.

The text is never committed (cc-specs/.gitignore).
"""

import argparse
import hashlib
import os
import shutil
import subprocess
import sys
import tempfile
import urllib.request
from pathlib import Path

CC_SPECS = Path(__file__).resolve().parent
# Where the Common Criteria portal serves the CCMB edition of each document,
# under its source_name (checked 2026-12-11: all six there, with the
# manifest's sha256). CC_SPECS_PORTAL overrides it, for the tests only.
PORTAL = os.environ.get("CC_SPECS_PORTAL", "https://www.commoncriteriaportal.org/files/ccfiles/")
USER_AGENT = "auto-wp-import-cc-specs"


def load_manifest(path=CC_SPECS / "MANIFEST.tsv"):
    rows, header = [], None
    for line in path.read_text().splitlines():
        if not line or line.startswith("#"):
            continue
        cells = line.split("\t")
        if header is None:
            header = cells
            continue
        rows.append(dict(zip(header, cells)))
    return rows


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def status(rows):
    present = 0
    for r in rows:
        txt = CC_SPECS / "text" / f"{r['id']}.txt"
        src = CC_SPECS / "text" / f"{r['id']}.source"
        ok = txt.is_file()
        present += ok
        # The text came from the published PDF when its record names the
        # manifest's digest.
        rec = src.read_text().split()[:1] if src.is_file() else []
        origin = "" if not ok else (" (source digest checked)" if rec == [r["sha256"]]
                                    else " (no matching source record)")
        print(f"{'present' if ok else 'MISSING':8} {r['id']:10} {r['source_name']}{origin}")
    print(f"{present} of {len(rows)} documents present")
    return 0


def extract(pdf, txt):
    if shutil.which("pdftotext") is None:
        return False
    r = subprocess.run(["pdftotext", "-enc", "UTF-8", str(pdf), str(txt)],
                       capture_output=True, text=True)
    return r.returncode == 0


def download(rows, assume_yes):
    """Fetch the PDFs of the missing documents into a temporary directory,
    after asking; return that directory (the caller imports from it and
    removes it), or None when nothing is to be downloaded."""
    missing = [r for r in rows if not (CC_SPECS / "text" / f"{r['id']}.txt").is_file()]
    if not missing:
        print("all documents are present; nothing to download")
        return None
    if shutil.which("pdftotext") is None:
        sys.exit("import-cc-specs: pdftotext is not installed (Ubuntu: sudo apt-get install poppler-utils); "
                 "nothing downloaded")
    print(f"{len(missing)} document(s) to download from the Common Criteria portal:")
    for r in missing:
        print(f"  {PORTAL}{r['source_name']}")
    print("Each file is checked against the sha256 of MANIFEST.tsv; only its text is kept.")
    if not assume_yes:
        if not sys.stdin.isatty():
            sys.exit("import-cc-specs: not on a terminal; rerun with --yes to download without asking")
        answer = input("Download them now? [y/N] ").strip().lower()
        if answer not in ("y", "yes"):
            print("nothing downloaded")
            return None
    tmp = Path(tempfile.mkdtemp(prefix="cc-specs-download."))
    for r in missing:
        url = PORTAL + r["source_name"]
        dest = tmp / r["source_name"]
        try:
            req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(req, timeout=300) as resp, open(dest, "wb") as out:
                shutil.copyfileobj(resp, out)
        except Exception as e:                       # network, HTTP error, timeout
            print(f"failed   {r['id']:10} {url}: {e}")
            dest.unlink(missing_ok=True)
            continue
        if sha256(dest) != r["sha256"]:
            print(f"refused  {r['id']:10} {url}: its sha256 is not the one of MANIFEST.tsv "
                  "(the portal changed the file); download it by hand and check the edition")
            dest.unlink()
            continue
        print(f"fetched  {r['id']:10} {url}")
    return tmp


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    p.add_argument("--status", action="store_true",
                   help="list present and missing documents")
    p.add_argument("--download", action="store_true",
                   help="fetch the missing documents from the Common Criteria portal, after asking")
    p.add_argument("--yes", action="store_true",
                   help="with --download: do not ask")
    p.add_argument("sources", nargs="*", metavar="SRC_DIR")
    a = p.parse_args(argv)
    rows = load_manifest()
    if a.status:
        return status(rows)
    if a.yes and not a.download:
        p.error("--yes only goes with --download")
    if a.download:
        if a.sources:
            p.error("give either --download or SRC_DIR, not both")
        tmp = download(rows, a.yes)
        if tmp is None:
            return 0
        try:
            rc = main([str(tmp)])
        finally:
            shutil.rmtree(tmp, ignore_errors=True)
        # A download that failed or was refused leaves its document missing.
        still = [r["id"] for r in rows if not (CC_SPECS / "text" / f"{r['id']}.txt").is_file()]
        return 1 if still else rc
    if not a.sources:
        p.error("give at least one SRC_DIR, --download or --status")
    by_hash = {r["sha256"]: r for r in rows}
    by_name = {r["source_name"]: r for r in rows}
    (CC_SPECS / "text").mkdir(exist_ok=True)
    rc = 0
    for src in a.sources:
        for f in sorted(Path(src).rglob("*.pdf")):
            if CC_SPECS in f.resolve().parents:
                continue
            digest = sha256(f)
            r = by_hash.get(digest)
            if r is None:
                if f.name in by_name:
                    print(f"edition  {f}: sha256 differs from MANIFEST.tsv row "
                          f"{by_name[f.name]['id']}; not imported")
                else:
                    print(f"skipped  {f}: its sha256 is in no row of MANIFEST.tsv "
                          "(not a CCMB document of this edition); not imported")
                continue
            txt = CC_SPECS / "text" / f"{r['id']}.txt"
            ok = extract(f, txt)
            if ok:
                (CC_SPECS / "text" / f"{r['id']}.source").write_text(f"{digest}  {f.name}\n")
            else:
                rc = 1
            print(f"imported {r['id']:10} <- {f.name}"
                  f"{'' if ok else ' (no text: pdftotext failed or missing)'}")
    present = sum((CC_SPECS / "text" / f"{r['id']}.txt").is_file() for r in rows)
    print(f"{present} of {len(rows)} documents present")
    return rc


if __name__ == "__main__":
    sys.exit(main())
