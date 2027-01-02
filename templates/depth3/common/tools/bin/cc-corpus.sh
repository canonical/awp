#!/usr/bin/env bash
# cc-corpus.sh — the corpus of depth format 3 (revision 2 on; the filter from revision 3).
#
#   bin/cc-corpus.sh seeds PREFIX            print the seed rows
#   bin/cc-corpus.sh fetch PREFIX            write PREFIX-intent/CORPUS.tsv and corpus/
#   bin/cc-corpus.sh names PREFIX            write PREFIX-cc7/repro/names.txt (Universal Ctags)
#   bin/cc-corpus.sh filter PREFIX           the leak filter on every fetched text
#   bin/cc-corpus.sh candidates PREFIX       PREFIX-intent/candidates.tsv and the budget
#   bin/cc-corpus.sh verify PREFIX [--refetch]
#
# No model is in it, and no campaign agent chooses a URL: the seeds come
# from the pristine tree and from the declaration of config/auto-wp.json;
# each document is fetched from an immutable locator older than the
# campaign. The code is bin/cc_f3_corpus.py, which bin/cc-lint.sh reads at
# the skill pin; this script only hands its arguments there. Run from the
# project root.
set -euo pipefail
[ -x bin/cc-lint.sh ] || { echo "cc-corpus: run from the project root (bin/cc-lint.sh not found)" >&2; exit 2; }
exec bin/cc-lint.sh --f3-corpus "$@"
