<!-- f3: after: ## Configuration requirements -->
## The corpus of depth format 3

On a format-3 project whose tree is `skeleton/depth3/tree/`, fetched, filtered
and re-fetched (`bin/cc-corpus.sh fetch`, `names`, `filter`, `candidates`,
`verify --refetch`), and approved (a `corpus` row of `PREFIX-barrier.tsv` whose
record binds the files), `bin/cc-lint.sh --corpus PREFIX` fails C-S7 only (the
fixture is thin). Each edit below, on that corpus, must add the rule of its
row as a FAIL (`tests/test_depth3.py`, `TestCorpusCanaries`).

| Rule | Edit |
|---|---|
| C-S0 | a held row's locator replaced by a plain URL |
| C-S0 | a held row's `sha256` and `bytes` set to `-`, its text replaced by invented sentences with its digest updated |
| C-S1 | the stored text of a held row changed by one byte |
| C-S1 | the stored text of a held row replaced by invented sentences, its digest updated |
| C-S1 | the approval's record (`PREFIX-intent/corpus-approval/<sha256>.tsv`) changed by one byte |
| C-S2 | a held row's locator replaced by an archive capture after the cut-off |
| C-S2 | a held row's locator replaced by `tree:` and a file written in the tree after the pin |
| C-S3 | a listed name appended to a filtered text, its digest updated |
| C-S3 | a filtered text changed by hand with no name in it, its digest updated |
| C-S3 | a kept row's text digest replaced by `-` |
| C-S4 | a tree seed the tree does not give appended to `corpus-seeds.tsv` |
| C-S5 | a held row's status set to `staged` |
| C-S7 | a line appended to `candidates.tsv` |
