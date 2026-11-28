# Notice

**This repository's own files** - the CI scripts, the documentation, and the changes the PKGBUILD
makes to what it derives from - are MIT (`LICENSE`).

**The package it builds is Linux, GPL-2.0-only.** Its source is the pristine 7.3.5 release from
kernel.org (sha256 in `packaging/PKGBUILD`), the patch series of `uconsole-r01-patches` at the
commit `patches/PATCHES-REV` names, `config/r01.config` and this repository's build scripts.
Together they are the complete corresponding source of every package built here.

**`packaging/PKGBUILD` is derived from** Arch Linux's `linux` packaging
(https://gitlab.archlinux.org/archlinux/packaging/packages/linux), whose LICENSE grants use,
copying and distribution for any purpose (0BSD, "Copyright Arch Linux Contributors"). The three
RISC-V lines it carries - `DTC_FLAGS="-@" all`, `dtbs_install` into the module directory, and
`riscv64) karch=riscv` - follow `linux/riscv64.patch` of Arch Linux RISC-V's
`felixonmars/archriscv-packages`, a repository that declares GPL-3.0.

**`packaging/firmware/` holds files the kernel embeds that are not the kernel's:** the BCM43456
Wi-Fi firmware and its NVRAM file for this board, the chip's Bluetooth patch, and the wireless
regulatory database. `packaging/firmware/WHENCE` says where each came from and which license text
covers it; the texts are beside it (`LICENCE.cypress`, `LICENCE.broadcom_bcm43xx`,
`LICENSE.wireless-regdb`) and the package installs all four files in
`/usr/share/licenses/linux-uconsole-r01/`. The kernel's own help text for `CONFIG_EXTRA_FIRMWARE`
warns that distributing a kernel image with non-GPL firmware built in may violate the GPL; the three
Broadcom files are built in here so that Wi-Fi and Bluetooth find them before the root filesystem
is mounted (`uconsole-r01-board` installs the same files in `/usr/lib/firmware/brcm/` as well).

## If a rights holder objects to a firmware file

1. Remove it from `packaging/firmware/` (and its line from `SHA256SUMS`), and its name from
   `CONFIG_EXTRA_FIRMWARE` in `config/r01.config`.
2. Build a new package and delete the packages and card images that embed the file from every
   release.
3. Without the Wi-Fi files the board has no `wlan0`; without the `.hcd`, no Bluetooth. Nothing
   else changes. `uconsole-r01-board` carries the same three files and has the same procedure.
4. Say exactly what was removed, from which repositories and releases, in the reply.
