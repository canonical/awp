# Licensing

Back to the [README](../README.md).

auto-wp is GPL-3.0 ([`LICENSE`](../LICENSE)). The `frama-c-sdk` and `creusot`
SDKs **bundle Alt-Ergo 2.6.4 under the OCamlPro Non-Commercial Purpose
License**, which limits use to non-commercial purposes. Each SDK says so in
its description and ships the licence text. The questions to settle before
the SDKs are distributed are in
[`design/non-commercial-licence-alt-ergo.md`](../design/non-commercial-licence-alt-ergo.md).
Until they are answered, assume you need your own right to use Alt-Ergo, or
leave it out: `frama-c-sdk` also ships Z3, CVC5 and Coq, `creusot` Z3, CVC4
and CVC5. `./auto-wp.py --provers no-alt-ergo` generates a project whose tools
and skills do not call it ([provers.md](provers.md)); Alt-Ergo stays
installed in the SDK, and the option makes no legal claim.

CVC5 in `frama-c-sdk` is the upstream `static-gpl` release binary under
GPL-3.0 (the cvc5 source is BSD-3-Clause, but this build links CLN and
GLPK); its licence files are in `share/licenses/cvc5/`. Z3 is MIT.

The SDKs bundle third-party tools under their own licences; Alt-Ergo, in
`frama-c-sdk` and `creusot`, is for non-commercial use only
([`sdks/README.md`](../sdks/README.md)). The documents
of `specs/` are not in git: NIST publications are US Government works;
ISO/IEC 19790 and 24759 are licensed per licensee ([`specs/README.md`](../specs/README.md)).
Neither are those of `cc-specs/`, the CC:2022 texts of the Common Criteria
portal ([`cc-specs/README.md`](../cc-specs/README.md)).
