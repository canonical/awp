#!/bin/sh
# P5 (a `&str` valtree constant) and SudoString's model (b) (decisions of 2026-12-31).
. "$(dirname "$0")/lib.sh"
begin s-str
crate str "$HERE/checks/s-str.rs"; run str
crate bytes "$HERE/checks/s-str-bytes.rs"; run bytes --only coma
crate sudostring "$HERE/checks/s-sudostring.rs"; run sudostring
# the same with a model that keeps the NUL (`self.inner@`): `include_ok` must fail then
crate sudostring-nul "$HERE/checks/s-sudostring.rs"
sed -i 's/self.inner@.subsequence(0, self.inner@.len() - 1)/self.inner@/' "$WORK/s-str/sudostring-nul/src/lib.rs"
run sudostring-nul
g() { grep -o 'Goal Coma\.vc_[A-Za-z0-9_]*: ✘' "$OUT/s-str/$1.log" | sed 's/Goal Coma\.//; s/: ✘//' | sort -u | tr '\n' ' ' | sed 's/ $//'; }
[ "$(g str)" = "vc_is_all_claim vc_kind_claim" ] && echo "str failed-goals-as-expected" >> "$OUT/s-str/summary.txt" || echo "str UNEXPECTED: $(g str)" >> "$OUT/s-str/summary.txt"
grep -q "Unsupported constant expression\|Unsupported projection" "$OUT/s-str/bytes.log" && echo "bytes still-refused-as-expected" >> "$OUT/s-str/summary.txt" || echo "bytes UNEXPECTED" >> "$OUT/s-str/summary.txt"
[ "$(g sudostring)" = "vc_eq_SudoString vc_include_wrong vc_is_inc_claim" ] && echo "sudostring failed-goals-as-expected" >> "$OUT/s-str/summary.txt" || echo "sudostring UNEXPECTED: $(g sudostring)" >> "$OUT/s-str/summary.txt"
[ "$(g sudostring-nul)" = "vc_include_ok vc_include_wrong vc_is_inc_claim" ] && echo "sudostring-nul failed-goals-as-expected" >> "$OUT/s-str/summary.txt" || echo "sudostring-nul UNEXPECTED: $(g sudostring-nul)" >> "$OUT/s-str/summary.txt"
for f in is_all eq_all; do c=$(find "$WORK/s-str/str/verif" -name "$f.coma" | head -1); [ -n "$c" ] && cp "$c" "$OUT/s-str/$f.coma" && grep -c '"ALL"' "$c" | sed "s/^/$f-string-constant-occurrences=/" >> "$OUT/s-str/summary.txt"; done
echo "sudostring failed: $(g sudostring)" >> "$OUT/s-str/summary.txt"
echo "sudostring-nul failed: $(g sudostring-nul)" >> "$OUT/s-str/summary.txt"
cat "$OUT/s-str/summary.txt"
