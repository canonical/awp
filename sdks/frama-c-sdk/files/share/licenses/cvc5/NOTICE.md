# CVC5 1.2.0 in frama-c-sdk

`cvc5` is the upstream `cvc5-Linux-<arch>-static-gpl.zip` release binary,
downloaded from
<https://github.com/cvc5/cvc5/releases/tag/cvc5-1.2.0> and verified against
its sha256 in `sdkcraft.yaml`. 1.2.0 is the last version Why3 1.8.2
recognises.

The binary is the `-static-gpl` build: it links CLN and GLPK, which are
GPL-3.0, so the combined work is under GPL-3.0. `COPYING` (shipped here) is
the cvc5 licence text from the release archive: the cvc5 source is under
the modified BSD license and its COPYING section "OPTIONAL GPLv3 libraries"
states that linking against those libraries makes the combined work GPLv3.
`GPL-3.0.txt` is the GNU General Public License version 3 text.
