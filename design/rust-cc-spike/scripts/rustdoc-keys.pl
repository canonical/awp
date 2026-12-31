#!/usr/bin/perl
# S10: read a rustdoc JSON file; print its format_version, the keys of §4.2 (rustdoc's path with
# the generic arguments of the trait and the type: `m::f`, `m::Type::method`,
# `<m::Type<A> as m::Trait<B>>::method`) of every function and method with a body, the
# derived impls' methods apart, and the duplicate keys. Prototype of rust-functions.sh's key.
use strict; use warnings; use JSON::PP;
my ($file, $outdir) = @ARGV;
open my $fh, '<', $file or die "$file: $!"; local $/; my $j = decode_json(<$fh>); close $fh;
my $idx = $j->{index};
my $root = $j->{root};
sub inner { my ($it) = @_; my ($k) = keys %{$it->{inner}}; return ($k, $it->{inner}{$k}); }
sub args {
  my ($a) = @_; return '' unless $a && ref $a eq 'HASH';
  my $ab = $a->{angle_bracketed} or return '';
  my @x;
  for my $g (@{$ab->{args} || []}) {
    if (exists $g->{type}) { push @x, ty($g->{type}) }
    elsif (exists $g->{lifetime}) { push @x, $g->{lifetime} }
    elsif (exists $g->{const}) { push @x, ($g->{const}{expr} // '?') }
    else { push @x, '_' }
  }
  for my $c (@{$ab->{constraints} || []}) { push @x, ($c->{name} // '?') . '=' . (ref $c->{binding} eq 'HASH' && $c->{binding}{equality} && $c->{binding}{equality}{type} ? ty($c->{binding}{equality}{type}) : '?') }
  return @x ? '<' . join(', ', @x) . '>' : '';
}
# a local item's full path from the `paths` table, else the path as written
sub path {
  my ($p) = @_; my $name = $p->{path} // $p->{name} // '?';
  my $e = defined $p->{id} ? $j->{paths}{$p->{id}} : undef;
  $name = join('::', @{$e->{path}}) if $e && ($e->{crate_id} // -1) == 0 && $e->{path};
  return $name . args($p->{args});
}
sub ty {
  my ($t) = @_; return '?' unless ref $t eq 'HASH';
  my ($k) = keys %$t; my $v = $t->{$k};
  return path($v) if $k eq 'resolved_path';
  return $v if $k eq 'generic' || $k eq 'primitive';
  return '&' . ($v->{is_mutable} ? 'mut ' : '') . ty($v->{type}) if $k eq 'borrowed_ref';
  return '[' . ty($v) . ']' if $k eq 'slice';
  return '[' . ty($v->{type}) . '; ' . ($v->{len} // '?') . ']' if $k eq 'array';
  return '(' . join(', ', map { ty($_) } @$v) . ')' if $k eq 'tuple';
  return '*' . ($v->{is_mutable} ? 'mut ' : 'const ') . ty($v->{type}) if $k eq 'raw_pointer';
  return '<' . ty($v->{self_type}) . ($v->{trait} ? ' as ' . path($v->{trait}) : '') . '>::' . $v->{name} if $k eq 'qualified_path';
  return 'dyn ' . join(' + ', map { path($_->{trait}) } @{$v->{traits} || []}) if $k eq 'dyn_trait';
  return 'impl ?' if $k eq 'impl_trait';
  return $k;
}
my (@keys, @derived, %seen);
sub walk_mod {
  my ($id, $prefix) = @_;
  my $it = $idx->{$id} or return; my ($k, $m) = inner($it);
  return unless $k eq 'module';
  for my $c (@{$m->{items} || []}) {
    my $ci = $idx->{$c} or next; my ($ck, $cv) = inner($ci);
    if ($ck eq 'module') { walk_mod($c, $prefix . '::' . $ci->{name}) }
    elsif ($ck eq 'function') { emit($ci, $cv, "$prefix\::$ci->{name}", 0) if $cv->{has_body} }
    elsif ($ck eq 'trait') {   # provided methods: the trait's own bodies
      for my $mi (@{$cv->{items} || []}) { my $mit = $idx->{$mi} or next; my ($mk, $mv) = inner($mit);
        emit($mit, $mv, "$prefix\::$ci->{name}\::$mit->{name}", 0) if $mk eq 'function' && $mv->{has_body} }
    }
  }
}
sub emit {
  my ($it, $f, $key, $der) = @_;
  my $sp = $it->{span} || {}; my $loc = ($sp->{filename} // '?') . ':' . (($sp->{begin} || [0])->[0]) . '-' . (($sp->{end} || [0])->[0]);
  if ($der) { push @derived, "$key\t$loc"; return }
  push @keys, "$key\t$loc"; $seen{$key}++;
}
walk_mod($root, $idx->{$root}{name});
# impls are not items of their module in rustdoc JSON (a type lists them): take every impl of
# the crate from the index, its self type and trait named by their full paths
for my $id (sort keys %$idx) {
  my $ci = $idx->{$id}; next unless ($ci->{crate_id} // -1) == 0;
  my ($ck, $cv) = inner($ci); next unless $ck eq 'impl';
  next if $cv->{is_synthetic} || $cv->{blanket_impl};
  my $self = ty($cv->{for});
  my $der = JSON::PP->new->canonical->encode($ci->{attrs} || []) =~ /automatically_derived/ ? 1 : 0;
  my $head = $cv->{trait} ? '<' . $self . ' as ' . path($cv->{trait}) . '>' : $self;
  for my $mi (@{$cv->{items} || []}) {
    my $mit = $idx->{$mi} or next; my ($mk, $mv) = inner($mit);
    emit($mit, $mv, "$head\::$mit->{name}", $der) if $mk eq 'function' && $mv->{has_body};
  }
}
my @dups = sort grep { $seen{$_} > 1 } keys %seen;
open my $o, '>', "$outdir/functions.spans.tsv"; print $o "$_\n" for sort @keys; close $o;
open $o, '>', "$outdir/functions-excluded.txt"; print $o "$_\tderived\n" for sort @derived; close $o;
open $o, '>', "$outdir/duplicates.txt"; print $o "$_\t$seen{$_}\n" for @dups; close $o;
my $sud = grep { /\tsrc\/sudoers\// } @keys;
print "format_version=$j->{format_version}\nkeys=" . scalar(@keys) . "\nkeys-src-sudoers=$sud\nderived-methods=" . scalar(@derived) . "\nduplicate-keys=" . scalar(@dups) . "\n";
