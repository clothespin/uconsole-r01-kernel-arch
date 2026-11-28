#!/usr/bin/env bash
# Build the kernel package inside an Arch Linux container, cross-compiling for riscv64.
#
#   docker run --rm -v "$PWD:/src" -w /src archlinux:base-devel bash ci/build-in-container.sh
#
# The patch files must already be in patches/series/ (ci/use-series.sh).  The compiler is Arch's
# riscv64-linux-gnu-gcc, as ci/toolchain.pin says; the package lands in packaging/.  The kernel
# source tarball is downloaded by makepkg into .cache/kernel-src/ unless it is already there, and
# checked against the sha256 in packaging/PKGBUILD either way.
#
# makepkg runs as a user with the uid that owns the mounted tree, so what the build writes there
# belongs to whoever started the container - the CI runner, or you - and nothing in the tree
# changes owner.  The first CI build (2026-11-28) chowned the whole checkout to the container's
# user instead, and the runner could then not clean up its own .git/config.
set -euo pipefail
cd "$(dirname "$0")/.."
pacman -Syu --noconfirm --needed git bc binutils cpio gettext libelf openssl pahole perl python \
	tar xxhash xz zlib zstd riscv64-linux-gnu-gcc sudo >/dev/null
echo "build-in-container: $(riscv64-linux-gnu-gcc --version | head -1); $(nproc) cores"
owner=$(stat -c %u .)
if ! id builder >/dev/null 2>&1; then
	if [ "$owner" != 0 ]; then useradd -m -u "$owner" builder; else useradd -m builder; fi
fi
# A tree owned by root (a root-run checkout) is the one case where the build user gets it.
[ "$owner" != 0 ] || chown -R builder:builder .
su builder -s /bin/bash -c "mkdir -p '$PWD/.cache/kernel-src'"
su builder -s /bin/bash -c "cd packaging && CROSS_COMPILE=/usr/bin/riscv64-linux-gnu- \
	SRCDEST=$PWD/.cache/kernel-src MAKEFLAGS=-j$(nproc) \
	makepkg --config ../ci/makepkg-riscv64.conf --nodeps --noconfirm --cleanbuild"
pkg=$(ls packaging/*.pkg.tar.zst)
bsdtar -tf "$pkg" > /tmp/files.txt
grep -qE '^usr/lib/modules/[^/]+/vmlinuz$' /tmp/files.txt || { echo "build-in-container: no vmlinuz in $pkg" >&2; exit 1; }
for d in sun20i-d1-clockworkpi-uconsole.dtb sun20i-d1-clockworkpi-uconsole-bt.dtb; do
	grep -q "/$d$" /tmp/files.txt || { echo "build-in-container: no $d in $pkg" >&2; exit 1; }
done
echo "build-in-container: $(basename "$pkg"), sha256 $(sha256sum "$pkg" | cut -d' ' -f1), $(grep -cE '\.ko(\.zst|\.xz)?$' /tmp/files.txt) modules, vmlinuz and both uconsole DTBs present"
