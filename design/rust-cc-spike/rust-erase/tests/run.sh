#!/bin/sh
# The prototype's golden test: its output on the fixture is byte-equal to the committed files.
# usage: tests/run.sh <path to the built awp-rust-erase>
set -eu
B=$1; T=$(cd "$(dirname "$0")" && pwd); F=$T/../../fixture/src/lib.rs
"$B" deep-model "$F" Span Version Name Q WithOs Level Tagged Flag Maybe | cmp - "$T/fixture-deep-model.golden"
rc=0; "$B" deep-model "$F" Proj 2> "$T/.refusals" > /dev/null || rc=$?
[ "$rc" = 3 ] && sed "s#$F#../fixture/src/lib.rs#" "$T/.refusals" | cmp - "$T/fixture-refusals.golden"; rm -f "$T/.refusals"
echo "golden ok"
