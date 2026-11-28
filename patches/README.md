# `patches/` - which series the package is built from

The patch series lives in `uconsole-r01-patches`. This directory names the commit of it that the
package is built from and keeps copies of three of that commit's files:

| file | what it is |
|---|---|
| `PATCHES-REV` | the full commit hash of `uconsole-r01-patches` the package is built from |
| `series/series` | the apply order (a copy) |
| `series/manifest.tsv` | which patch owns which path and hunk (a copy) |
| `ci/boot-config.fragment` | the patches repository's build-gate config fragment (a copy) |
| `ci/exclude.txt`, `series/.regen-state` | copies kept for reference; nothing checks them |

`ci/use-series.sh <checkout of uconsole-r01-patches>` refuses unless the checkout is at
`PATCHES-REV` and the three copies are byte-identical to its files, then copies the `.patch` files
in for the build. They are never committed here: `.gitignore` ignores `*.patch` and `lint` fails on
a tracked one, so the series has one home.

To move to a new series: set `PATCHES-REV` to its commit, copy the five files above from that
commit, and move `_r01rel` in `packaging/PKGBUILD` (README "Version").

Release tags (`series-vN`) and a CI check that `PATCHES-REV` is one are planned; neither exists yet.
