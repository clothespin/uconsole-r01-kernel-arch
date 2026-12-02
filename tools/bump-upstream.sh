#!/usr/bin/env bash
# Move the package to a new upstream kernel release, and commit that:
#
#   tools/bump-upstream.sh <version>        e.g. tools/bump-upstream.sh 7.3.7
#
#   1. fetch linux-<version>.tar.xz and its .tar.sign from cdn.kernel.org into .cache/kernel-src/,
#      where ci/build.sh's makepkg finds the tarball instead of downloading it again;
#   2. accept the tarball only if the signature over the uncompressed tar is good and was made by a
#      key tools/kernel-org-signers names by fingerprint (the keys are fetched by WKD into a
#      throwaway keyring, so nothing is trusted that is not pinned here);
#   3. write the version to upstream-version, the tarball's sha256 to the PKGBUILD, start the r01
#      counter and pkgrel again at 1 (README "Version"), and regenerate .SRCINFO with
#      `makepkg --printsrcinfo` - on an Arch host directly, elsewhere in the container ci/build-env pins;
#   4. commit those three files as whatever identity git is configured with.  BUMP_NOTE, when set,
#      is added to the commit message.
#
# It does not build, and it says nothing about whether the series still applies: that is the
# build's question (ci/build.sh).  The nightly of uconsole-r01-rootfs-arch runs this, builds the
# package, builds and verifies a card image with it, boots that in QEMU, and pushes only when all
# of it passed.
#
# This lives in tools/, not ci/: ci/ is one of the build's inputs (ci/build.sh), and a file added
# there would re-date - and so re-hash - the package of the release already pinned.
set -euo pipefail
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
die() { echo "bump-upstream: $*" >&2; exit 1; }

