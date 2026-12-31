#!/bin/sh
# S10: rustdoc's format_version for the pin's nightly; whether derived methods are listed; key
# uniqueness on sudo-rs (the keys of §4.2, built by rustdoc-keys.pl from the JSON).
. "$(dirname "$0")/lib.sh"
begin s10
TC=$(sed -n 's/^channel *= *"\(.*\)"/\1/p' "$WORK/creusot/rust-toolchain")
d=$WORK/s10/sudo-rs; rm -rf "$d"; mkdir -p "$WORK/s10"; cp -a "$WORK/sudo-rs" "$d"; rm -rf "$d/target"
rc=0
(cd "$d" && cargo "+$TC" rustdoc --lib -- --document-private-items -Z unstable-options --output-format json) \
  > "$OUT/s10/rustdoc.log" 2>&1 || rc=$?
echo "rustdoc rc=$rc toolchain=$TC" >> "$OUT/s10/summary.txt"
J=$d/target/doc/sudo_rs.json
if [ -f "$J" ]; then
  sha256sum "$J" > "$OUT/s10/json.sha256"; gzip -c "$J" > "$OUT/s10/sudo_rs.json.gz"
  perl "$HERE/scripts/rustdoc-keys.pl" "$J" "$OUT/s10" >> "$OUT/s10/summary.txt" 2> "$OUT/s10/keys.err" || echo "keys rc=$?" >> "$OUT/s10/summary.txt"
fi
cat "$OUT/s10/summary.txt"
