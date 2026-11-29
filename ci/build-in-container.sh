#!/usr/bin/env bash
# Build the kernel package inside an Arch Linux container, cross-compiling for riscv64.
#
# Started by ci/build.sh, which picks the pinned image and sets SOURCE_DATE_EPOCH and
# ARCH_ARCHIVE_DATE; use that rather than starting this by hand.
#
# The patch files must already be in patches/series/ (ci/use-series.sh).  The compiler is Arch's
# riscv64-linux-gnu-gcc, as ci/toolchain.pin says; the package lands in packaging/.  The kernel
# source tarball is downloaded by makepkg into .cache/kernel-src/ unless it is already there, and
# checked against the sha256 in packaging/PKGBUILD either way.
#
# With ARCH_ARCHIVE_DATE set, every package in the container is moved to that day's version from
# the Arch Linux Archive before anything is built, so the toolchain does not depend on the day of
# the build.  With SOURCE_DATE_EPOCH set, makepkg and the kernel take their timestamps from it.
# Both together make the package the same bytes wherever it is built.
#
# makepkg runs as a user with the uid that owns the mounted tree, so what the build writes there
# belongs to whoever started the container - the CI runner, or you - and nothing in the tree
# changes owner.  The first CI build (2026-11-28) chowned the whole checkout to the container's
# user instead, and the runner could then not clean up its own .git/config.
set -euo pipefail
cd "$(dirname "$0")/.."
owner=$(stat -c %u .)
group=$(stat -c %g .)

# archive.archlinux.org answers intermittently (2026-11-28: image and root filesystem builds
# failed on "Connection timed out" fetching core.db).  An archive day never changes, so its package
# databases are kept with pacman's package cache once fetched (mounted from .cache/pacman-pkg, and
# cached in CI), and whatever still has to be downloaded is retried up to three times, after 10, 20
# and 40 s.
retry() {
	local attempt
	for attempt in 0 1 2 3; do
		"$@" && return 0
		[ "$attempt" -lt 3 ] || break
		echo "build-in-container: '$*' failed; retry $((attempt + 1)) of 3 in $((10 << attempt))s" >&2
		sleep $((10 << attempt))
	done
	return 1
}
if [ -n "${ARCH_ARCHIVE_DATE:-}" ]; then
	echo "Server = https://archive.archlinux.org/repos/$ARCH_ARCHIVE_DATE/\$repo/os/\$arch" > /etc/pacman.d/mirrorlist
	dbs=/var/cache/pacman/pkg/sync-dbs-$(printf '%s' "$ARCH_ARCHIVE_DATE" | tr / -)
	if [ -s "$dbs/core.db" ] && [ -s "$dbs/extra.db" ]; then
		cp "$dbs/core.db" "$dbs/extra.db" /var/lib/pacman/sync/
	else
		retry pacman -Syy --noconfirm >/dev/null
		mkdir -p "$dbs" && cp /var/lib/pacman/sync/core.db /var/lib/pacman/sync/extra.db "$dbs/"
	fi
	retry pacman -Suu --noconfirm >/dev/null
	echo "build-in-container: every package moved to the Arch archive of $ARCH_ARCHIVE_DATE"
else
	retry pacman -Syu --noconfirm >/dev/null
	echo "build-in-container: WARNING - no ARCH_ARCHIVE_DATE: the toolchain is whatever the mirrors carry today"
fi
retry pacman -S --noconfirm --needed git bc binutils cpio gettext libelf openssl pahole perl python \
	tar xxhash xz zlib zstd riscv64-linux-gnu-gcc sudo >/dev/null
echo "build-in-container: $(riscv64-linux-gnu-gcc --version | head -1); $(riscv64-linux-gnu-ld --version | head -1); $(nproc) cores"
[ -n "${SOURCE_DATE_EPOCH:-}" ] ||
	echo "build-in-container: WARNING - no SOURCE_DATE_EPOCH: the package will carry this build's time"

if ! id builder >/dev/null 2>&1; then
	if [ "$owner" != 0 ]; then useradd -m -u "$owner" builder; else useradd -m builder; fi
fi
# A tree owned by root (a root-run checkout) is the one case where the build user gets it.
[ "$owner" != 0 ] || chown -R builder:builder .
su builder -s /bin/bash -c "mkdir -p '$PWD/.cache/kernel-src'"
su builder -s /bin/bash -c "cd packaging && SOURCE_DATE_EPOCH=${SOURCE_DATE_EPOCH:-} \
	CROSS_COMPILE=/usr/bin/riscv64-linux-gnu- SRCDEST=$PWD/.cache/kernel-src MAKEFLAGS=-j$(nproc) \
	makepkg --config ../ci/makepkg-riscv64.conf --nodeps --noconfirm --cleanbuild"
# The package cache is mounted from the tree; give what pacman downloaded back to its owner.
[ "$owner" = 0 ] || chown -R "$owner:$group" /var/cache/pacman/pkg 2>/dev/null || true

pkg=$(ls packaging/*.pkg.tar.zst)
bsdtar -tf "$pkg" > /tmp/files.txt
grep -qE '^usr/lib/modules/[^/]+/vmlinuz$' /tmp/files.txt || { echo "build-in-container: no vmlinuz in $pkg" >&2; exit 1; }
for d in sun20i-d1-clockworkpi-uconsole.dtb sun20i-d1-clockworkpi-uconsole-bt.dtb; do
	grep -q "/$d$" /tmp/files.txt || { echo "build-in-container: no $d in $pkg" >&2; exit 1; }
done
echo "build-in-container: $(basename "$pkg"), sha256 $(sha256sum "$pkg" | cut -d' ' -f1), $(grep -cE '\.ko(\.zst|\.xz)?$' /tmp/files.txt) modules, vmlinuz and both uconsole DTBs present"
