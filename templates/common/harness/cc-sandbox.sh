# The packages of the cc driver.
#
# bubblewrap: the code-blind sessions run in a bubblewrap sandbox
# (config/skills/cleanroom-sl/references/barrier.md, *The sandbox*). Without
# bwrap the sessions still run, and no model of the campaign can be attested
# (cap R-SANDBOX). `bin/cc-actor.sh sandbox model-author`, run as the
# workshop user from the project root, says whether the sandbox can be built.
#
# universal-ctags: phase 1 of /cc lists the functions of the scope
# mechanically (config/commands/cc.md, `ctags -x --languages=C ... -R`), the
# list rule C-O3 checks the outline against. Another ctags (Emacs's) prints
# nothing, so Universal Ctags is checked by name.
(
    set -eu
    command -v bwrap >/dev/null || apt-get install bubblewrap
    bwrap --version
    ctags --version 2>/dev/null | grep -q "Universal Ctags" || apt-get install universal-ctags
    ctags --version | head -n 1
)
