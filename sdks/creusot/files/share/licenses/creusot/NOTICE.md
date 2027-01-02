# Creusot in this SDK: modified

Creusot (https://github.com/creusot-rs/creusot) is licensed under the GNU
Lesser General Public License, version 2.1 or later; its licence text is
`LICENSE` in this directory, copied from the source tree.

This SDK ships a **modified** Creusot. Its source tree is in the SDK, at
`/opt/creusot/src/creusot`: Creusot's commit
`d58c6ef13673db600733aa44a0baf1eb4af5b9e9` with the patches below applied,
in this order. The cargo-creusot, creusot-rustc and creusot-std of the SDK
are built from that tree.

| Patch | sha256 | Changed |
|---|---|---|
| `0001-derived-comparison-bounds.patch` | `2c993e7822f2771f9139c5a1a71e7175eaed1e16967dfd6ff637d8744f21f6bc` | 2027-01-02 |
| `0002-creusot-std-osstring-deep-model.patch` | `1125e85f030a6b0007e8820fb5cedcb5a7db0e9498ef5a166886132421ca64b9` | 2026-12-31 |
| `0003-dyn-fn-opaque.patch` | `e5b02af1d0357308a5a14b374960940d1884bd3061b911e1c37f64f975e90a27` | 2026-12-31 |
| `0004-trusted-inherited-contract.patch` | `39b6bbb564bb47f5e859714526dd917c5c2f4e45ef7543fb3242dfdba6f62578` | 2026-12-31 |
| `0005-str-valtree-constant.patch` | `71f23017073fdec83736aa1e249171aab666a741604d8cb574a0f171c0f16a17` | 2026-12-31 |
| `0006-char-switch.patch` | `0a19d1faae0e25ed4a625b7dad97eef87ca473500ca5df5b8f7f84d3ce54ab23` | 2026-12-31 |
| `0007-reveal-local-opaque-types.patch` | `cb9eb3125f43a8de89945bd7ff4e12d1c48a3854f7da79a270ee61cdf51fdaed` | 2026-12-31 |
| `0014-trusted-const-opaque.patch` | `f686f0d051cb9785c1062afff6f1a5b867b04315d62844abff9fbf5293b0ebae` | 2026-12-31 |
| `0015-creusot-std-str-iterators.patch` | `c47abed90c84ba58c76191775cf2cbf9071c9b7606223b23135dcb7b9b98fd14` | 2027-01-02 |

The patch files are auto-wp's (https://github.com/canonical/awp,
`templates/rust/tools/creusot-patches/`, where a README says what each one
changes). They are offered under LGPL-2.1-or-later, as Creusot is. The same
list, with the same sha256, is in `/opt/creusot/share/awp-creusot.stamp`.
