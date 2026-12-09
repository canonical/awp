# The cc driver runs its code-blind sessions in a bubblewrap sandbox
# (config/skills/cleanroom-sl/references/barrier.md, *The sandbox*). Without
# bwrap the sessions still run, and no model of the campaign can be attested
# (cap R-SANDBOX). `bin/cc-actor.sh sandbox model-author`, run as the
# workshop user from the project root, says whether the sandbox can be built.
(
    set -eu
    command -v bwrap >/dev/null || apt-get install bubblewrap
    bwrap --version
)
