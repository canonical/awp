# auto-wp — test targets (see design/tests.md).
#
# Levels 1 and 2 are run by `make test` and `make test-l2`. Levels 3 and 4
# (provision, smoke, workspace, acceptance) take hours and need a Claude
# token; they have targets but are never run by `test` or `test-l2`.

SHELL := /bin/bash
.SHELLFLAGS := -o pipefail -c
.DEFAULT_GOAL := help

PYTHON ?= python3
OUT    := tests/out
# Parallel jobs of `make test` (default: the CPUs make may run on).
JOBS   ?= $(shell $(PYTHON) -c 'import os; print(len(os.sched_getaffinity(0)))' 2>/dev/null || echo 2)
# SHARD=K/N runs the K-th of N disjoint parts of level 1 (tests/parallel.py); CI
# spreads one run over N machines. The SDK MCP tests run in part 1 only.
SHARD  ?= 1/1
# The linters; CI installs the versions of tests/requirements-lint.txt.
SHELLCHECK ?= shellcheck
RUFF       ?= ruff
MYPY       ?= mypy
# What mypy checks (mypy.ini): the generator, the two helpers of the level-1
# tests and the three MCP adapters of the SDKs. auto-wp.py is given as a path:
# its name is not a module name.
MYPY_FILES := auto-wp.py tests/hermetic.py tests/parallel.py \
              sdks/frama-c-sdk/mcp/framac_mcp sdks/creusot/mcp/creusot_mcp sdks/rocq/mcp/rocq_mcp
# The generator of the cbits proofs over Z (design/wp-cbits-mask-partition.md).
MYPY_FILES += templates/c/tools/frama-c-patches/wp-cbits-bound-lemmas/zcheck-gen.py
# 1: check-scripts fails, instead of skipping, when shellcheck is missing (CI).
REQUIRE_SHELLCHECK ?= 0
STAMP   = $(shell date -u +%Y%m%d-%H%M%S)

# The scripts of the cc driver and the found-issues lint are checked with the test scripts; the
# other template scripts are checked by tests/test_templates.py (bash -n).
CC_SCRIPTS := templates/common/tools/bin/cc-actor.sh templates/common/tools/bin/cc-lint.sh \
              templates/common/tools/bin/cc-model-check.sh templates/common/tools/bin/cc-approve.sh \
              templates/common/tools/bin/rocq-guard.sh templates/common/tools/bin/found-issues-lint.sh \
              templates/c/tools/bin/cc-baseline-verify.sh templates/c/tools/bin/cc-insert.sh templates/c/tools/bin/cc-pre-push.sh \
              templates/c/tools/bin/framac-identity.sh templates/c/tools/bin/framac-dialect.sh
SCRIPTS := $(wildcard bin/*.sh tests/lib/*.sh tests/c/*.sh tests/rust/*.sh sdks/*.sh sdks/*/prepare.sh) tests/format3-scope.sh templates/depth3/common/tools/bin/cc-corpus.sh $(CC_SCRIPTS)
# The cbits gate and the Coq check of its proofs over Z (design/wp-cbits-mask-partition.md).
SCRIPTS += templates/c/tools/frama-c-patches/wp-cbits-bound-lemmas/coqwp-gate.sh sdks/frama-c-sdk/tests/cases/zcheck/zcheck-run.sh
# The creusot SDK's checks of its patched tree, and awp's Creusot patches.
SCRIPTS += sdks/creusot/ui-check.sh sdks/creusot/trusted-list.sh \
	templates/rust/tools/creusot-patches/apply.sh
# The installers and their release side (design/easy-install.md §9.2).
SCRIPTS += install/render.sh install/install.sh.in tests/install/vm-test.sh

