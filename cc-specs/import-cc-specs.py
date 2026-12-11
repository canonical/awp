#!/usr/bin/env python3
"""Populate cc-specs/ with the CC:2022 corpus listed in MANIFEST.tsv.

Usage: cc-specs/import-cc-specs.py SRC_DIR [SRC_DIR ...]
       cc-specs/import-cc-specs.py --status

Each PDF found under SRC_DIR whose sha256 is a MANIFEST.tsv row has its text
extracted to cc-specs/text/<id>.txt with `pdftotext -enc UTF-8`, without
-layout (.kb/cc-corpus.md), and the digest of that PDF recorded next to it in
cc-specs/text/<id>.source (`<sha256>  <file name>`). The PDF is not copied:
the skills read only the text, and the original stays where it is. The text
is not post-processed: the skills search it case-insensitively. A file with a
manifest source_name but another digest is a different edition (for example
the ISO/IEC 15408 or 18045 one): it is reported and not imported.

--status prints one line per manifest row, present or MISSING; a row counts
as present when its text exists, since the skills read only the text.

The text is never committed (cc-specs/.gitignore).
"""

import argparse
import hashlib
import shutil
import subprocess
import sys
from pathlib import Path

CC_SPECS = Path(__file__).resolve().parent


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


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    p.add_argument("--status", action="store_true",
                   help="list present and missing documents")
    p.add_argument("sources", nargs="*", metavar="SRC_DIR")
    a = p.parse_args(argv)
    rows = load_manifest()
    if a.status:
        return status(rows)
    if not a.sources:
        p.error("give at least one SRC_DIR or --status")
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
