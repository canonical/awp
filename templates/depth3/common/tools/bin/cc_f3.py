"""Depth format 3 of the cc driver: the format-3 code of the shared scripts.

Only a project generated with `auto-wp.py --depth-format 3` holds this file.
The loader of bin/cc-lint.sh, bin/cc-actor.sh, bin/cc-model-check.sh and
bin/cc-approve.sh reads it at the skill pin, never from the work tree, and
runs it in a fresh namespace: it sees the standard library and the one object
`api` each hook is given (the names of F3_API_NAMES in the loader, plus
`pin`, `pin_text` and `f3_import`), and nothing else of the base program.

Revision 2 (templates/depth3/revisions.tsv): format 3 is being built. No
code-blind role is ready, and the project is not complete, so:
- `bin/cc-lint.sh --state` prints `depth-revision:`, `format-incomplete:` and
  `format-3:` after `depth-format:`;
- `bin/cc-lint.sh --audit` fails `format-incomplete`, so no model is
  promoted;
- `bin/cc-actor.sh start` refuses every role with `format-incomplete`.

Revision 3 adds the leak filter, the candidates and rules C-S3, C-S4 and
C-S7 to the corpus. Revision 2 adds the corpus (bin/cc_f3_corpus.py): `bin/cc-corpus.sh`, whose
commands run through `bin/cc-lint.sh --f3-corpus`, and `bin/cc-lint.sh
--corpus PREFIX` (rules C-S0 to C-S2); and the profile key
`depth_format_revision` of toe.json, compared with the pin (C-C0).
"""

import re
import sys

REVISION_MARKER = "config/skills/cleanroom-sl/references/depth-format-3-revision"
# The code-blind roles `bin/cc-actor.sh start` accepts (its ROLES), and the two
# system sessions: the keys of FORMAT3_READY are taken from these.
FORMAT3_ROLES = ("screener", "intent-author", "model-author", "model-auditor", "intent-reviewer",
                 "model-author --systems", "model-auditor --systems")
# Role -> the revision from which its format-3 prompts are all in the pin.
FORMAT3_READY = {}
# The revision at which format 3 is complete; None while it is being built. A
# project is complete when its pinned revision is at or above it.
FORMAT3_COMPLETE = None


def depth_revision(api):
    """(revision, reason): the integer of the revision marker at the pin, or None."""
    t = api.pin_text(REVISION_MARKER)
    if t is None:
        return None, f"pin {api.pin[:12]} has no depth-format-3-revision"
    if not re.fullmatch(r"[1-9][0-9]{0,3}", t):
        return None, f"pin {api.pin[:12]} has a depth-format-3-revision that is not a positive integer"
    return int(t), f"pin {api.pin[:12]}"


def ready(role, rev):
    need = FORMAT3_READY.get(role)
    return rev is not None and need is not None and rev >= need


def complete(rev):
    return rev is not None and FORMAT3_COMPLETE is not None and rev >= FORMAT3_COMPLETE


def state(api, prefix):
    """The lines of `--state` that follow `depth-format:`."""
    rev, why = depth_revision(api)
    shown = rev if rev is not None else "unknown"
    print(f"depth-revision: {shown} ({why})")
    print(f"format-incomplete: {', '.join(r for r in FORMAT3_ROLES if not ready(r, rev)) or '-'}")
    print(f"format-3: {'complete' if complete(rev) else 'incomplete'} (revision {shown})")


def audit(api, prefix):
    """The promotion gate: no model of a project that is not complete."""
    rev, why = depth_revision(api)
    if not complete(rev):
        print(f"FAIL format-incomplete depth format 3 is not complete at revision "
              f"{rev if rev is not None else 'unknown'} ({why}): no model of this campaign is promoted")
        sys.exit(1)


def start(api, prefix, role, systems):
    """No session of a role that is not ready at the pinned revision."""
    rev, why = depth_revision(api)
    key = f"{role} --systems" if systems else role
    if not ready(key, rev):
        api.die(f"format-incomplete: the campaign {prefix} is of depth format 3 at revision "
                f"{rev if rev is not None else 'unknown'} ({why}), and depth format 3 is not ready for {key} "
                "in that revision: no session is started. For a campaign now, generate a new project with "
                "`auto-wp.py --driver cc --depth-format 2`", 1)


def main(api, argv):
    """The modes of bin/cc-lint.sh that format 3 adds; any other returns."""
    if argv[:1] in (["--corpus"], ["--f3-corpus"]):
        api.f3_import("cc_f3_corpus").main(api, argv)


def profile(api, prefix, toe, out):
    """C-C0 of the profile key depth_format_revision: pasted from the
    `depth-revision:` line of --state, and equal to the pin's whenever the
    profile says format 3."""
    if toe.get("depth_format") != 3:
        return out
    rev, why = depth_revision(api)
    v = toe.get("depth_format_revision")
    if v != rev:
        return out + [f"toe.json: depth_format_revision is {v!r} while the skill pin gives "
                      f"{rev if rev is not None else 'unknown'} ({why}; bin/cc-lint.sh --state)"]
    return out
