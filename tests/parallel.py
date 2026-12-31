"""Run the level-1 tests in parallel: `python tests/parallel.py [-j N] [-v] [--shard K/N]`.

The tests are discovered as `python -m unittest discover -s tests` finds
them, cut into chunks (a test class, or a part of a large one) and each chunk
runs in its own `python -m unittest` process, N at a time (default: the CPUs
this process may run on). Every test holds its own temporary directories and
environment (tests/hermetic.py), so chunks share nothing. The output of a
chunk is printed when it ends; the exit status is 0 only when all passed.

`--shard K/N` runs the K-th of N disjoint parts, so that CI can spread one run
over N machines: the chunks, largest class first, are dealt out in turn, so
each part gets a share of every large class. `--check-shards N` runs no test:
it checks that the N parts are disjoint and together hold every test, and
prints their sizes (CI runs it once, beside the shards).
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


def parse_shard(text):
    """'K/N' with 1 <= K <= N."""
    m = re.fullmatch(r"(\d+)/(\d+)", text)
    if not m or not 1 <= int(m.group(1)) <= int(m.group(2)):
        raise argparse.ArgumentTypeError(f"--shard wants K/N with 1 <= K <= N, not {text!r}")
    return int(m.group(1)), int(m.group(2))


def shard(work, k, n):
    """The K-th of N parts: every N-th chunk, starting at the K-th."""
    return work[k - 1::n]


def check_shards(work, n):
    """0 when the N parts are disjoint and hold every test id once."""
    full = [i for c in work for i in c]
    parts = [[i for c in shard(work, k, n) for i in c] for k in range(1, n + 1)]
    seen = [i for p in parts for i in p]
    ok = len(seen) == len(set(seen)) and set(seen) == set(full) and len(full) == len(set(full))
    print(f"{len(full)} tests in {len(work)} chunks; {n} shards of "
          + ", ".join(f"{len(p)} tests" for p in parts) + (": OK" if ok else ": FAILED (a test is missing or repeated)"))
    return 0 if ok else 1


def run(chunk, verbose):
    t0 = time.monotonic()
    r = subprocess.run([sys.executable, "-m", "unittest", "-v" if verbose else "-q", *chunk], cwd=HERE,
                       stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
    return chunk, r.returncode, r.stdout, time.monotonic() - t0


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("-j", "--jobs", type=int, default=None, help="processes (default: the CPUs this process may run on)")
    ap.add_argument("-v", "--verbose", action="store_true")
    ap.add_argument("--shard", type=parse_shard, default=(1, 1), metavar="K/N",
                    help="run the K-th of N disjoint parts (default 1/1: all)")
    ap.add_argument("--check-shards", type=int, metavar="N",
                    help="run nothing; check that N shards are disjoint and hold every test")
    a = ap.parse_args()
    if a.check_shards is not None and a.check_shards < 1:
        ap.error(f"--check-shards wants N >= 1, not {a.check_shards}")
    loader = unittest.TestLoader()
    suite = loader.discover(HERE, top_level_dir=HERE)
    if loader.errors:
        print("\n".join(map(str, loader.errors)))
        return 1
    if a.jobs is None:
        a.jobs = len(os.sched_getaffinity(0)) if hasattr(os, "sched_getaffinity") else (os.cpu_count() or 1)
    work = chunks(list(test_ids(suite)))
    if a.check_shards is not None:
        return check_shards(work, a.check_shards)
    k, n = a.shard
    if n > 1:
        total = sum(map(len, work))
        work = shard(work, k, n)
        print(f"shard {k}/{n}: {sum(map(len, work))} of {total} tests in {len(work)} chunks", flush=True)
    expected = sum(map(len, work))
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
    if ran != expected:
        print(f"FAILED: {expected} tests were dealt to this run, {ran} ran (a chunk printed no 'Ran N tests')")
        return 1
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
