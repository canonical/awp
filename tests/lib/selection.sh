#!/usr/bin/env bash
# Shared, fail-closed selection before any container or credential operation.
HARNESS=${HARNESS:-claude}
HARNESS_CREDENTIAL=${HARNESS_CREDENTIAL:-file}
# AUTOWP_HARNESS_SCOPE=install (set by tests/c/install-test.sh before it
# sources lib/lxc.sh; lib/harness.sh, lib/secret.sh and lib/workshop.sh clear
# it) admits copilot for the level-2 install checks, which start no session
# and move no credential.
case $HARNESS in
    claude|opencode|agy) ;;
    copilot) [ "${AUTOWP_HARNESS_SCOPE:-}" = install ] ||
        { echo "ERROR: HARNESS=$HARNESS: unknown harness (the container tests run claude, opencode or agy; campaigns under copilot are gated, design/choose-harness.md; tests/c/install-test.sh accepts copilot)" >&2; exit 2; } ;;
    *) echo "ERROR: HARNESS=$HARNESS: unknown harness (the container tests run claude, opencode or agy; campaigns under copilot are gated, design/choose-harness.md)" >&2; exit 2 ;;
esac
case $HARNESS_CREDENTIAL in
    file) ;;
    persisted) echo "ERROR: persisted credentials require the unverified Route A connection flow" >&2; exit 2 ;;
    *) echo "ERROR: HARNESS_CREDENTIAL=$HARNESS_CREDENTIAL: unknown credential mode" >&2; exit 2 ;;
esac
if [ "$HARNESS" = opencode ] &&
   ! [[ ${AUTOWP_OPENCODE_KEY_ENV:-ANTHROPIC_API_KEY} =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]]; then
    echo "ERROR: AUTOWP_OPENCODE_KEY_ENV must be an environment variable name" >&2
    exit 2
fi
