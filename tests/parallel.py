"""Run the level-1 tests in parallel: `python tests/parallel.py [-j N] [-v]`.

The tests are discovered as `python -m unittest discover -s tests` finds
them, cut into chunks (a test class, or a part of a large one) and each chunk
runs in its own `python -m unittest` process, N at a time (default: the CPUs
this process may run on). Every test holds its own temporary directories and
environment (tests/hermetic.py), so chunks share nothing. The output of a
chunk is printed when it ends; the exit status is 0 only when all passed.
"""
import argparse
import os
import re
import subprocess
import sys
import time
import unittest
from collections import OrderedDict
from concurrent.futures import ThreadPoolExecutor, as_completed

HERE = os.path.dirname(os.path.abspath(__file__))
CHUNK = 4     # tests per process: small parts keep the last one short


def test_ids(suite):
    for t in suite:
        if isinstance(t, unittest.TestSuite):
            yield from test_ids(t)
        else:
            yield t.id()


def chunks(ids):
    """Classes in discovery order; a large class is cut in parts of CHUNK.
    The largest classes are the slowest: they go first."""
    by_class: OrderedDict[str, list[str]] = OrderedDict()
    for i in ids:
        by_class.setdefault(i.rsplit(".", 1)[0], []).append(i)
    out = []
    for tests in sorted(by_class.values(), key=len, reverse=True):
        n = -(-len(tests) // CHUNK)
        out += [tests[k::n] for k in range(n)]
    return out


def run(chunk, verbose):
    t0 = time.monotonic()
    r = subprocess.run([sys.executable, "-m", "unittest", "-v" if verbose else "-q", *chunk], cwd=HERE,
                       stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    return chunk, r.returncode, r.stdout, time.monotonic() - t0


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("-j", "--jobs", type=int, default=len(os.sched_getaffinity(0)))
    ap.add_argument("-v", "--verbose", action="store_true")
    a = ap.parse_args()
    loader = unittest.TestLoader()
    suite = loader.discover(HERE, top_level_dir=HERE)
    if loader.errors:
        print("\n".join(map(str, loader.errors)))
        return 1
    work = chunks(list(test_ids(suite)))
    t0 = time.monotonic()
    failed, ran, skipped = [], 0, 0
    with ThreadPoolExecutor(max_workers=max(1, a.jobs)) as pool:
        for f in as_completed([pool.submit(run, c, a.verbose) for c in work]):
            chunk, code, out, secs = f.result()
            m = re.search(r"(?m)^Ran (\d+) tests?", out)
            ran += int(m.group(1)) if m else 0
            skipped += sum(int(n) for n in re.findall(r"skipped=(\d+)", out))
            name = chunk[0].rsplit(".", 1)[0] + (f" ({len(chunk)} tests)" if len(chunk) > 1 else "")
            print(f"== {name}: {'ok' if code == 0 else 'FAILED'} in {secs:.1f}s", flush=True)
            if code != 0 or a.verbose:
                print(out, flush=True)
            if code != 0:
                failed.append(name)
    print(f"Ran {ran} tests in {time.monotonic() - t0:.1f}s with {a.jobs} jobs, {skipped} skipped: "
          + (f"FAILED ({', '.join(failed)})" if failed else "OK"))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
