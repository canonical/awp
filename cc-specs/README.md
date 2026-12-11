# cc-specs/ — the CC:2022 corpus

The normative texts the `cc` driver reads (`auto-wp.py --driver cc`; §4 of
the `cc` driver specification of auto-wp): CC:2022
Parts 1 to 5 and CEM:2022, Revision 1, November 2022. Only the index is
committed; the documents themselves are local copies, never in git
(`.gitignore`, [`.kb/cc-corpus.md`](../.kb/cc-corpus.md)).

| Path | In git | Contents |
|---|---|---|
| `MANIFEST.tsv` | yes | One row per document: `id`, kind, status, licence, pages, sha256, original file name, title |
| `import-cc-specs.py` | yes | Extracts the text of matching PDFs; copies no PDF |
| `text/<id>.txt` | no | `pdftotext -enc UTF-8` output, without `-layout` and not post-processed: what the skills read |
| `text/<id>.source` | no | `<sha256>  <file name>` of the PDF the text came from; `--status` checks it against the manifest |

| `id` | Document | Identifier | Needed for |
|---|---|---|---|
| `CC2022-P1` | Part 1, Introduction and general model | CCMB-2022-11-001 | terms, ST structure |
| `CC2022-P2` | Part 2, Security functional components | CCMB-2022-11-002 | SFR identifiers |
| `CC2022-P3` | Part 3, Security assurance components | CCMB-2022-11-003 | elements and dependencies of every component |
| `CC2022-P4` | Part 4, Framework for evaluation methods and activities | CCMB-2022-11-004 | the vocabulary of the derived methods |
| `CC2022-P5` | Part 5, Pre-defined packages of security requirements | CCMB-2022-11-005 | the EAL7 package, Table 8 |
| `CEM2022` | CEM:2022, Evaluation methodology | CCMB-2022-11-006 | work units, verdict rules, attack potential |

## Obtain and populate

One command fetches the six PDFs of the CCMB edition from the Common
Criteria portal, checks each against `MANIFEST.tsv`, and keeps only their
text (it asks first; `--yes` answers for a script). It needs `pdftotext`
(Ubuntu: `sudo apt-get install poppler-utils`; a `cc` project's workshop
installs it):

```bash
cc-specs/import-cc-specs.py --download
cc-specs/import-cc-specs.py --status
```

If the portal is unreachable or a file there has changed (its sha256 no
longer matches, and it is refused), download the six PDFs by hand from
commoncriteriaportal.org ("Publications", CC:2022 Release 1) and import them
from their directory:

```bash
cc-specs/import-cc-specs.py ~/Downloads/cc2022
```

A PDF is imported only if its sha256 is in `MANIFEST.tsv`; a file with a
known name and another digest is reported as a different edition and is not
imported. The ISO/IEC 15408 and 18045 editions of the same texts are sold
under licence and are never imported.

`auto-wp.py --driver cc` copies the four committed files and `text/` (never
a PDF) to the project's `cc-specs/`, and counts the documents whose text is
present. Keep the PDFs where you downloaded them; nothing here needs them
after the import. A project generated without
the texts, or cloned elsewhere, is completed in place with
`cc-specs/import-cc-specs.py --download` (or `… <directory holding the PDFs>`).

## What a missing document costs

Without `CC2022-P3`, `CC2022-P5` or `CEM2022` the evaluation does not start
(`/cc` ends at `PREFLIGHT-HOLD`, reason `corpus:<ids>`); without Part 1 the
Security Target is written from the ASE elements of Part 3 alone; without
Part 2 the SFR identifiers stay provisional and cap `R-CORPUS` applies;
without Part 4 the ETR says that the vocabulary of the derived methods was
not checked against it.

## The work unit AVA_VAN.5-5

The CEM text has headings for 175 of the 176 work units of the EAL7
components. The heading of AVA_VAN.5-5 is missing from the published PDF
itself, not only from a conversion: on page 390 the text runs from work
unit AVA_VAN.5-4 to action AVA_VAN.5.4E, and the sentence "explained in
greater detail in B.2.1.-consideration if the evaluator determines" joins
the end of AVA_VAN.5-4 to the body of the missing work unit. The
denominator of the `cc-eal7` skill counts it, with the source
`CEM:2022-RECONSTRUCTED`. ADV_FSP.6, ADV_TDS.6, ATE_DPT.4 and ATE_IND.3
have no work units at all; the skill derives one per Part 3 element.

## Licence

Each document's notice grants a non-exclusive licence to use the text in
the evaluation of IT products, which `license` `public` records. That is
not a licence to redistribute: the texts stay out of git, and the skills
cite elements by identifier and paraphrase them.