[ $# -eq 1 ] || die "usage: tools/bump-upstream.sh <version>"
new=$1
[[ $new =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?$ ]] || die "'$new' is not a kernel release number"
cur=$(tr -d '[:space:]' < "$repo/upstream-version")
[ "$new" != "$cur" ] || die "upstream-version is already $cur"
[ "$(printf '%s\n%s\n' "$cur" "$new" | sort -V | tail -1)" = "$new" ] || die "$new is older than $cur"
[ -z "$(git -C "$repo" status --porcelain -- upstream-version packaging)" ] ||
	die "upstream-version or packaging/ has uncommitted changes"

# 1. The tarball and its signature
src=$repo/.cache/kernel-src
mkdir -p "$src"
tarball=$src/linux-$new.tar.xz
base=https://cdn.kernel.org/pub/linux/kernel/v${new%%.*}.x
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
fetch() { curl -fsSL --retry 3 --retry-delay 10 -o "$2.part" "$1" && mv "$2.part" "$2"; }
[ -s "$tarball" ] || fetch "$base/linux-$new.tar.xz" "$tarball" || die "could not fetch $base/linux-$new.tar.xz"
fetch "$base/linux-$new.tar.sign" "$work/linux-$new.tar.sign" || die "could not fetch $base/linux-$new.tar.sign"

# 2. Who signed it
export GNUPGHOME=$work/gnupg
mkdir -m 700 "$GNUPGHOME"
signers=$(grep -v -e '^#' -e '^[[:space:]]*$' "$repo/tools/kernel-org-signers")
emails=$(sed -n 's/.*<\(.*\)>.*/\1/p' <<<"$signers")
# shellcheck disable=SC2086 # one address per word
gpg --batch -q --auto-key-locate clear,wkd --locate-keys $emails >/dev/null 2>&1 ||
	echo "bump-upstream: not every signer's key could be fetched by WKD; going on with those that were" >&2
# The signature covers the uncompressed tar, so the .xz itself is checked first: bytes appended
# after a valid stream still decompress to the signed tar, and would otherwise end up in the pin.
xz -t "$tarball" 2>/dev/null || { rm -f "$tarball"; die "linux-$new.tar.xz is not one intact xz stream (removed)"; }
status=$(xz -dc "$tarball" | gpg --batch --status-fd 1 --verify "$work/linux-$new.tar.sign" - 2>/dev/null || true)
# VALIDSIG's last field is the primary key's fingerprint, whichever subkey signed.
fpr=$(awk '$2 == "VALIDSIG" { print $NF }' <<<"$status")
if [ -z "$fpr" ]; then
	rm -f "$tarball"
	die "linux-$new.tar.sign does not verify the uncompressed linux-$new.tar.xz (removed; gpg: $(grep -o -m1 -E '(BAD|ERR|NO_PUB)[A-Z]+' <<<"$status" || echo 'no status'))"
fi
who=$(awk -v f="$fpr" '$1 == f { $1 = ""; sub(/^ +/, ""); print }' <<<"$signers")
[ -n "$who" ] || die "linux-$new.tar.xz is signed by $fpr, which tools/kernel-org-signers does not name"
sha=$(sha256sum "$tarball" | cut -d' ' -f1)
echo "bump-upstream: linux-$new.tar.xz sha256 $sha, signature good, by $who ($fpr)"

# 3. The three files, edited as copies first: the repository is written only when all of it worked
mkdir -p "$work/r/packaging"
pkgbuild=$work/r/packaging/PKGBUILD
cp "$repo/packaging/PKGBUILD" "$pkgbuild"
printf '%s\n' "$new" > "$work/r/upstream-version"
sub() { # sub <sed expression> <what>: the PKGBUILD must change
	local before
	before=$(sha256sum < "$pkgbuild")
	sed -i -E "$1" "$pkgbuild"
	[ "$before" != "$(sha256sum < "$pkgbuild")" ] || die "$2: no line changed in packaging/PKGBUILD"
}
sub "s/^sha256sums=\('[0-9a-f]{64}'\)$/sha256sums=('$sha')/" "the tarball's sha256"
grep -q '^_r01rel=1$' "$pkgbuild" || sub 's/^_r01rel=[0-9]+$/_r01rel=1/' "_r01rel"
grep -q '^pkgrel=1$' "$pkgbuild" || sub 's/^pkgrel=[0-9]+$/pkgrel=1/' "pkgrel"
if command -v makepkg >/dev/null; then
	(cd "$work/r/packaging" && makepkg --printsrcinfo) > "$work/SRCINFO"
else
	# shellcheck source=/dev/null
	. "$repo/ci/build-env"
	# makepkg will not run as root, and wants every *DEST it knows to be writable even to print.
	docker run --rm -v "$work/r:/src:ro" "$ARCH_IMAGE" bash -c 'useradd -m b && su b -c "cd /src/packaging &&
		BUILDDIR=/tmp/b PKGDEST=/tmp/p SRCDEST=/tmp/s SRCPKGDEST=/tmp/sp LOGDEST=/tmp/l makepkg --printsrcinfo"' \
		> "$work/SRCINFO"
fi
grep -q "^	pkgver = $new\.r01\.1$" "$work/SRCINFO" || die "makepkg --printsrcinfo does not give pkgver $new.r01.1"
grep -q "^	sha256sums = $sha$" "$work/SRCINFO" || die "makepkg --printsrcinfo does not give the new sha256"
cp "$work/r/upstream-version" "$repo/upstream-version"
cp "$pkgbuild" "$repo/packaging/PKGBUILD"
cp "$work/SRCINFO" "$repo/packaging/.SRCINFO"

# 4. The commit
rev=$(tr -d '[:space:]' < "$repo/patches/PATCHES-REV")
git -C "$repo" add upstream-version packaging/PKGBUILD packaging/.SRCINFO
git -C "$repo" commit -q -F - <<EOF
Rebase onto Linux $new: linux-uconsole-r01 $new.r01.1-1

upstream-version $cur -> $new.  linux-$new.tar.xz, sha256 $sha, from cdn.kernel.org; its
.tar.sign verifies over the uncompressed tar with the key of ${who%% <*}
($fpr, tools/kernel-org-signers).

The series is unchanged (uconsole-r01-patches ${rev:0:12}, patches/PATCHES-REV); the r01 counter
and pkgrel start again at 1.  .SRCINFO is makepkg --printsrcinfo's.  Made by tools/bump-upstream.sh.
${BUMP_NOTE:+
$BUMP_NOTE}
EOF
git -C "$repo" log -1 --format='bump-upstream: committed %h %s'