.PHONY: help test test-l2 test-c-l2 test-rust-l2 test-preflight test-provers check-scripts lint e2e sdk-check-tools \
        provision-c provision-rust identity-c smoke-c smoke-c-gzip smoke-c-gzip-ws smoke-c-mbedtls smoke-c-mbedtls-ws \
        smoke-rust sudo-rs-rust sudo-rs-rust-ws workspace-rust \
        sdk-lean sdk-rocq sdk-framac sdk-creusot test-sdks clean clean-lxc

help: ## Show this help
	@echo "auto-wp test targets:"
	@grep -E '^[a-zA-Z0-9_-]+:.*## ' $(MAKEFILE_LIST) \
	    | awk -F':.*## ' '{ printf "  %-16s %s\n", $$1, $$2 }'
	@echo "Logs go to $(OUT)/. KEEP=1 keeps level-2+ containers."

$(OUT):
	@mkdir -p $(OUT)

test: | $(OUT) ## Level 1: program and template tests on the host (minutes; JOBS=n)
	@# The test classes run in JOBS processes, each in a scrubbed environment
	@# (tests/hermetic.py); `python -m unittest discover -s tests` runs them in one.
	$(PYTHON) tests/parallel.py -v -j $(JOBS) --shard $(SHARD) 2>&1 | tee $(OUT)/level1-$(STAMP).log
	@# The unit tests of the three MCP adapters of the SDKs (standard library only), in part 1.
	@case "$(SHARD)" in 1/*) ;; *) exit 0 ;; esac; \
	for d in frama-c-sdk creusot rocq; do \
	    echo "== sdks/$$d/tests/mcp"; \
	    (cd sdks/$$d && $(PYTHON) -m unittest discover -s tests/mcp -q) || exit 1; \
	done 2>&1 | tee -a $(OUT)/level1-$(STAMP).log

test-l2: ## Level 2: C and Rust install tests in fresh LXD containers (minutes)
	@rc=0; \
	$(MAKE) --no-print-directory test-c-l2 || rc=1; \
	$(MAKE) --no-print-directory test-rust-l2 || rc=1; \
	exit $$rc

test-c-l2: | $(OUT) ## Level 2, C: tests/c/install-test.sh
	tests/c/install-test.sh 2>&1 | tee $(OUT)/c-install-$(STAMP).log

.PHONY: test-install-l2
test-install-l2: | $(OUT) ## Level 2, by hand: install.sh in fresh LXD VMs, to a ready workshop (design/easy-install.md 9.4)
	tests/install/vm-test.sh 2>&1 | tee $(OUT)/install-l2-$(STAMP).log

.PHONY: test-c-mount-l2
test-c-mount-l2: | $(OUT) ## Level 2, C: bin/launch_lxc.sh and its mounted project (by hand, minutes)
	tests/c/mount-test.sh 2>&1 | tee $(OUT)/c-mount-$(STAMP).log

test-rust-l2: | $(OUT) ## Level 2, Rust: tests/rust/install-test.sh
	tests/rust/install-test.sh 2>&1 | tee $(OUT)/rust-install-$(STAMP).log

test-preflight: | $(OUT) ## Level 2, host: bin/preflight.sh against the real LXD, Workshop and Store (a minute)
	tests/c/preflight-test.sh 2>&1 | tee $(OUT)/preflight-$(STAMP).log

test-provers: | $(OUT) ## Level 2, Workshop: --provers no-alt-ergo with the SDK's Frama-C (minutes, no token)
	tests/c/provers-test.sh 2>&1 | tee $(OUT)/provers-$(STAMP).log

check-scripts: ## bash -n on every script, shellcheck (if installed), modes
	@rc=0; \
	for f in $(SCRIPTS); do \
	    if bash -n "$$f"; then echo "ok    bash -n $$f"; else echo "FAIL  bash -n $$f"; rc=1; fi; \
	    if [ ! -x "$$f" ]; then echo "FAIL  not executable: $$f"; rc=1; fi; \
	done; \
	if command -v $(SHELLCHECK) >/dev/null; then \
	    $(SHELLCHECK) -x -S warning $(SCRIPTS) && echo "ok    shellcheck" || rc=1; \
	elif [ "$(REQUIRE_SHELLCHECK)" = 1 ]; then echo "FAIL  shellcheck (not installed)"; rc=1; \
	else echo "skip  shellcheck (not installed)"; fi; \
	$(PYTHON) -m py_compile tests/*.py \
	    && echo "ok    py_compile tests/*.py" || rc=1; \
	exit $$rc

e2e: ## End-to-end: a generated project proves tests/e2e/sum.c, its mutants are refuted (docker/podman/bwrap)
	tests/e2e/run.sh

lint: check-scripts ## check-scripts, then ruff (ruff.toml) and mypy (mypy.ini) on the Python code
	@command -v $(RUFF) >/dev/null || { echo "FAIL  ruff not installed (python3 -m pip install -r tests/requirements-lint.txt)"; exit 1; }
	$(RUFF) check . && echo "ok    ruff"
	@command -v $(MYPY) >/dev/null || { echo "FAIL  mypy not installed (python3 -m pip install -r tests/requirements-lint.txt)"; exit 1; }
	$(MYPY) $(MYPY_FILES) && echo "ok    mypy"

# --- levels 3 and 4: by hand only (hours; need a Claude token) -------------

provision-c: | $(OUT) ## Build autowp-c-base (hours)
	tests/c/provision.sh 2>&1 | tee $(OUT)/c-provision-$(STAMP).log

provision-rust: | $(OUT) ## Build autowp-rust-base (hours)
	tests/rust/provision.sh 2>&1 | tee $(OUT)/rust-provision-$(STAMP).log

smoke-c: | $(OUT) ## Level 3, C: 3-hour /time-loop run (token)
	tests/c/smoke-test.sh 2>&1 | tee $(OUT)/c-smoke-$(STAMP).log

smoke-c-gzip: | $(OUT) ## Level 3, C: /time-loop run on gzip 1.9, 96 h by default (GZIP_HOURS) (token)
	tests/c/gzip-test.sh 2>&1 | tee $(OUT)/c-gzip-$(STAMP).log

smoke-c-gzip-ws: | $(OUT) ## Level 3, C: the gzip run in a generated project's workshop (token)
	WORKSHOP=1 tests/c/gzip-test.sh 2>&1 | tee $(OUT)/c-gzip-ws-$(STAMP).log

smoke-c-mbedtls: | $(OUT) ## Level 3, C: a fips `/time-loop mbedtls` campaign on Mbed TLS (level 4, 96 h, token)
	tests/c/mbed-tls-test.sh 2>&1 | tee $(OUT)/c-mbedtls-$(STAMP).log

smoke-c-mbedtls-ws: | $(OUT) ## Level 3, C: the mbedtls fips campaign in a generated project's workshop (token)
	WORKSHOP=1 tests/c/mbed-tls-test.sh 2>&1 | tee $(OUT)/c-mbedtls-ws-$(STAMP).log

identity-c: | $(OUT) ## Level 3, C: C3.I, the cc driver's tool-identity gate (minutes, no token)
	tests/c/identity-test.sh 2>&1 | tee $(OUT)/c-identity-$(STAMP).log

sudo-rs-rust: | $(OUT) ## Level 3, Rust: a Creusot campaign on sudo-rs (token)
	tests/rust/sudo-rs-test.sh 2>&1 | tee $(OUT)/rust-sudo-rs-$(STAMP).log

sudo-rs-rust-ws: | $(OUT) ## Level 3, Rust: the sudo-rs campaign in a generated project's workshop (token)
	WORKSHOP=1 tests/rust/sudo-rs-test.sh 2>&1 | tee $(OUT)/rust-sudo-rs-ws-$(STAMP).log

workspace-rust: | $(OUT) ## Level 3, Rust: why3find.json workspace cases A-H
	tests/rust/workspace-test.sh 2>&1 | tee $(OUT)/rust-workspace-$(STAMP).log

smoke-rust: | $(OUT) ## Level 3, Rust: creusot-launch smoke test (token)
	tests/rust/smoke-test.sh 2>&1 | tee $(OUT)/rust-smoke-$(STAMP).log

# --- Workshop SDKs (design/workshop-autowp-c-base-spec.md) ------------------------
# Each target runs sdks/build-sdk.sh. On a host it packs the SDK with
# `sdkcraft try` and runs sdks/test-sdk.sh on a throwaway workshop (needs
# sdkcraft, workshop and LXD 6.8+). Inside a container (a workshop), where
# sdkcraft's nested build container cannot start snapd, it packs in place
# with `sdkcraft pack --destructive-mode` for that container's platform into
# tests/out/sdks/, and does not test. Not run by `test`.

# Stops before packing when sdkcraft, or on a host LXD, is missing, and says
# in green how to install each one that is.
sdk-check-tools:
	@missing=0; \
	if systemd-detect-virt --container --quiet 2>/dev/null || [ -e /dev/.lxc ]; then \
	    :; \
	elif ! command -v lxd >/dev/null 2>&1 && ! snap list lxd >/dev/null 2>&1; then \
	    printf '\033[32mLXD is not installed. Install it with: sudo snap install --channel=6/stable lxd\033[0m\n' >&2; \
	    missing=1; \
	fi; \
	if ! command -v sdkcraft >/dev/null 2>&1; then \
	    printf '\033[32msdkcraft is not installed. Install it with: sudo snap install --classic sdkcraft\033[0m\n' >&2; \
	    missing=1; \
	fi; \
	exit $$missing

sdk-lean: sdk-check-tools | $(OUT) ## Pack and test the lean SDK
	sdks/build-sdk.sh lean $(OUT)/sdk-lean-$(STAMP).log

sdk-rocq: sdk-check-tools | $(OUT) ## Pack and test the rocq SDK (about an hour)
	sdks/build-sdk.sh rocq $(OUT)/sdk-rocq-$(STAMP).log

sdk-framac: sdk-check-tools | $(OUT) ## Pack and test the frama-c-sdk SDK (hours)
	sdks/frama-c-sdk/prepare.sh
	sdks/build-sdk.sh frama-c-sdk $(OUT)/sdk-framac-$(STAMP).log

sdk-creusot: sdk-check-tools | $(OUT) ## Pack and test the creusot SDK (hours)
	sdks/creusot/prepare.sh
	sdks/build-sdk.sh creusot $(OUT)/sdk-creusot-$(STAMP).log

test-sdks: | $(OUT) ## Test the four tried SDKs together in one workshop
	sdks/test-sdk.sh frama-c-sdk rocq lean creusot 2>&1 | tee $(OUT)/sdks-$(STAMP).log

# --- cleanup ---------------------------------------------------------------

clean: ## Remove temporary files (never sources or LXD objects)
	@removed=$$( { \
	    find . -path ./.git -prune -o -type d -name __pycache__ -print; \
	    find . -path ./.git -prune -o -type f \( -name '*.pyc' -o -name '*.pyo' -o -name '*~' \) -print; \
	    [ -e $(OUT) ] && echo ./$(OUT); \
	} | sort -u ); \
	if [ -n "$$removed" ]; then \
	    echo "$$removed" | sed 's/^/removing /'; \
	    echo "$$removed" | xargs -d '\n' rm -rf --; \
	else echo "nothing to clean"; fi

clean-lxc: ## Delete leftover test containers autowp-* (not the base containers)
	@for c in $$(lxc list --format csv -c n); do \
	    case "$$c" in \
	        autowp-c-base|autowp-rust-base) echo "keeping $$c" ;; \
	        autowp-*) echo "deleting $$c"; lxc delete --force "$$c" ;; \
	    esac; \
	done
