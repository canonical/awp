#!/bin/sh
# S11: the lock and feature comparison of §4.3 on sudo-rs: after the one Cargo.toml line, no
# pristine Cargo.lock entry and no pristine package's feature set changes.
. "$(dirname "$0")/lib.sh"
begin s11
d=$WORK/s11/sudo-rs; rm -rf "$d"; mkdir -p "$WORK/s11"; cp -a "$WORK/sudo-rs" "$d"; rm -rf "$d/target"
cp "$d/Cargo.lock" "$OUT/s11/pristine.lock"
(cd "$d" && cargo tree -e features --prefix none -f '{p} {f}' | sort -u) > "$OUT/s11/features-pristine.txt" 2> "$OUT/s11/tree-pristine.err" || true
(cd "$d" && cargo add --quiet creusot-std --path "$WORK/creusot/creusot-std")
(cd "$d" && cargo metadata --format-version 1 > /dev/null) 2> "$OUT/s11/metadata.err" || true
cp "$d/Cargo.lock" "$OUT/s11/patched.lock"
(cd "$d" && cargo tree -e features --prefix none -f '{p} {f}' | sort -u) > "$OUT/s11/features-patched.txt" 2> "$OUT/s11/tree-patched.err" || true
perl -e '
  sub blocks { my ($f) = @_; open my $h, "<", $f or die; local $/; my $t = <$h>; my %b;
    for my $p (split /\n(?=\[\[package\]\])/, $t) { next unless $p =~ /^\[\[package\]\]/;
      my ($n) = $p =~ /^name = "([^"]+)"/m; my ($v) = $p =~ /^version = "([^"]+)"/m; $p =~ s/\s+$//; $b{"$n $v"} = $p } \%b }
  my ($a, $b) = (blocks($ARGV[0]), blocks($ARGV[1]));
  my @changed = grep { exists $b->{$_} && $b->{$_} ne $a->{$_} } sort keys %$a;
  my @gone = grep { !exists $b->{$_} } sort keys %$a;
  my @new = grep { !exists $a->{$_} } sort keys %$b;
  print "lock-pristine-entries=", scalar(keys %$a), "\nlock-changed=", scalar(@changed), " @changed\nlock-removed=", scalar(@gone), " @gone\nlock-added=", scalar(@new), " @new\n";
' "$OUT/s11/pristine.lock" "$OUT/s11/patched.lock" >> "$OUT/s11/summary.txt"
comm -23 "$OUT/s11/features-pristine.txt" "$OUT/s11/features-patched.txt" > "$OUT/s11/features-lost.txt"
comm -13 "$OUT/s11/features-pristine.txt" "$OUT/s11/features-patched.txt" > "$OUT/s11/features-gained.txt"
echo "features-lost=$(wc -l < "$OUT/s11/features-lost.txt") features-gained=$(wc -l < "$OUT/s11/features-gained.txt")" >> "$OUT/s11/summary.txt"
cat "$OUT/s11/summary.txt"
