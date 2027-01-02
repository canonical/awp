# The depth-format-3 fixture (`depth3`)

A small target, `toyguard`, for the rules of depth format 3. Revision 2 uses
its tree and its corpus for the corpus step (`bin/cc-corpus.sh`); later
revisions add its intent, its model and the canary rows of their rules.

- `tree/`: the pristine tree. `MAINTAINERS` has one entry whose `F:` pattern
  matches the scope `toyguard/`, with a `W:` line (the project's site) and
  the lines of the kinds that are never read (`B:`, `T:`, `C:`).
  `toyguard/README.md` names the target and links two pages of the site and
  a repository root (a refused seed); `Documentation/lsm.rst` does not name
  the target but is named by path in the README (one level of links).
- `corpus/`: the documents as a web archive would serve them: the site's
  home page (which links the policy page under its path and the project's
  wiki), the policy page, and `wiki/` the Markdown pages of the wiki
  repository. The tests serve them from a local archive and a local git
  repository.
