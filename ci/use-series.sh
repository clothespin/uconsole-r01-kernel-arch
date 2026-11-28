#!/usr/bin/env bash
# Put the patch series where packaging/PKGBUILD reads it.
#
#   ci/use-series.sh <checkout of uconsole-r01-patches>
#
# The checkout must be at the commit patches/PATCHES-REV names.  This repository keeps copies of
# three of that repository's files - series/series, series/manifest.tsv and ci/boot-config.fragment -
# and they must be byte-identical to the checkout's, or the package would be built from a series
# other than the one this repository says it uses.  The .patch files themselves are never tracked
# here (the lint job refuses them); they are copied in for the build only.
set -euo pipefail
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
src=${1:?usage: ci/use-series.sh <checkout of uconsole-r01-patches>}
want=$(tr -d '[:space:]' < "$repo/patches/PATCHES-REV")
got=$(git -C "$src" rev-parse HEAD)
[ "$got" = "$want" ] || { echo "use-series: the checkout is at $got, patches/PATCHES-REV names $want" >&2; exit 1; }
for f in series/series series/manifest.tsv ci/boot-config.fragment; do
	cmp -s "$repo/patches/$f" "$src/$f" || { echo "use-series: patches/$f here differs from $f in the series at $want" >&2; exit 1; }
done
n=0
while read -r p; do
	case $p in ''|'#'*) continue ;; esac
	install -m 644 "$src/series/$p" "$repo/patches/series/$p"
	n=$((n + 1))
done < "$repo/patches/series/series"
echo "use-series: $n patches from uconsole-r01-patches at ${want:0:12}, the three shared files identical"
