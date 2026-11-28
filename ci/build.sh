#!/usr/bin/env bash
# Build the kernel package so that the same commits give the same bytes.
#
#   ci/use-series.sh <checkout of uconsole-r01-patches>    # first: the patches into patches/series
#   ci/build.sh                                            # the package lands in packaging/
#
# Runs ci/build-in-container.sh in the image ci/build-env pins, against the day of Arch's archive
# it pins, with SOURCE_DATE_EPOCH set to the time of the last commit that changed what the build
# reads: packaging/, ci/, config/ and patches/ (whose PATCHES-REV names the series), Markdown in them
# excepted - a README there is not an input, and editing one must not make a new package (it did on
# 2026-11-28: patches/README.md moved the date, and the package's hash with it).
# The PKGBUILD makes that the kernel's own build timestamp, and makepkg the package's build date
# and file times.  Without it each build stamped its start time, and two CI builds of the same
# commits on 2026-11-28 gave two hashes; a rebuild on the build host given CI's build date matched
# CI's package byte for byte.
#
# SOURCE_DATE_EPOCH in the environment overrides the commit time, for rebuilding a package made
# before this script (its date is the builddate in its .PKGINFO).
#
# Needs docker, and the checkout's history back to that commit (in CI: fetch-depth: 0).
set -euo pipefail
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
inputs=(packaging ci config patches)
pathspec=("${inputs[@]}" ':(exclude)*.md')
# shellcheck source=build-env
. "$repo/ci/build-env"

if [ -z "${SOURCE_DATE_EPOCH:-}" ]; then
	SOURCE_DATE_EPOCH=$(git -C "$repo" log -1 --format=%ct -- "${pathspec[@]}")
	if [ -z "$SOURCE_DATE_EPOCH" ]; then
		echo "build: no commit in this checkout's history changes the build's inputs - a shallow clone?" >&2
		echo "       fetch the history (fetch-depth: 0), or set SOURCE_DATE_EPOCH" >&2
		exit 1
	fi
	from="commit $(git -C "$repo" log -1 --format=%h -- "${pathspec[@]}"), the last to change the build's inputs"
else
	from="the environment"
fi
if [ -n "$(git -C "$repo" status --porcelain -- "${pathspec[@]}" 2>/dev/null)" ]; then
	echo "build: WARNING - the build's inputs have uncommitted changes; this package is not the commit's"
fi
echo "build: SOURCE_DATE_EPOCH $SOURCE_DATE_EPOCH ($(date -u -d "@$SOURCE_DATE_EPOCH" '+%F %T UTC'), from $from)"
echo "build: image $ARCH_IMAGE"
echo "build: Arch archive $ARCH_ARCHIVE_DATE"

# pacman's package cache lives in the tree, so a CI cache (or a second local build) needs no
# downloads from the archive, which is slower than a mirror.
mkdir -p "$repo/.cache/pacman-pkg"
docker run --rm \
	-e SOURCE_DATE_EPOCH="$SOURCE_DATE_EPOCH" -e ARCH_ARCHIVE_DATE="$ARCH_ARCHIVE_DATE" \
	-v "$repo:/src" -v "$repo/.cache/pacman-pkg:/var/cache/pacman/pkg" -w /src \
	"$ARCH_IMAGE" bash ci/build-in-container.sh
