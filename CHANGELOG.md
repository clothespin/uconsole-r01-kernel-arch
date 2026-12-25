# Changelog - uconsole-r01-kernel-arch

Newest first. A section is a package version (`pkgver-pkgrel`, README "Version"); no release tags
exist yet.

## 7.4.r01.1-1

- Rebase onto Linux 7.4.  The nightly's automatic rebase (uconsole-r01-kernel-arch issue #6)
  could not complete: 7.4 removed four Kconfig symbols the verified base config enabled, so the
  build's config assertion failed.  The patch series applies to 7.4 unchanged.
- Drop from `config/r01.config` the four symbols 7.4 no longer defines:
  `CONFIG_RISCV_ALTERNATIVE`, `CONFIG_MMU_GATHER_TABLE_FREE`, `CONFIG_MMU_GATHER_RCU_TABLE_FREE`
  and `CONFIG_PER_VMA_LOCK`.  None is a board-required feature and the built `.config` is
  unchanged - `olddefconfig` already dropped them.  `CONFIG_RISCV_ALTERNATIVE_EARLY` stays; 7.4
  selects it on 64-bit.  Carries the keyboard's `CONFIG_USB_ACM=y` from 7.3.10 r01.2.

## 7.3.10.r01.2-1

- Build in the USB CDC ACM host driver (`CONFIG_USB_ACM=y`) so ClockworkPi's keyboard
  updater can open the internal keyboard's serial interface and request DFU mode.
  This does not change the keyboard firmware or its backlight behavior.

## 7.3.5.r01.5-1 (2026-11-28)

- Built from `03ab033` (the archive downloads retried, 2026-11-29): `899b645a…d52c` on the build
  host; the same kernel, a later build date.

- Built from `f7a2b4e` and later: `7665c598…2204` (CI and the build host). `ci/build.sh` no longer
  counts Markdown as a build input - a README edit in `patches/` had moved the build date - so this
  is 57964de's kernel (`6354dc5d…0fead`, which passed acceptance on the board) with a later date.

- The series moves to `uconsole-r01-patches` b5c7809. Its only change to a patch is one
  device-tree comment in 0018 (a pointer to an unpublished document removed), so the compiled tree
  is the same as r01.4's.
- The package installs the license texts of the firmware the kernel embeds, with `WHENCE` saying
  which covers which file, in `/usr/share/licenses/linux-uconsole-r01/`; `license=` names them.
  New `NOTICE.md`; `LICENSE` is MIT.
- The copy of the firmware at the top level (`firmware/`) is gone: nothing read it, the package
  embeds `packaging/firmware/`.
- `.SRCINFO` regenerated; it still said `7.3.5.r01.1`.

## Between r01.1-1 and r01.5-1

From the commit log; the README's state and "What is not proven" sections say what each was measured
to do.

- 2026-11-23: built from the configuration verified on the lab board (`config/r01.config`), failing
  if any `y` becomes `m`; the Broadcom firmware embedded, then `regulatory.db` (r01.4); RNDIS host
  enabled so the SIM7600's 9011 personality yields `usb0`.
- 2026-11-27/28: the series named by its current commit (`patches/PATCHES-REV`); CI builds the
  package from it in an Arch container; a CI-built r01.4-2 passed the lab's acceptance on the board;
  the default cross compiler is Arch's; builds are reproducible (`ci/build.sh`, from `64c2618`).

## 7.3.5.r01.1-1 (2026-11-22)

First package this repo produced. Built from the pristine 7.3.5 tarball plus the 19-patch series with
`riscv64-linux-gnu-gcc` 16.2.1: `linux-uconsole-r01-7.3.5.r01.1-1-riscv64.pkg.tar.zst`, 16 012 389
bytes, sha256 `86c22833...b56403fc97`, containing `vmlinuz`, 67 DTBs (two for this board) and 210
modules. Not installed, not booted, not tagged, not pushed: a nameable artifact is not a release.

The build needed `CROSS_COMPILE` to point at the distribution cross toolchain. The prebuilt GCC 8.1
the riscv config patch assumes cannot compile `arch/riscv/kvm/vcpu.c` (measured, and pinned in
`ci/toolchain.pin`).
