# CVC4 1.8 in the creusot SDK (amd64 only)

The SDK ships CVC4 1.8 as the binary Creusot's installer downloads at the
pinned commit (`cvc4-1.8-x86_64-linux-opt` of the CVC4-archived releases,
sha256 `d38a79cf984592785eda41ec888d94ca107ac1f13058740238041e28c8472e51`).
That release is a bare binary with no licence file, so `COPYING` here is the
file of CVC4's source tag `1.8`
(`https://raw.githubusercontent.com/CVC4/CVC4-archived/1.8/COPYING`, sha256
`e36e9ab422f18555f6b8b58385e37b0b83380194d7ff4d8bf3486626787b6f33`): CVC4 is
distributed under the modified BSD licence. Its `COPYING` says that a build
configured with the optional GPL libraries (CLN, GLPK, Readline) is covered by
the GPL-3.0, and that the default build links none; whether this release
binary was built with them is not stated by the release.

The arm64 SDK ships no CVC4 (no arm64 build exists).
