# `patches/` - which commit of the patch series the package is built from

The patch series lives in the `uconsole-r01-patches` repository. This directory records
the commit of the patch series the package is built from and holds copies of five files
from that commit, three of which `ci/use-series.sh` checks:

- `PATCHES-REV`: full commit hash of `uconsole-r01-patches` the package is built from
- `series/series`: the series' apply order
- `series/manifest.tsv`: which patch applies to which path and hunk
- `ci/boot-config.fragment`: the patches repo's build-gate configuration fragment
- `ci/exclude.txt` and `series/.regen-state`: copies from the series repo, kept for
  reference. Nothing here checks them.

`ci/use-series.sh <path to a checkout of uconsole-r01-patches>` refuses to proceed unless
the checkout is at `PATCHES-REV` and the three checked copies are byte-identical to the
checkout's files. It then copies the `.patch` files into place so that `makepkg` can use them.
They are never committed in this repository - `.gitignore` excludes `*.patch`, and the `lint` CI
job fails if a patch file is tracked. There is exactly one home for the series.

To switch to a new patch series, replace the value of `PATCHES-REV` with the hash of the desired
commit, copy all five files again from the same commit and move the `_r01rel` value in
`packaging/PKGBUILD` (see the "Version" section of the README).

There are no release tags (`series-vN`) on the series and no CI check that `PATCHES-REV` is a
release tag. Both are planned.
